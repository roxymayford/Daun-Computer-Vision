#!/usr/bin/env python3
"""Single-command Kaggle GPU T4 entrypoint for KD research (Phases 0-7 + smoke)."""

from __future__ import annotations

import argparse
import json
import os
import shutil
import subprocess
import sys
from pathlib import Path
from typing import Optional, Sequence

KD_ROOT = Path(__file__).resolve().parents[1]
if str(KD_ROOT) not in sys.path:
    sys.path.insert(0, str(KD_ROOT))


def install_requirements() -> None:
    req_file = KD_ROOT / "requirements.txt"
    pkgs = []
    for raw in req_file.read_text(encoding="utf-8").splitlines():
        line = raw.strip()
        if line and not line.startswith("#"):
            pkgs.append(line)
    if pkgs:
        subprocess.check_call([sys.executable, "-m", "pip", "install", "-q", *pkgs])


def sync_outputs_to_kaggle_working() -> None:
    kw_root = Path("/kaggle/working")
    if not kw_root.is_dir():
        return
    dst_base = kw_root / "kd_outputs"
    for sub in ("results", "figures", "mobile", "splits"):
        src = KD_ROOT / sub
        if src.is_dir():
            shutil.copytree(src, dst_base / sub, dirs_exist_ok=True)


def _ensure_dataset_materialized(cfg: dict, kaggle_input: str) -> str:
    from src.freeze_split import build_and_freeze_splits, materialize_from_manifests

    splits_dir = KD_ROOT / cfg["data"]["splits_dir"]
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


