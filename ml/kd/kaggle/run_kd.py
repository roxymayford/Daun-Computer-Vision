#!/usr/bin/env python3
"""Self-bootstrapping Kaggle GPU T4 entrypoint for KD research (Phases 0-7 + smoke)."""

from __future__ import annotations

import argparse
import glob
import json
import os
import shutil
import subprocess
import sys
from pathlib import Path
from typing import List, Optional, Sequence

REPO_URL = "https://github.com/roxymayford/Daun-Computer-Vision.git"
REPO_BRANCH = "research/kd-lightweight-students"
VALID_PHASES = {
    "smoke",
    "0",
    "1",
    "2",
    "3",
    "4",
    "5",
    "6",
    "7",
    "all_ghostnet",
    "all_backbones",
}


def _warm_timm_backbones(backbones: Sequence[str], pretrained: bool) -> None:
    if not pretrained:
        return
    import timm

    for bb in dict.fromkeys(backbones):
        try:
            m = timm.create_model(bb, features_only=True, pretrained=True)
            del m
        except Exception as exc:
            print(f"[warn] Pre-download timm backbone {bb} failed: {exc}")


def _run_parallel_wave(
    jobs: List[List[str]],
    kd_root: Path,
    cfg_path: str,
    kaggle_input: str,
) -> None:
    import torch

    n_gpus = torch.cuda.device_count() if torch.cuda.is_available() else 0
    width = max(1, n_gpus)
    runner = str(kd_root / "kaggle" / "run_kd.py")

    for start in range(0, len(jobs), width):
        batch = jobs[start : start + width]
        if width >= 2 and len(batch) > 1:
            procs = []
            for slot, job_args in enumerate(batch):
                env = os.environ.copy()
                env["CUDA_VISIBLE_DEVICES"] = str(slot)
                env["KD_NUM_WORKERS"] = "2"
                env["PYTHONUNBUFFERED"] = "1"
                cmd = [
                    sys.executable,
                    runner,
                    "--skip-pip",
                    "--config",
                    cfg_path,
                    "--kaggle-input",
                    kaggle_input,
                    *job_args,
                ]
                print(f"[GPU {slot}] Launching: {' '.join(job_args)}", flush=True)
                procs.append((slot, job_args, subprocess.Popen(cmd, env=env, cwd=str(kd_root))))

            failures = []
            for slot, job_args, proc in procs:
                rc = proc.wait()
                if rc != 0:
                    failures.append(f"GPU {slot} failed (rc={rc}): {' '.join(job_args)}")
            sync_outputs_to_kaggle_working(kd_root)
            if failures:
                raise RuntimeError("; ".join(failures))
        else:
            for job_args in batch:
                env = os.environ.copy()
                env["PYTHONUNBUFFERED"] = "1"
                cmd = [
                    sys.executable,
                    runner,
                    "--skip-pip",
                    "--config",
                    cfg_path,
                    "--kaggle-input",
                    kaggle_input,
                    *job_args,
                ]
                print(f"[Sequential] Running: {' '.join(job_args)}", flush=True)
                subprocess.check_call(cmd, env=env, cwd=str(kd_root))
                sync_outputs_to_kaggle_working(kd_root)


def resolve_kd_root() -> Path:
    """Locate `ml/kd` locally or clone the research branch when running inside Kaggle."""
    local_root = Path(__file__).resolve().parents[1]
    if (local_root / "config.yaml").is_file() and (local_root / "src" / "utils.py").is_file():
        return local_root

    repo_dir = Path("/tmp/daun_cv_repo")
    kd_root = repo_dir / "ml" / "kd"
    if not ((kd_root / "config.yaml").is_file() and (kd_root / "src" / "utils.py").is_file()):
        if repo_dir.exists():
            shutil.rmtree(repo_dir, ignore_errors=True)
        subprocess.check_call(
            [
                "git",
                "clone",
                "--branch",
                REPO_BRANCH,
                "--depth",
                "1",
                REPO_URL,
                str(repo_dir),
            ]
        )
    return kd_root


