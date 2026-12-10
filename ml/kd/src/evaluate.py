"""Single unified evaluator for YOLO26 teachers, YOLO26n comparator, and FCOS students.

All mAP metrics (`mAP@0.5`, `mAP@0.5:0.95`, per-class AP) are computed via a single
`torchmetrics` MeanAveragePrecision pipeline on standardized 0-indexed `xyxy` boxes,
alongside negative-image FPR (`@0.35`, `@0.65`), parameter count, GFLOPs, and latency.
"""

from __future__ import annotations

import argparse
import io
import json
import os
import time
from pathlib import Path
from typing import Any, Dict, Iterable, List, Optional, Sequence, Tuple

from .utils import CANONICAL_NAMES, KD_ROOT, append_csv_row, ensure_dir, load_config


def compute_fpr(neg_max_scores: Sequence[float], threshold: float) -> float:
    """Compute False Positive Rate on empty-label negative images at `threshold`."""
    if not neg_max_scores:
        return 0.0
    hits = sum(1 for score in neg_max_scores if float(score) >= float(threshold))
    return hits / float(len(neg_max_scores))


def compute_retention(student_map: float, ref_map: float) -> float:
    """Compute accuracy retention ratio `student_map / ref_map`."""
    if ref_map <= 0.0:
        return 0.0
    return float(student_map) / float(ref_map)


def check_ultralytics_parity(
    single_map50: float, ultra_map50: float, tol: float = 0.01
) -> Tuple[bool, float]:
    """Verify single-evaluator mAP@0.5 stays within ±1 point (`0.01`) of Ultralytics."""
    diff = abs(float(single_map50) - float(ultra_map50))
    return diff <= float(tol), diff


def evaluate_detector(
    predict_fn: Any,
    dataloader: Iterable[Any],
    split: str = "val",
    allow_test: bool = False,
    class_names: Sequence[str] = CANONICAL_NAMES,
    fpr_confs: Sequence[float] = (0.35, 0.65),
    labels_are_one_indexed: bool = True,
) -> Dict[str, Any]:
    """Run unified single-evaluator mAP and negative-image FPR over a dataloader."""
    if split == "test" and not allow_test:
        raise PermissionError(
            "Rule 2 violation: evaluating on `test` split requires explicit `--final` flag."
        )

    import torch
    from torchmetrics.detection.mean_ap import MeanAveragePrecision

    metric = MeanAveragePrecision(
        box_format="xyxy",
        iou_type="bbox",
        class_metrics=True,
        max_detection_thresholds=[1, 10, 300],
    )
    neg_max_scores: List[float] = []

    for images, targets in dataloader:
        raw_preds = predict_fn(images)
        std_preds: List[Dict[str, Any]] = []
        std_targets: List[Dict[str, Any]] = []

        for pred, tgt in zip(raw_preds, targets):
            p_boxes = pred["boxes"].detach().cpu().to(torch.float32)
            p_scores = pred["scores"].detach().cpu().to(torch.float32)
            p_labels = pred["labels"].detach().cpu().to(torch.int64)
            if labels_are_one_indexed and len(p_labels) > 0:
                valid = p_labels >= 1
                p_boxes = p_boxes[valid]
                p_scores = p_scores[valid]
                p_labels = p_labels[valid] - 1

            std_preds.append({"boxes": p_boxes, "scores": p_scores, "labels": p_labels})

            t_boxes = tgt["boxes"].detach().cpu().to(torch.float32)
            t_labels = tgt["labels"].detach().cpu().to(torch.int64)
            if len(t_labels) > 0:
                t_labels = t_labels - 1  # dataset always yields 1-indexed labels
            std_targets.append({"boxes": t_boxes, "labels": t_labels})

            if tgt.get("is_negative", len(t_boxes) == 0):
                neg_max_scores.append(float(p_scores.max().item()) if len(p_scores) > 0 else 0.0)

        metric.update(std_preds, std_targets)

    res = metric.compute()
    map50 = float(res["map_50"].item())
    map50_95 = float(res["map"].item())

    per_class_50: Dict[str, float] = {}
    classes_t = res.get("classes")
    map_per_cls = res.get("map_per_class")
    if classes_t is not None and map_per_cls is not None and map_per_cls.ndim > 0:
        for cid_t, val_t in zip(classes_t.tolist(), map_per_cls.tolist()):
            idx = int(cid_t)
            if 0 <= idx < len(class_names):
                per_class_50[class_names[idx]] = float(val_t)

    out: Dict[str, Any] = {
        "split": split,
        "map50": round(map50, 6),
        "map50_95": round(map50_95, 6),
        "per_class_map50_95": per_class_50,
        "neg_images": len(neg_max_scores),
    }
    for thr in fpr_confs:
        tag = f"neg_fpr_{str(thr).replace('.', '')}"
        out[tag] = round(compute_fpr(neg_max_scores, thr), 6)
    return out


