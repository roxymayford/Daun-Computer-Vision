"""Training pipeline for E1 (no KD), E2/E3/E4 (KD ablations), and E6 (adaptive student).

Supports AMP, cosine LR decay, early stopping (`patience=12`), best-checkpoint saving on
`val mAP@0.5:0.95`, checkpoint resume, hyperparameter sweep (`--tune`), and `--smoke`.
"""

from __future__ import annotations

import argparse
import itertools
import json
import math
import os
import time
from pathlib import Path
from typing import Any, Dict, List, Optional, Sequence, Set

from .utils import (
    BASE_CLASSES,
    CANONICAL_NAMES,
    KD_ROOT,
    append_csv_row,
    ensure_dir,
    is_run_completed,
    load_checkpoint,
    load_config,
    resolve_kd_path,
    save_checkpoint,
    set_seed,
)


def _compute_embed_loss(
    student: Any,
    student_extras: Dict[str, Any],
    targets: List[Dict[str, Any]],
    base_yolo_to_idx: Dict[int, int],
    imgsz: int,
) -> Any:
    """Sample 128-d L2 embeddings at GT box centers across P3..P5 and compute CosineCE."""
    import torch
    import torch.nn.functional as F

    embed_maps = student_extras.get("embed_maps")
    if not embed_maps or student.cosine_cls is None:
        return None

    strides = (8, 16, 32)
    collected_embs: List[Any] = []
    collected_lbls: List[int] = []

    for b_idx, tgt in enumerate(targets):
        boxes = tgt["boxes"]
        labels = tgt["labels"]
        orig_labels = tgt.get("orig_labels")
        if len(boxes) == 0:
            continue
        for idx, (box, tv_lbl) in enumerate(zip(boxes, labels)):
            raw_cid = (
                int(orig_labels[idx].item())
                if orig_labels is not None
                else (int(tv_lbl.item()) - 1)
            )
            if raw_cid not in base_yolo_to_idx:
                continue
            x1, y1, x2, y2 = box.tolist()
            area = max(1.0, (x2 - x1) * (y2 - y1))
            lvl = 0 if area < (64.0 ** 2) else (1 if area < (128.0 ** 2) else 2)
            fmap = embed_maps[lvl]
            _, _, fh, fw = fmap.shape
            cx = (x1 + x2) * 0.5 / float(strides[lvl])
            cy = (y1 + y2) * 0.5 / float(strides[lvl])
            gx = max(0, min(fw - 1, int(round(cx))))
            gy = max(0, min(fh - 1, int(round(cy))))
            collected_embs.append(fmap[b_idx, :, gy, gx])
            collected_lbls.append(base_yolo_to_idx[raw_cid])

    if not collected_embs:
        return embed_maps[0].sum() * 0.0

    emb_batch = torch.stack(collected_embs, dim=0)
    lbl_tensor = torch.tensor(collected_lbls, dtype=torch.int64, device=emb_batch.device)
    logits = student.cosine_cls(emb_batch)
    return F.cross_entropy(logits, lbl_tensor)