def install_requirements(kd_root: Path) -> None:
    req_file = kd_root / "requirements.txt"
    pkgs: List[str] = []
    for raw in req_file.read_text(encoding="utf-8").splitlines():
        line = raw.strip()
        if line and not line.startswith("#"):
            pkgs.append(line)
    if pkgs:
        subprocess.check_call([sys.executable, "-m", "pip", "install", "-q", *pkgs])


def import_prior_kaggle_outputs(kd_root: Path, kaggle_input: str) -> None:
    """Restore saved splits/weights/results if attached as an input dataset on Kaggle."""
    for cand in sorted(glob.glob(os.path.join(kaggle_input, "**", "kd_outputs"), recursive=True)):
        cand_path = Path(cand)
        for sub in ("splits", "weights", "results", "figures", "mobile"):
            src = cand_path / sub
            if src.is_dir():
                shutil.copytree(src, kd_root / sub, dirs_exist_ok=True)


def sync_outputs_to_kaggle_working(kd_root: Path) -> None:
    kw_root = Path("/kaggle/working")
    if not kw_root.is_dir():
        return
    dst_base = kw_root / "kd_outputs"
    for sub in ("results", "figures", "mobile", "splits", "weights"):
        src = kd_root / sub
        if src.is_dir():
            shutil.copytree(src, dst_base / sub, dirs_exist_ok=True)


def _ensure_dataset_materialized(kd_root: Path, cfg: dict, kaggle_input: str) -> str:
    from src.freeze_split import build_and_freeze_splits, materialize_from_manifests

    splits_dir = kd_root / cfg["data"]["splits_dir"]
    data_yaml = Path(cfg["data"]["data_yaml"])
    if data_yaml.is_file():
        return str(data_yaml)
    if (splits_dir / "train.txt").is_file():
        return materialize_from_manifests(
            splits_dir, out_root=cfg["data"]["merged_root"], input_root=kaggle_input
        )
    res = build_and_freeze_splits(
        input_root=kaggle_input,
        splits_dir=splits_dir,
        out_root=cfg["data"]["merged_root"],
        expected_counts=cfg["data"]["expected_counts"],
    )
    return str(res["data_yaml"])


def _parse_phases(raw_phase: str) -> List[str]:
    phases = [p.strip() for p in raw_phase.split(",") if p.strip()]
    if not phases:
        raise ValueError("No phases specified")
    invalid = [p for p in phases if p not in VALID_PHASES]
    if invalid:
        raise ValueError(f"Invalid phase(s): {invalid}. Allowed: {sorted(VALID_PHASES)}")
    return phases


