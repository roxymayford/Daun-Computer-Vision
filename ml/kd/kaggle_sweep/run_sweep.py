#!/usr/bin/env python3
"""Self-bootstrapping Kaggle GPU T4 entrypoint for cross-backbone KD sweep."""

from __future__ import annotations

import importlib.util
import os
import shutil
import subprocess
import sys
from pathlib import Path

REPO_URL = "https://github.com/roxymayford/Daun-Computer-Vision.git"
REPO_BRANCH = "research/kd-lightweight-students"


def _resolve_kd_root() -> Path:
    local_root = Path(__file__).resolve().parents[1]
    if (local_root / "config.yaml").is_file() and (local_root / "kaggle" / "run_kd.py").is_file():
        return local_root

    repo_dir = Path("/tmp/daun_cv_repo")
    kd_root = repo_dir / "ml" / "kd"
    if not ((kd_root / "config.yaml").is_file() and (kd_root / "kaggle" / "run_kd.py").is_file()):
        if repo_dir.exists():
            shutil.rmtree(repo_dir, ignore_errors=True)
        subprocess.check_call(
            [
                "git",
                "clone",
                "--depth",
                "1",
                "--branch",
                REPO_BRANCH,
                REPO_URL,
                str(repo_dir),
            ]
        )
    return kd_root


def main() -> None:
    os.environ["KD_PHASES"] = "all_backbones"
    kd_root = _resolve_kd_root()
    if str(kd_root) not in sys.path:
        sys.path.insert(0, str(kd_root))

    runner_path = kd_root / "kaggle" / "run_kd.py"
    spec = importlib.util.spec_from_file_location("kd_run_kd", str(runner_path))
    if spec is None or spec.loader is None:
        raise ImportError(f"Could not load runner spec from {runner_path}")
    mod = importlib.util.module_from_spec(spec)
    sys.modules["kd_run_kd"] = mod
    spec.loader.exec_module(mod)
    mod.main(["--phase", "all_backbones", *sys.argv[1:]])


if __name__ == "__main__":
    main()