def run_smoke_test(cfg: Dict[str, Any]) -> Dict[str, Any]:
    """Verify forward+backward of E4 and E6 with 1 positive + 1 empty-negative tensor."""
    import torch

    from .distill import DistillationLoss
    from .student import build_student
    from .teacher import YOLO26Teacher
    from .utils import get_device

    device = get_device()
    imgsz = int(cfg["imgsz"])
    teacher_w = resolve_kd_path(cfg["teacher"]["weights"])
    if not teacher_w.is_file():
        teacher_w = (KD_ROOT / cfg["comparator"]["weights"]).resolve()
    if not teacher_w.is_file():
        teacher_w = Path(cfg["teacher"]["init_weights"])

    teacher = YOLO26Teacher(str(teacher_w), num_classes=int(cfg["num_classes"]), device=device)
    t_channels = teacher.feature_channels(imgsz=imgsz)

    imgs = [
        torch.rand((3, imgsz, imgsz), device=device),
        torch.rand((3, imgsz, imgsz), device=device),
    ]
    targets = [
        {
            "boxes": torch.tensor([[64.0, 64.0, 220.0, 220.0], [300.0, 300.0, 460.0, 460.0]], device=device),
            "labels": torch.tensor([1, 3], dtype=torch.int64, device=device),
            "orig_labels": torch.tensor([0, 2], dtype=torch.int64, device=device),
            "image_id": torch.tensor([0], device=device),
            "is_negative": False,
        },
        {
            "boxes": torch.zeros((0, 4), dtype=torch.float32, device=device),
            "labels": torch.zeros((0,), dtype=torch.int64, device=device),
            "orig_labels": torch.zeros((0,), dtype=torch.int64, device=device),
            "image_id": torch.tensor([1], device=device),
            "is_negative": True,
        },
    ]

    results: Dict[str, Any] = {"teacher_weights": str(teacher_w), "teacher_channels": t_channels}
    for exp_id in ("E4", "E6"):
        is_e6 = exp_id == "E6"
        student = build_student(
            backbone_name=cfg["student"]["main_backbone"],
            num_classes=int(cfg["num_classes"]),
            pretrained=False,
            fpn_channels=int(cfg["student"]["fpn_channels"]),
            imgsz=imgsz,
            class_agnostic=is_e6,
            embed_dim=int(cfg["phase7"]["embed_dim"]) if is_e6 else 0,
            cosine_scale=float(cfg["phase7"]["cosine_scale"]),
            head=cfg["student"]["head"],
        ).to(device)
        student.train()
        kd_loss_fn = DistillationLoss(
            exp_id=exp_id,
            student_channels=[int(cfg["student"]["fpn_channels"])] * 3,
            teacher_channels=t_channels,
        ).to(device)

        batch_tensor = torch.stack(imgs, dim=0)
        t_feats, t_logits = teacher.extract(batch_tensor)
        e6_targets = targets
        if is_e6:
            e6_targets = [
                {**t, "labels": torch.ones_like(t["labels"])} if len(t["labels"]) > 0 else t
                for t in targets
            ]
        det_losses, extras = student(imgs, e6_targets)
        embed_l = None
        if is_e6:
            base_map = {CANONICAL_NAMES.index(c): i for i, c in enumerate(BASE_CLASSES)}
            embed_l = _compute_embed_loss(student, extras, targets, base_map, imgsz)

        total, metrics = kd_loss_fn(det_losses, extras, t_feats, t_logits, embed_loss=embed_l)
        total.backward()
        results[exp_id] = metrics

    teacher.close()
    return results