def _run_single_phase(
    phase: str,
    kd_root: Path,
    cfg: dict,
    cfg_path: str,
    args: argparse.Namespace,
    backbone: str,
) -> None:
    from src.utils import dump_env, resolve_kd_path

    if phase == "smoke":
        from src.export import main as export_main
        from src.train import run_smoke_test

        res = run_smoke_test(cfg)
        export_status: dict | str
        try:
            export_main(["--config", cfg_path, "--smoke"])
            export_status = "ok"
        except Exception as exc:
            export_status = f"skipped_or_warning: {type(exc).__name__}: {exc}"
        print(json.dumps({"smoke_train": res, "smoke_export": export_status}, indent=2))

    elif phase == "0":
        from src.freeze_split import build_and_freeze_splits

        env_txt = dump_env(kd_root / "results" / "env.txt")
        split_res = build_and_freeze_splits(
            input_root=args.kaggle_input,
            splits_dir=kd_root / cfg["data"]["splits_dir"],
            out_root=cfg["data"]["merged_root"],
            expected_counts=cfg["data"]["expected_counts"],
        )
        print(env_txt)
        print(json.dumps(split_res, indent=2))

    elif phase == "1":
        from src.evaluate import run_phase1_eval
        from src.teacher import train_teacher

        data_yaml = _ensure_dataset_materialized(kd_root, cfg, args.kaggle_input)
        t_weights = resolve_kd_path(cfg["teacher"]["weights"])
        if not t_weights.is_file():
            t_res = train_teacher(cfg, data_yaml=data_yaml, output_weights=t_weights)
            print(json.dumps({"teacher_train": t_res}, indent=2))
        eval_rows = run_phase1_eval(
            cfg, split="test" if args.final else "val", allow_test=args.final
        )
        print(json.dumps({"phase1_eval": eval_rows}, indent=2))

    elif phase == "2":
        import torch

        from src.data import YoloTorchvisionDataset, detection_collate_fn, visualize_gt_samples
        from src.student import build_student
        from src.teacher import YOLO26Teacher
        from src.utils import get_device

        _ensure_dataset_materialized(kd_root, cfg, args.kaggle_input)
        ds = YoloTorchvisionDataset(
            cfg["data"]["merged_root"], split="train", imgsz=int(cfg["imgsz"]), is_train=True
        )
        saved = visualize_gt_samples(ds, kd_root / "figures" / "gt_sanity_samples", n=10)
        batch = detection_collate_fn([ds[0], ds[1]])
        imgs = [im.to(get_device()) for im in batch[0]]
        t_w = resolve_kd_path(cfg["teacher"]["weights"])
        if not t_w.is_file():
            t_w = (kd_root / cfg["comparator"]["weights"]).resolve()
        teacher = YOLO26Teacher(t_w, num_classes=int(cfg["num_classes"]), device=get_device())
        t_feats, t_logits = teacher.extract(torch.stack(imgs, dim=0))
        student = build_student(backbone, num_classes=int(cfg["num_classes"]), pretrained=False).to(get_device())
        student.eval()
        with torch.no_grad():
            preds, extras = student(imgs, None)
        teacher.close()
        print(
            json.dumps(
                {
                    "gt_visualized": [str(p) for p in saved],
                    "teacher_feat_shapes": [list(f.shape) for f in t_feats],
                    "teacher_logit_shapes": [list(lg.shape) for lg in t_logits],
                    "student_fpn_shapes": [list(f.shape) for f in extras["fpn_feats"]],
                    "preds_boxes_img0": len(preds[0]["boxes"]),
                },
                indent=2,
            )
        )

    elif phase == "3":
        from src.train import train_experiment

        _ensure_dataset_materialized(kd_root, cfg, args.kaggle_input)
        res = train_experiment(
            cfg,
            exp_id="E1",
            backbone=backbone,
            seed=args.seed,
            epochs=args.epochs,
            batch_size=args.batch_size,
            resume=args.resume,
            val_interval=args.val_interval,
            eval_test=args.eval_test,
        )
        print(json.dumps(res, indent=2))

    elif phase == "4":
        from src.train import run_hyperparam_tune, train_experiment

        _ensure_dataset_materialized(kd_root, cfg, args.kaggle_input)
        if args.tune:
            res = run_hyperparam_tune(cfg, backbone=backbone)
        else:
            res = train_experiment(
                cfg,
                exp_id=args.exp,
                backbone=backbone,
                seed=args.seed,
                epochs=args.epochs,
                batch_size=args.batch_size,
                resume=args.resume,
                val_interval=args.val_interval,
                eval_test=args.eval_test,
            )
        print(json.dumps(res, indent=2))

    elif phase == "5":
        from src.analyze import aggregate_experiment_csvs, generate_figures

        agg = aggregate_experiment_csvs()
        figs = generate_figures()
        print(json.dumps({"summary_md": agg["summary_md"], "figures": [str(p) for p in figs]}, indent=2))

    elif phase == "6":
        from src.adapt import run_domain_adaptation

        _ensure_dataset_materialized(kd_root, cfg, args.kaggle_input)
        e1_ckpt = kd_root / "weights" / f"E1_{backbone}_seed{args.seed}_best.pt"
        kd_ckpt = kd_root / "weights" / f"{args.exp}_{backbone}_seed{args.seed}_best.pt"
        res = run_domain_adaptation(
            cfg, backbone=backbone, e1_ckpt=e1_ckpt, kd_ckpt=kd_ckpt, seed=args.seed, allow_test=args.final
        )
        print(json.dumps(res, indent=2))

    elif phase == "7":
        from src.embed_head import evaluate_base_novel_protocol
        from src.export import build_raw_export_wrapper, export_to_litert, verify_export_parity
        from src.student import build_student
        from src.train import train_experiment
        from src.utils import load_checkpoint

        _ensure_dataset_materialized(kd_root, cfg, args.kaggle_input)
        ckpt_p = kd_root / "weights" / f"E6_{backbone}_seed{args.seed}_best.pt"
        if not ckpt_p.is_file():
            train_experiment(
                cfg,
                exp_id="E6",
                backbone=backbone,
                seed=args.seed,
                epochs=args.epochs,
                batch_size=args.batch_size,
                resume=args.resume,
                val_interval=args.val_interval,
            )
        e6_res = evaluate_base_novel_protocol(
            cfg, backbone=backbone, ckpt_path=ckpt_p, seed=args.seed, allow_test=args.final
        )
        export_info: dict | str
        try:
            student = build_student(
                backbone_name=backbone,
                num_classes=int(cfg["num_classes"]),
                pretrained=False,
                fpn_channels=int(cfg["student"]["fpn_channels"]),
                imgsz=int(cfg["imgsz"]),
                class_agnostic=True,
                embed_dim=int(cfg["phase7"]["embed_dim"]),
                cosine_scale=float(cfg["phase7"]["cosine_scale"]),
            )
            student.load_state_dict(load_checkpoint(ckpt_p)["student"])
            exp_res = export_to_litert(
                student, out_dir=kd_root / "mobile", stem=f"student_{backbone}_e6", imgsz=int(cfg["imgsz"])
            )
            wrapper = build_raw_export_wrapper(student, imgsz=int(cfg["imgsz"])).cpu().eval()
            parity = verify_export_parity(
                wrapper, exp_res["tflite_path"], imgsz=int(cfg["imgsz"]), num_images=int(cfg["phase7"]["parity_images"])
            )
            export_info = {"export": exp_res, "parity": parity}
        except Exception as exc:
            export_info = f"export_error: {type(exc).__name__}: {exc}"
        status_path = kd_root / "results" / f"export_status_{backbone}.json"
        status_path.parent.mkdir(parents=True, exist_ok=True)
        status_path.write_text(json.dumps({"e6": e6_res, "litert": export_info}, indent=2), encoding="utf-8")
        print(json.dumps({"e6": e6_res, "litert": export_info}, indent=2))

    elif phase in {"all_ghostnet", "all_backbones"}:
        _ensure_dataset_materialized(kd_root, cfg, args.kaggle_input)
        wave_epochs = args.epochs if args.epochs is not None else (15 if phase == "all_ghostnet" else 14)

        def _train_job(exp: str, bb: str, bs_override: Optional[int] = None) -> List[str]:
            cmd = [
                "--phase",
                "3" if exp == "E1" else "4",
                "--backbone",
                bb,
                "--seed",
                str(args.seed),
                "--epochs",
                str(wave_epochs),
                "--val-interval",
                str(args.val_interval),
                "--eval-test",
            ]
            if exp != "E1":
                cmd.extend(["--exp", exp])
            bs_val = bs_override if bs_override is not None else args.batch_size
            if bs_val is not None:
                cmd.extend(["--batch-size", str(bs_val)])
            if args.resume:
                cmd.append("--resume")
            return cmd

        def _e6_job(bb: str, bs_override: Optional[int] = None) -> List[str]:
            cmd = [
                "--phase",
                "7",
                "--backbone",
                bb,
                "--seed",
                str(args.seed),
                "--epochs",
                str(wave_epochs),
                "--val-interval",
                str(args.val_interval),
                "--final",
            ]
            bs_val = bs_override if bs_override is not None else args.batch_size
            if bs_val is not None:
                cmd.extend(["--batch-size", str(bs_val)])
            if args.resume:
                cmd.append("--resume")
            return cmd

        def _adapt_job(bb: str) -> List[str]:
            return [
                "--phase",
                "6",
                "--exp",
                "E4",
                "--backbone",
                bb,
                "--seed",
                str(args.seed),
                "--final",
            ]

        if phase == "all_ghostnet":
            bb = "ghostnet_100"
            _warm_timm_backbones([bb], bool(cfg["student"]["backbone_pretrained"]))
            _run_parallel_wave([_train_job("E1", bb), _train_job("E2", bb)], kd_root, cfg_path, args.kaggle_input)
            _run_parallel_wave([_train_job("E3", bb), _train_job("E4", bb)], kd_root, cfg_path, args.kaggle_input)
            _run_parallel_wave([_e6_job(bb), _adapt_job(bb)], kd_root, cfg_path, args.kaggle_input)
        else:
            _warm_timm_backbones(
                ["mobilenetv3_large_100", "resnet18", "resnet50"],
                bool(cfg["student"]["backbone_pretrained"]),
            )
            _run_parallel_wave(
                [_train_job("E1", "mobilenetv3_large_100"), _train_job("E4", "mobilenetv3_large_100")],
                kd_root,
                cfg_path,
                args.kaggle_input,
            )
            _run_parallel_wave(
                [_train_job("E1", "resnet18"), _train_job("E4", "resnet18")],
                kd_root,
                cfg_path,
                args.kaggle_input,
            )
            _run_parallel_wave(
                [_train_job("E1", "resnet50", bs_override=8), _train_job("E4", "resnet50", bs_override=8)],
                kd_root,
                cfg_path,
                args.kaggle_input,
            )
        _run_single_phase("5", kd_root, cfg, cfg_path, args, backbone)