def main(argv: Optional[Sequence[str]] = None) -> None:
    parser = argparse.ArgumentParser(description="Kaggle runner for YOLO26s KD pipeline.")
    parser.add_argument(
        "--phase",
        required=True,
        choices=["smoke", "0", "1", "2", "3", "4", "5", "6", "7"],
    )
    parser.add_argument("--config", default=str(KD_ROOT / "config.yaml"))
    parser.add_argument("--kaggle-input", default="/kaggle/input")
    parser.add_argument("--backbone", default=None)
    parser.add_argument("--exp", default="E4", choices=["E1", "E2", "E3", "E4", "E6"])
    parser.add_argument("--seed", type=int, default=0)
    parser.add_argument("--epochs", type=int, default=None)
    parser.add_argument("--batch-size", type=int, default=None)
    parser.add_argument("--tune", action="store_true")
    parser.add_argument("--resume", action="store_true")
    parser.add_argument("--final", action="store_true")
    parser.add_argument("--skip-pip", action="store_true")
    args = parser.parse_args(argv)

    os.environ["WANDB_DISABLED"] = "true"
    os.environ["WANDB_MODE"] = "disabled"

    if not args.skip_pip:
        install_requirements()

    from src.utils import dump_env, load_config, resolve_kd_path

    cfg = load_config(args.config)
    backbone = args.backbone or cfg["student"]["main_backbone"]

    if args.phase == "smoke":
        from src.export import main as export_main
        from src.train import run_smoke_test

        res = run_smoke_test(cfg)
        export_main(["--config", args.config, "--smoke"])
        print(json.dumps({"smoke_train": res}, indent=2))

    elif args.phase == "0":
        from src.freeze_split import build_and_freeze_splits

        env_txt = dump_env(KD_ROOT / "results" / "env.txt")
        split_res = build_and_freeze_splits(
            input_root=args.kaggle_input,
            splits_dir=KD_ROOT / cfg["data"]["splits_dir"],
            out_root=cfg["data"]["merged_root"],
            expected_counts=cfg["data"]["expected_counts"],
        )
        print(env_txt)
        print(json.dumps(split_res, indent=2))

    elif args.phase == "1":
        from src.evaluate import run_phase1_eval
        from src.teacher import train_teacher

        data_yaml = _ensure_dataset_materialized(cfg, args.kaggle_input)
        t_weights = resolve_kd_path(cfg["teacher"]["weights"])
        if not t_weights.is_file():
            t_res = train_teacher(cfg, data_yaml=data_yaml, output_weights=t_weights)
            print(json.dumps({"teacher_train": t_res}, indent=2))
        eval_rows = run_phase1_eval(
            cfg, split="test" if args.final else "val", allow_test=args.final
        )
        print(json.dumps({"phase1_eval": eval_rows}, indent=2))

    elif args.phase == "2":
        import torch

        from src.data import YoloTorchvisionDataset, detection_collate_fn, visualize_gt_samples
        from src.student import build_student
        from src.teacher import YOLO26Teacher
        from src.utils import get_device

        _ensure_dataset_materialized(cfg, args.kaggle_input)
        ds = YoloTorchvisionDataset(
            cfg["data"]["merged_root"], split="train", imgsz=int(cfg["imgsz"]), is_train=True
        )
        saved = visualize_gt_samples(ds, KD_ROOT / "figures" / "gt_sanity_samples", n=10)
        batch = detection_collate_fn([ds[0], ds[1]])
        imgs = [im.to(get_device()) for im in batch[0]]
        t_w = resolve_kd_path(cfg["teacher"]["weights"])
        if not t_w.is_file():
            t_w = (KD_ROOT / cfg["comparator"]["weights"]).resolve()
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

    elif args.phase == "3":
        from src.train import train_experiment

        _ensure_dataset_materialized(cfg, args.kaggle_input)
        res = train_experiment(
            cfg,
            exp_id="E1",
            backbone=backbone,
            seed=args.seed,
            epochs=args.epochs,
            batch_size=args.batch_size,
            resume=args.resume,
        )
        print(json.dumps(res, indent=2))

    elif args.phase == "4":
        from src.train import run_hyperparam_tune, train_experiment

        _ensure_dataset_materialized(cfg, args.kaggle_input)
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
            )
        print(json.dumps(res, indent=2))

    elif args.phase == "5":
        from src.analyze import aggregate_experiment_csvs, generate_figures

        agg = aggregate_experiment_csvs()
        figs = generate_figures()
        print(json.dumps({"summary_md": agg["summary_md"], "figures": [str(p) for p in figs]}, indent=2))

    elif args.phase == "6":
        from src.adapt import run_domain_adaptation

        _ensure_dataset_materialized(cfg, args.kaggle_input)
        e1_ckpt = KD_ROOT / "weights" / f"E1_{backbone}_seed{args.seed}_best.pt"
        kd_ckpt = KD_ROOT / "weights" / f"{args.exp}_{backbone}_seed{args.seed}_best.pt"
        res = run_domain_adaptation(
            cfg, backbone=backbone, e1_ckpt=e1_ckpt, kd_ckpt=kd_ckpt, seed=args.seed, allow_test=args.final
        )
        print(json.dumps(res, indent=2))

    elif args.phase == "7":
        from src.embed_head import evaluate_base_novel_protocol
        from src.export import build_raw_export_wrapper, export_to_litert, verify_export_parity
        from src.student import build_student
        from src.train import train_experiment
        from src.utils import load_checkpoint

        _ensure_dataset_materialized(cfg, args.kaggle_input)
        ckpt_p = KD_ROOT / "weights" / f"E6_{backbone}_seed{args.seed}_best.pt"
        if not ckpt_p.is_file():
            train_experiment(
                cfg,
                exp_id="E6",
                backbone=backbone,
                seed=args.seed,
                epochs=args.epochs,
                batch_size=args.batch_size,
                resume=args.resume,
            )
        e6_res = evaluate_base_novel_protocol(
            cfg, backbone=backbone, ckpt_path=ckpt_p, seed=args.seed, allow_test=args.final
        )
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
            student, out_dir=KD_ROOT / "mobile", stem=f"student_{backbone}_e6", imgsz=int(cfg["imgsz"])
        )
        wrapper = build_raw_export_wrapper(student, imgsz=int(cfg["imgsz"])).cpu().eval()
        parity = verify_export_parity(
            wrapper, exp_res["tflite_path"], imgsz=int(cfg["imgsz"]), num_images=int(cfg["phase7"]["parity_images"])
        )
        print(json.dumps({"e6": e6_res, "export": exp_res, "parity": parity}, indent=2))

    sync_outputs_to_kaggle_working()


if __name__ == "__main__":
    main()