def train_experiment(
    cfg: Dict[str, Any],
    exp_id: str,
    backbone: str,
    seed: int,
    epochs: Optional[int] = None,
    batch_size: Optional[int] = None,
    lambda_feat: Optional[float] = None,
    lambda_logit: Optional[float] = None,
    temperature: Optional[float] = None,
    resume: bool = False,
    is_tune: bool = False,
    val_interval: int = 2,
    eval_test: bool = False,
) -> Dict[str, Any]:
    """Train one student experiment (`E1..E4` or `E6`) and evaluate on val/test."""
    import torch
    from torch.utils.data import DataLoader

    from .data import YoloTorchvisionDataset, detection_collate_fn
    from .distill import DistillationLoss
    from .evaluate import evaluate_detector, measure_model_profile
    from .student import build_student
    from .teacher import YOLO26Teacher
    from .utils import get_device

    set_seed(seed)
    device = get_device()
    exp = exp_id.upper()
    is_e6 = exp == "E6"

    imgsz = int(cfg["imgsz"])
    n_epochs = int(epochs or cfg["train"]["epochs"])
    bs = int(batch_size or cfg["train"]["batch_size"])
    patience = int(cfg["train"]["patience"])
    lam_f = float(lambda_feat if lambda_feat is not None else cfg["kd"]["lambda_feat"])
    lam_l = float(lambda_logit if lambda_logit is not None else cfg["kd"]["lambda_logit"])
    temp = float(temperature if temperature is not None else cfg["kd"]["temperature"])
    use_amp = bool(cfg["train"]["amp"]) and device.type == "cuda"

    allowed_classes: Optional[Set[int]] = None
    base_yolo_to_idx: Dict[int, int] = {}
    if is_e6:
        base_names = list(cfg["phase7"]["base_classes"])
        allowed_classes = {CANONICAL_NAMES.index(name) for name in base_names}
        base_yolo_to_idx = {CANONICAL_NAMES.index(name): i for i, name in enumerate(base_names)}

    data_root = cfg["data"]["merged_root"]
    train_ds = YoloTorchvisionDataset(
        data_root,
        split="train",
        imgsz=imgsz,
        is_train=True,
        num_classes=int(cfg["num_classes"]),
        allowed_classes=allowed_classes,
        class_agnostic=is_e6,
    )
    val_ds = YoloTorchvisionDataset(
        data_root,
        split="val",
        imgsz=imgsz,
        is_train=False,
        num_classes=int(cfg["num_classes"]),
        allowed_classes=allowed_classes,
        class_agnostic=is_e6,
    )
    pin_mem = device.type == "cuda"
    dl_workers = int(os.environ.get("KD_NUM_WORKERS", cfg["train"]["num_workers"]))
    train_loader = DataLoader(
        train_ds,
        batch_size=bs,
        shuffle=True,
        num_workers=dl_workers,
        collate_fn=detection_collate_fn,
        pin_memory=pin_mem,
        drop_last=False,
    )
    val_loader = DataLoader(
        val_ds,
        batch_size=bs,
        shuffle=False,
        num_workers=dl_workers,
        collate_fn=detection_collate_fn,
        pin_memory=pin_mem,
    )

    teacher: Optional[YOLO26Teacher] = None
    teacher_channels = [128, 256, 512]
    if exp != "E1":
        t_weights = resolve_kd_path(cfg["teacher"]["weights"])
        if not t_weights.is_file():
            raise FileNotFoundError(
                f"Teacher weights not found at {t_weights}. Run Phase 1 teacher training first."
            )
        teacher = YOLO26Teacher(t_weights, num_classes=int(cfg["num_classes"]), device=device)
        teacher_channels = teacher.feature_channels(imgsz=imgsz)

    student = build_student(
        backbone_name=backbone,
        num_classes=int(cfg["num_classes"]),
        pretrained=bool(cfg["student"]["backbone_pretrained"]),
        fpn_channels=int(cfg["student"]["fpn_channels"]),
        imgsz=imgsz,
        class_agnostic=is_e6,
        embed_dim=int(cfg["phase7"]["embed_dim"]) if is_e6 else 0,
        cosine_scale=float(cfg["phase7"]["cosine_scale"]),
        head=cfg["student"]["head"],
    ).to(device)

    kd_loss_fn = DistillationLoss(
        exp_id=exp,
        student_channels=[int(cfg["student"]["fpn_channels"])] * 3,
        teacher_channels=teacher_channels,
        lambda_feat=lam_f,
        lambda_logit=lam_l,
        temperature=temp,
        feat_loss_type=cfg["kd"]["feat_loss"],
        logit_loss_type=cfg["kd"]["logit_loss"],
    ).to(device)

    params = [p for p in student.parameters() if p.requires_grad] + [
        p for p in kd_loss_fn.parameters() if p.requires_grad
    ]
    optimizer = torch.optim.SGD(
        params,
        lr=float(cfg["train"]["lr"]),
        momentum=float(cfg["train"]["momentum"]),
        weight_decay=float(cfg["train"]["weight_decay"]),
    )
    scheduler = torch.optim.lr_scheduler.CosineAnnealingLR(optimizer, T_max=max(1, n_epochs))
    scaler = torch.amp.GradScaler("cuda", enabled=use_amp)

    tag = f"{exp}_{backbone}_seed{seed}" + ("_tune" if is_tune else "")
    best_ckpt = KD_ROOT / "weights" / f"{tag}_best.pt"
    last_ckpt = KD_ROOT / "weights" / f"{tag}_last.pt"
    history_csv = KD_ROOT / "results" / f"{tag}_history.csv"

    start_epoch = 0
    best_map50_95 = -1.0
    best_map50 = 0.0
    no_improve = 0
    if resume and last_ckpt.is_file():
        state = load_checkpoint(last_ckpt, map_location="cpu")
        student.load_state_dict(state["student"])
        kd_loss_fn.load_state_dict(state["kd_loss"])
        optimizer.load_state_dict(state["optimizer"])
        scheduler.load_state_dict(state["scheduler"])
        start_epoch = int(state["epoch"]) + 1
        best_map50_95 = float(state["best_map50_95"])
        best_map50 = float(state["best_map50"])
        no_improve = int(state.get("no_improve", 0))

    hist_fields = [
        "epoch",
        "train_loss",
        "loss_det",
        "loss_feat",
        "loss_logit",
        "val_map50",
        "val_map50_95",
        "lr",
    ]

    def _predict_batch(imgs_batch: Sequence[Any]) -> Any:
        with torch.no_grad():
            preds, _ = student([im.to(device) for im in imgs_batch], None)
        return preds

    interval = max(1, int(val_interval))
    epochs_since_val = 0
    best_score = best_map50_95 if best_map50_95 >= 0.0 else (best_map50 if best_map50 > 0.0 else -1.0)

    for epoch in range(start_epoch, n_epochs):
        ep_t0 = time.perf_counter()
        student.train()
        kd_loss_fn.train()
        running = {"loss_total": 0.0, "loss_det": 0.0, "loss_feat": 0.0, "loss_logit": 0.0}
        steps = 0

        for images, targets in train_loader:
            dev_imgs = [im.to(device, non_blocking=True) for im in images]
            dev_targets = [
                {
                    k: (v.to(device, non_blocking=True) if hasattr(v, "to") else v)
                    for k, v in t.items()
                }
                for t in targets
            ]
            t_feats, t_logits = (None, None)
            if teacher is not None:
                batch_tensor = torch.stack(dev_imgs, dim=0)
                with torch.amp.autocast("cuda", enabled=use_amp):
                    t_feats, t_logits = teacher.extract(batch_tensor)

            optimizer.zero_grad(set_to_none=True)
            with torch.amp.autocast("cuda", enabled=use_amp):
                det_losses, extras = student(dev_imgs, dev_targets)
                embed_l = (
                    _compute_embed_loss(student, extras, dev_targets, base_yolo_to_idx, imgsz)
                    if is_e6
                    else None
                )
                total_loss, step_metrics = kd_loss_fn(
                    det_losses, extras, t_feats, t_logits, embed_loss=embed_l
                )

            scaler.scale(total_loss).backward()
            scaler.unscale_(optimizer)
            torch.nn.utils.clip_grad_norm_(params, float(cfg["train"]["grad_clip"]))
            scaler.step(optimizer)
            scaler.update()

            for k in running:
                running[k] += step_metrics.get(k, 0.0)
            steps += 1

        scheduler.step()
        epochs_since_val += 1
        should_val = (epoch == 0) or ((epoch + 1) % interval == 0) or (epoch == n_epochs - 1)
        val_m50_str: Any = ""
        val_m95_str: Any = ""

        if should_val:
            student.eval()
            val_metrics = evaluate_detector(
                _predict_batch,
                val_loader,
                split="val",
                fpr_confs=cfg["eval"]["fpr_confs"],
                labels_are_one_indexed=True,
            )
            val_m50 = float(val_metrics["map50"])
            val_m95 = float(val_metrics["map50_95"])
            val_m50_str = val_m50
            val_m95_str = val_m95

            val_score = val_m95 if val_m95 >= 0.0 else val_m50
            if val_score > best_score or not best_ckpt.is_file():
                best_score = val_score
                best_map50_95 = val_m95
                best_map50 = val_m50
                no_improve = 0
                save_checkpoint(
                    {
                        "epoch": epoch,
                        "student": student.state_dict(),
                        "kd_loss": kd_loss_fn.state_dict(),
                        "best_map50": best_map50,
                        "best_map50_95": best_map50_95,
                        "backbone": backbone,
                        "exp": exp,
                        "seed": seed,
                    },
                    best_ckpt,
                )
            else:
                no_improve += epochs_since_val
            epochs_since_val = 0

        denom = float(max(1, steps))
        append_csv_row(
            history_csv,
            hist_fields,
            {
                "epoch": epoch + 1,
                "train_loss": round(running["loss_total"] / denom, 5),
                "loss_det": round(running["loss_det"] / denom, 5),
                "loss_feat": round(running["loss_feat"] / denom, 5),
                "loss_logit": round(running["loss_logit"] / denom, 5),
                "val_map50": val_m50_str,
                "val_map50_95": val_m95_str,
                "lr": round(optimizer.param_groups[0]["lr"], 7),
            },
        )
        ep_sec = time.perf_counter() - ep_t0
        rem_min = ((n_epochs - (epoch + 1)) * ep_sec) / 60.0
        print(
            f"[{exp}/{backbone} s{seed}] Epoch {epoch + 1}/{n_epochs} | "
            f"loss={running['loss_total'] / denom:.4f} | "
            f"val_m50={val_m50_str if val_m50_str != '' else '-'} | "
            f"val_m95={val_m95_str if val_m95_str != '' else '-'} | "
            f"{ep_sec:.0f}s/ep | ETA {rem_min:.0f}m",
            flush=True,
        )

        save_checkpoint(
            {
                "epoch": epoch,
                "student": student.state_dict(),
                "kd_loss": kd_loss_fn.state_dict(),
                "optimizer": optimizer.state_dict(),
                "scheduler": scheduler.state_dict(),
                "best_map50": best_map50,
                "best_map50_95": best_map50_95,
                "no_improve": no_improve,
            },
            last_ckpt,
        )
        if should_val and no_improve >= patience:
            break

    if not best_ckpt.is_file():
        save_checkpoint(
            {
                "epoch": max(0, n_epochs - 1),
                "student": student.state_dict(),
                "kd_loss": kd_loss_fn.state_dict(),
                "best_map50": best_map50,
                "best_map50_95": best_map50_95,
                "backbone": backbone,
                "exp": exp,
                "seed": seed,
            },
            best_ckpt,
        )

    if teacher is not None:
        teacher.close()
        del teacher
    if device.type == "cuda":
        torch.cuda.empty_cache()

    test_res: Dict[str, Any] = {}
    prof: Dict[str, Any] = {}
    if eval_test and not is_tune:
        if best_ckpt.is_file():
            best_state = load_checkpoint(best_ckpt, map_location="cpu")
            student.load_state_dict(best_state["student"])
        student.to(device).eval()
        test_ds = YoloTorchvisionDataset(
            data_root,
            split="test",
            imgsz=imgsz,
            is_train=False,
            num_classes=int(cfg["num_classes"]),
            allowed_classes=allowed_classes,
            class_agnostic=is_e6,
        )
        test_loader = DataLoader(
            test_ds,
            batch_size=bs,
            shuffle=False,
            num_workers=dl_workers,
            collate_fn=detection_collate_fn,
            pin_memory=pin_mem,
        )
        test_res = evaluate_detector(
            _predict_batch,
            test_loader,
            split="test",
            allow_test=True,
            fpr_confs=cfg["eval"]["fpr_confs"],
            labels_are_one_indexed=True,
        )
        prof = measure_model_profile(
            student,
            imgsz=imgsz,
            device=device,
            warmup=int(cfg["eval"]["latency_warmup"]),
            runs=int(cfg["eval"]["latency_runs"]),
            is_ultralytics=False,
        )

    summary_name = (
        "tune_kd.csv"
        if is_tune
        else (f"{exp}_{backbone}_train.csv" if is_e6 else f"{exp}_{backbone}.csv")
    )
    summary_csv = KD_ROOT / "results" / summary_name
    sum_fields = [
        "exp",
        "backbone",
        "seed",
        "lambda_feat",
        "lambda_logit",
        "temperature",
        "best_val_map50",
        "best_val_map50_95",
        "test_map50",
        "test_map50_95",
        "neg_fpr_035",
        "neg_fpr_065",
        "params_m",
        "gflops",
        "size_mb",
        "latency_fp32_ms",
        "latency_fp16_ms",
        "best_ckpt",
    ]
    summary_row = {
        "exp": exp,
        "backbone": backbone,
        "seed": seed,
        "lambda_feat": lam_f,
        "lambda_logit": lam_l,
        "temperature": temp,
        "best_val_map50": best_map50,
        "best_val_map50_95": best_map50_95,
        "test_map50": test_res.get("map50", ""),
        "test_map50_95": test_res.get("map50_95", ""),
        "neg_fpr_035": test_res.get("neg_fpr_035", ""),
        "neg_fpr_065": test_res.get("neg_fpr_065", ""),
        "params_m": prof.get("params_m", ""),
        "gflops": prof.get("gflops", ""),
        "size_mb": prof.get("size_mb", ""),
        "latency_fp32_ms": prof.get("latency_fp32_ms", ""),
        "latency_fp16_ms": prof.get("latency_fp16_ms", ""),
        "best_ckpt": str(best_ckpt),
    }
    append_csv_row(summary_csv, sum_fields, summary_row)
    return summary_row