def measure_model_profile(
    model: Any,
    imgsz: int = 640,
    device: Optional[Any] = None,
    warmup: int = 50,
    runs: int = 200,
    weights_path: Optional[str | Path] = None,
    is_ultralytics: bool = False,
) -> Dict[str, Any]:
    """Measure parameter count, GFLOPs (at `imgsz`), disk MB, and FP32/FP16 latency."""
    import torch

    dev = device or torch.device("cuda" if torch.cuda.is_available() else "cpu")
    nn_mod = model.nn_model if is_ultralytics else model
    nn_mod.eval()
    nn_mod.to(dev)

    params_m = sum(p.numel() for p in nn_mod.parameters()) / 1e6

    if weights_path and os.path.isfile(weights_path):
        size_mb = os.path.getsize(weights_path) / (1024.0 ** 2)
    else:
        buf = io.BytesIO()
        torch.save(nn_mod.state_dict(), buf)
        size_mb = len(buf.getvalue()) / (1024.0 ** 2)

    gflops: Optional[float] = None
    try:
        from torch.utils.flop_counter import FlopCounterMode

        sample = torch.randn((1, 3, imgsz, imgsz), device=dev)
        with FlopCounterMode(display=False) as fc:
            with torch.no_grad():
                if is_ultralytics:
                    nn_mod(sample)
                else:
                    nn_mod([sample[0]])
        gflops = fc.get_total_flops() / 1e9
    except Exception:
        gflops = None

    def _bench(use_fp16: bool) -> Optional[float]:
        if use_fp16 and dev.type != "cuda":
            return None
        inp = torch.randn((1, 3, imgsz, imgsz), device=dev)
        with torch.no_grad():
            for i in range(warmup + runs):
                if i == warmup and dev.type == "cuda":
                    torch.cuda.synchronize()
                    t0 = time.perf_counter()
                elif i == warmup:
                    t0 = time.perf_counter()

                if use_fp16:
                    with torch.amp.autocast("cuda", dtype=torch.float16):
                        _ = nn_mod(inp) if is_ultralytics else nn_mod([inp[0]])
                else:
                    _ = nn_mod(inp) if is_ultralytics else nn_mod([inp[0]])

            if dev.type == "cuda":
                torch.cuda.synchronize()
            elapsed_ms = (time.perf_counter() - t0) * 1000.0
        return elapsed_ms / float(max(1, runs))

    lat_fp32 = _bench(use_fp16=False)
    lat_fp16 = _bench(use_fp16=True)

    return {
        "params_m": round(params_m, 4),
        "gflops": round(gflops, 4) if gflops is not None else "",
        "size_mb": round(size_mb, 4),
        "latency_fp32_ms": round(lat_fp32, 4) if lat_fp32 is not None else "",
        "latency_fp16_ms": round(lat_fp16, 4) if lat_fp16 is not None else "",
    }


