"""Shared configuration, seeding, CSV logging, and runtime utilities.

Pure-Python helpers (config loading/validation, CSV logging) use only stdlib + PyYAML
so they can run on low-RAM local environments without PyTorch installed.
"""

from __future__ import annotations

import csv
import datetime
import os
import platform
import random
import subprocess
import sys
from pathlib import Path
from typing import Any, Dict, Iterable, List, Optional, Sequence

import yaml

CANONICAL_NAMES: List[str] = [
    "bacterial_spot",
    "early_blight",
    "healthy",
    "late_blight",
    "leaf_mold",
    "mosaic_virus",
    "septoria_spot",
    "spotted_spider_mites",
    "target_spot",
    "yellow_leaf_curl",
]

BASE_CLASSES: List[str] = [
    "bacterial_spot",
    "early_blight",
    "healthy",
    "late_blight",
    "mosaic_virus",
    "septoria_spot",
    "yellow_leaf_curl",
]

NOVEL_CLASSES: List[str] = [
    "leaf_mold",
    "spotted_spider_mites",
    "target_spot",
]

KD_ROOT: Path = Path(__file__).resolve().parents[1]


def ensure_dir(path: str | Path) -> Path:
    p = Path(path)
    p.mkdir(parents=True, exist_ok=True)
    return p


def load_config(path: str | Path | None = None) -> Dict[str, Any]:
    cfg_path = Path(path) if path is not None else (KD_ROOT / "config.yaml")
    with open(cfg_path, "r", encoding="utf-8") as fh:
        cfg = yaml.safe_load(fh)
    if not isinstance(cfg, dict):
        raise ValueError(f"Config at {cfg_path} must be a YAML mapping")
    return validate_config(cfg)


def validate_config(cfg: Dict[str, Any]) -> Dict[str, Any]:
    names = cfg.get("class_names")
    if list(names or []) != CANONICAL_NAMES:
        raise ValueError(
            f"class_names must match canonical order {CANONICAL_NAMES}, got {names}"
        )
    if int(cfg.get("num_classes", -1)) != len(CANONICAL_NAMES):
        raise ValueError(f"num_classes must be {len(CANONICAL_NAMES)}")

    imgsz = int(cfg.get("imgsz", 0))
    if imgsz <= 0 or imgsz % 32 != 0:
        raise ValueError(f"imgsz must be positive and divisible by 32, got {imgsz}")

    seeds = cfg.get("seeds", [])
    if not seeds or not all(isinstance(s, int) for s in seeds):
        raise ValueError("seeds must be a non-empty list of integers")

    student = cfg.get("student", {})
    if list(student.get("strides", [])) != [8, 16, 32]:
        raise ValueError("student.strides must be [8, 16, 32]")
    backbones = student.get("backbones", [])
    if not backbones or student.get("main_backbone") not in backbones:
        raise ValueError("student.main_backbone must be present in student.backbones")

    phase7 = cfg.get("phase7", {})
    base = list(phase7.get("base_classes", []))
    novel = list(phase7.get("novel_classes", []))
    if set(base) & set(novel):
        raise ValueError("phase7 base_classes and novel_classes must be disjoint")
    if set(base) | set(novel) != set(CANONICAL_NAMES):
        raise ValueError(
            "phase7 base_classes union novel_classes must equal canonical 10 classes"
        )
    if int(phase7.get("embed_dim", 0)) <= 0 or float(phase7.get("cosine_scale", 0)) <= 0:
        raise ValueError("phase7 embed_dim and cosine_scale must be > 0")

    return cfg


def resolve_kd_path(rel_or_abs: str | Path) -> Path:
    p = Path(rel_or_abs)
    return p if p.is_absolute() else (KD_ROOT / p).resolve()


def append_csv_row(
    path: str | Path, fieldnames: Sequence[str], row: Dict[str, Any]
) -> None:
    csv_path = Path(path)
    ensure_dir(csv_path.parent)
    write_header = not csv_path.exists() or csv_path.stat().st_size == 0
    with open(csv_path, "a", newline="", encoding="utf-8") as fh:
        writer = csv.DictWriter(fh, fieldnames=fieldnames)
        if write_header:
            writer.writeheader()
        writer.writerow({k: row.get(k, "") for k in fieldnames})