def run_hyperparam_tune(cfg: Dict[str, Any], backbone: str) -> List[Dict[str, Any]]:
    """Run val-only KD sweep (1 seed x 30 epochs) within Kaggle GPU budget."""
    grid = cfg["kd"]["tune_grid"]
    tune_csv = KD_ROOT / "results" / "tune_kd.csv"
    results: List[Dict[str, Any]] = []
    seed = int(cfg["train"]["tune_seeds"][0])
    tune_epochs = int(cfg["train"]["tune_epochs"])

    for lf, ll, temp in itertools.product(
        grid["lambda_feat"], grid["lambda_logit"], grid["temperature"]
    ):
        key = {
            "exp": "E4",
            "backbone": backbone,
            "seed": seed,
            "lambda_feat": lf,
            "lambda_logit": ll,
            "temperature": temp,
        }
        if is_run_completed(tune_csv, key):
            continue
        res = train_experiment(
            cfg,
            exp_id="E4",
            backbone=backbone,
            seed=seed,
            epochs=tune_epochs,
            lambda_feat=lf,
            lambda_logit=ll,
            temperature=temp,
            is_tune=True,
        )
        results.append(res)
    return results


def main(argv: Optional[Sequence[str]] = None) -> None:
    parser = argparse.ArgumentParser(description="Train KD student or run smoke test.")
    parser.add_argument("--config", default=None)
    parser.add_argument("--exp", default="E4", choices=["E1", "E2", "E3", "E4", "E6"])
    parser.add_argument("--backbone", default=None)
    parser.add_argument("--seed", type=int, default=0)
    parser.add_argument("--epochs", type=int, default=None)
    parser.add_argument("--batch-size", type=int, default=None)
    parser.add_argument("--lambda-feat", type=float, default=None)
    parser.add_argument("--lambda-logit", type=float, default=None)
    parser.add_argument("--temperature", type=float, default=None)
    parser.add_argument("--tune", action="store_true")
    parser.add_argument("--resume", action="store_true")
    parser.add_argument("--smoke", action="store_true")
    parser.add_argument("--val-interval", type=int, default=2)
    parser.add_argument("--eval-test", action="store_true")
    args = parser.parse_args(argv)

    cfg = load_config(args.config)
    if args.smoke:
        out = run_smoke_test(cfg)
        print(json.dumps(out, indent=2))
        return

    backbone = args.backbone or cfg["student"]["main_backbone"]
    if args.tune:
        out = run_hyperparam_tune(cfg, backbone=backbone)
    else:
        out = train_experiment(
            cfg,
            exp_id=args.exp,
            backbone=backbone,
            seed=args.seed,
            epochs=args.epochs,
            batch_size=args.batch_size,
            lambda_feat=args.lambda_feat,
            lambda_logit=args.lambda_logit,
            temperature=args.temperature,
            resume=args.resume,
            val_interval=args.val_interval,
            eval_test=args.eval_test,
        )
    print(json.dumps(out, indent=2))


if __name__ == "__main__":
    main()