def main(argv: Optional[Sequence[str]] = None) -> None:
    default_phases = os.environ.get("KD_PHASES", "all_ghostnet")
    parser = argparse.ArgumentParser(description="Kaggle runner for YOLO26s KD pipeline.")
    parser.add_argument(
        "--phase",
        default=default_phases,
        help="Comma-separated phases to run in order (e.g. 'all_ghostnet' or 'smoke,0,1,2').",
    )
    parser.add_argument("--config", default=None)
    parser.add_argument("--kaggle-input", default="/kaggle/input")
    parser.add_argument("--backbone", default=None)
    parser.add_argument("--exp", default="E4", choices=["E1", "E2", "E3", "E4", "E6"])
    parser.add_argument("--seed", type=int, default=0)
    parser.add_argument("--epochs", type=int, default=None)
    parser.add_argument("--batch-size", type=int, default=None)
    parser.add_argument("--val-interval", type=int, default=3)
    parser.add_argument("--eval-test", action="store_true")
    parser.add_argument("--tune", action="store_true")
    parser.add_argument("--resume", action="store_true")
    parser.add_argument("--final", action="store_true")
    parser.add_argument("--skip-pip", action="store_true")
    args, _ = parser.parse_known_args(argv)

    os.environ["WANDB_DISABLED"] = "true"
    os.environ["WANDB_MODE"] = "disabled"

    phases = _parse_phases(args.phase)
    kd_root = resolve_kd_root()
    sys.path = [str(kd_root)] + [
        p for p in sys.path if p not in {str(kd_root), "/kaggle", "/kaggle/src"}
    ]

    if not args.skip_pip:
        install_requirements(kd_root)
    import_prior_kaggle_outputs(kd_root, args.kaggle_input)

    from src.utils import load_config

    cfg_path = args.config or str(kd_root / "config.yaml")
    cfg = load_config(cfg_path)
    backbone = args.backbone or cfg["student"]["main_backbone"]

    for phase in phases:
        print(f"\n=== Running KD phase: {phase} ===")
        _run_single_phase(phase, kd_root, cfg, cfg_path, args, backbone)
        sync_outputs_to_kaggle_working(kd_root)


if __name__ == "__main__":
    main()