def read_csv_rows(path: str | Path) -> List[Dict[str, str]]:
    csv_path = Path(path)
    if not csv_path.exists():
        return []
    with open(csv_path, "r", newline="", encoding="utf-8") as fh:
        return list(csv.DictReader(fh))


def is_run_completed(csv_path: str | Path, match_dict: Dict[str, Any]) -> bool:
    for row in read_csv_rows(csv_path):
        if all(str(row.get(k, "")) == str(v) for k, v in match_dict.items()):
            return True
    return False


def set_seed(seed: int) -> None:
    """Set deterministic RNG seeds across Python, NumPy, and PyTorch/CUDA."""
    random.seed(seed)
    os.environ["PYTHONHASHSEED"] = str(seed)
    try:
        import numpy as np

        np.random.seed(seed)
    except ImportError:
        pass

    import torch

    torch.manual_seed(seed)
    if torch.cuda.is_available():
        torch.cuda.manual_seed(seed)
        torch.cuda.manual_seed_all(seed)
    torch.backends.cudnn.deterministic = True
    torch.backends.cudnn.benchmark = False


def get_device():
    import torch

    return torch.device("cuda" if torch.cuda.is_available() else "cpu")


def dump_env(out_path: str | Path | None = None) -> str:
    """Record library, CUDA, and GPU environment details to results/env.txt."""
    target = Path(out_path) if out_path else (KD_ROOT / "results" / "env.txt")
    ensure_dir(target.parent)

    lines: List[str] = [
        f"timestamp_utc: {datetime.datetime.now(datetime.timezone.utc).isoformat()}",
        f"platform: {platform.platform()}",
        f"python: {sys.version.replace(os.linesep, ' ')}",
    ]

    for pkg in ("torch", "torchvision", "timm", "ultralytics", "torchmetrics", "onnx", "litert_torch", "ai_edge_torch"):
        try:
            mod = __import__(pkg)
            lines.append(f"{pkg}: {getattr(mod, '__version__', 'installed')}")
        except Exception as exc:
            lines.append(f"{pkg}: NOT_AVAILABLE ({type(exc).__name__}: {exc})")

    try:
        import torch

        lines.append(f"cuda_available: {torch.cuda.is_available()}")
        lines.append(f"cuda_version: {torch.version.cuda}")
        lines.append(f"gpu_count: {torch.cuda.device_count()}")
        for idx in range(torch.cuda.device_count()):
            props = torch.cuda.get_device_properties(idx)
            vram_gb = props.total_memory / (1024 ** 3)
            lines.append(f"gpu_{idx}: {props.name} ({vram_gb:.2f} GB)")
    except Exception as exc:
        lines.append(f"cuda_probe_error: {exc}")

    try:
        smi = subprocess.check_output(
            ["nvidia-smi", "--query-gpu=name,driver_version,memory.total", "--format=csv,noheader"],
            stderr=subprocess.STDOUT,
            text=True,
            timeout=10,
        ).strip()
        lines.append(f"nvidia_smi: {smi}")
    except Exception:
        lines.append("nvidia_smi: not available")

    content = "\n".join(lines) + "\n"
    target.write_text(content, encoding="utf-8")
    return content


def save_checkpoint(state: Dict[str, Any], path: str | Path) -> Path:
    import torch

    ckpt_path = Path(path)
    ensure_dir(ckpt_path.parent)
    tmp_path = ckpt_path.with_suffix(ckpt_path.suffix + ".tmp")
    torch.save(state, tmp_path)
    tmp_path.replace(ckpt_path)
    return ckpt_path


def load_checkpoint(path: str | Path, map_location: str = "cpu") -> Dict[str, Any]:
    import torch

    return torch.load(Path(path), map_location=map_location, weights_only=False)