def run_phase1_eval(
    cfg: Dict[str, Any],
    split: str = "val",
    allow_test: bool = False,
) -> List[Dict[str, Any]]:
    """Evaluate YOLO26s teacher and YOLO26n comparator with the single evaluator."""
    from torch.utils.data import DataLoader
    from ultralytics import YOLO

    from .data import YoloTorchvisionDataset, detection_collate_fn
    from .teacher import YOLO26Teacher
    from .utils import get_device, resolve_kd_path

    device = get_device()
    data_root = cfg["data"]["merged_root"]
    data_yaml = cfg["data"]["data_yaml"]
    imgsz = int(cfg["imgsz"])

    ds = YoloTorchvisionDataset(data_root, split=split, imgsz=imgsz, is_train=False)
    loader = DataLoader(
        ds,
        batch_size=8,
        shuffle=False,
        num_workers=int(cfg["train"]["num_workers"]),
        collate_fn=detection_collate_fn,
    )

    models_to_eval = [
        ("teacher_yolo26s", resolve_kd_path(cfg["teacher"]["weights"])),
        ("comparator_yolo26n", (KD_ROOT / cfg["comparator"]["weights"]).resolve()),
    ]

    rows: List[Dict[str, Any]] = []
    out_csv = KD_ROOT / "results" / "phase1_baselines.csv"
    fieldnames = [
        "model_id",
        "split",
        "map50",
        "map50_95",
        "ultralytics_map50",
        "parity_diff",
        "parity_ok",
        "neg_fpr_035",
        "neg_fpr_065",
        "params_m",
        "gflops",
        "size_mb",
        "latency_fp32_ms",
        "latency_fp16_ms",
    ]

    for model_id, w_path in models_to_eval:
        if not w_path.is_file():
            raise FileNotFoundError(f"Missing weights for {model_id}: {w_path}")
        teacher = YOLO26Teacher(w_path, num_classes=int(cfg["num_classes"]), device=device)
        metrics = evaluate_detector(
            predict_fn=lambda imgs, t=teacher: t.predict_boxes(
                imgs, conf_thr=float(cfg["eval"]["conf_thr"]), imgsz=imgsz
            ),
            dataloader=loader,
            split=split,
            allow_test=allow_test,
            fpr_confs=cfg["eval"]["fpr_confs"],
            labels_are_one_indexed=False,
        )
        profile = measure_model_profile(
            teacher,
            imgsz=imgsz,
            device=device,
            warmup=int(cfg["eval"]["latency_warmup"]),
            runs=int(cfg["eval"]["latency_runs"]),
            weights_path=w_path,
            is_ultralytics=True,
        )
        teacher.close()

        ultra_val = YOLO(str(w_path)).val(
            data=str(data_yaml), split=split, imgsz=imgsz, verbose=False
        )
        ultra_map50 = float(ultra_val.box.map50)
        tol = float(cfg["eval"]["sanity_tol_pts"]) / 100.0
        parity_ok, parity_diff = check_ultralytics_parity(metrics["map50"], ultra_map50, tol=tol)

        row = {
            "model_id": model_id,
            "split": split,
            "map50": metrics["map50"],
            "map50_95": metrics["map50_95"],
            "ultralytics_map50": round(ultra_map50, 6),
            "parity_diff": round(parity_diff, 6),
            "parity_ok": parity_ok,
            "neg_fpr_035": metrics.get("neg_fpr_035", 0.0),
            "neg_fpr_065": metrics.get("neg_fpr_065", 0.0),
            **profile,
        }
        append_csv_row(out_csv, fieldnames, row)
        rows.append(row)

    per_cls_path = KD_ROOT / "results" / f"phase1_{split}_summary.json"
    ensure_dir(per_cls_path.parent)
    per_cls_path.write_text(json.dumps(rows, indent=2) + "\n", encoding="utf-8")
    return rows


def main(argv: Optional[Sequence[str]] = None) -> None:
    parser = argparse.ArgumentParser(description="Single-evaluator for KD baselines and students.")
    parser.add_argument("--config", default=None)
    parser.add_argument("--split", default="val", choices=["val", "test", "field_val", "field_test"])
    parser.add_argument("--final", action="store_true", help="Allow test split evaluation (Rule 2).")
    args = parser.parse_args(argv)

    cfg = load_config(args.config)
    rows = run_phase1_eval(cfg, split=args.split, allow_test=args.final)
    print(json.dumps(rows, indent=2))


if __name__ == "__main__":
    main()
