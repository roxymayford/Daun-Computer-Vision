"""Phase 6: Domain-shift zero-shot & few-shot adaptation (`field_test` + synthetic corruptions)."""

from __future__ import annotations

import argparse
import io
import json
import random
from pathlib import Path
from typing import Any, Dict, List, Optional, Sequence

from PIL import Image, ImageEnhance, ImageFilter

from .utils import KD_ROOT, append_csv_row, ensure_dir, load_checkpoint, load_config, resolve_kd_path, set_seed


def apply_synthetic_corruption(img: Image.Image, kind: str, seed: int = 0) -> Image.Image:
    """Apply deterministic synthetic domain corruption (brightness, blur, jpeg, noise)."""
    rng = random.Random(seed)
    if kind == "brightness":
        return ImageEnhance.Brightness(img).enhance(0.55)
    if kind == "blur":
        return img.filter(ImageFilter.GaussianBlur(radius=2.0))
    if kind == "jpeg":
        buf = io.BytesIO()
        img.save(buf, format="JPEG", quality=20)
        buf.seek(0)
        return Image.open(buf).convert("RGB")
    if kind == "noise":
        rgb = img.convert("RGB")
        px = list(rgb.getdata())
        noisy = [
            (
                max(0, min(255, r + rng.randint(-28, 28))),
                max(0, min(255, g + rng.randint(-28, 28))),
                max(0, min(255, b + rng.randint(-28, 28))),
            )
            for (r, g, b) in px
        ]
        out = Image.new("RGB", rgb.size)
        out.putdata(noisy)
        return out
    raise ValueError(f"Unsupported corruption kind '{kind}'")


def save_corruption_protocol(cfg: Dict[str, Any]) -> Path:
    proto = {
        "real_domain_splits": ["field_val", "field_test"],
        "synthetic_corruptions": {
            "brightness": {"factor": 0.55},
            "blur": {"gaussian_radius": 2.0},
            "jpeg": {"quality": 20},
            "noise": {"uniform_rgb_delta": [-28, 28]},
        },
        "shots": cfg["adapt"]["shots"],
    }
    out_p = KD_ROOT / "results" / "corruption_protocol.json"
    ensure_dir(out_p.parent)
    out_p.write_text(json.dumps(proto, indent=2) + "\n", encoding="utf-8")
    return out_p


def run_domain_adaptation(
    cfg: Dict[str, Any],
    backbone: str,
    e1_ckpt: str | Path,
    kd_ckpt: str | Path,
    seed: int = 0,
    allow_test: bool = False,
) -> List[Dict[str, Any]]:
    """Evaluate zero-shot on real field split & run k-shot fine-tuning from field_val."""
    import torch
    from torch.utils.data import DataLoader, Subset

    from .data import YoloTorchvisionDataset, detection_collate_fn
    from .evaluate import evaluate_detector
    from .student import build_student
    from .teacher import YOLO26Teacher
    from .utils import get_device

    set_seed(seed)
    device = get_device()
    save_corruption_protocol(cfg)
    imgsz = int(cfg["imgsz"])
    data_root = cfg["data"]["merged_root"]

    eval_split = "field_test" if allow_test else "field_val"
    eval_ds = YoloTorchvisionDataset(data_root, split=eval_split, imgsz=imgsz, is_train=False)
    eval_loader = DataLoader(eval_ds, batch_size=8, shuffle=False, collate_fn=detection_collate_fn)

    adapt_pool = YoloTorchvisionDataset(data_root, split="field_val", imgsz=imgsz, is_train=True)
    rng = random.Random(seed)
    pool_indices = list(range(len(adapt_pool)))
    rng.shuffle(pool_indices)

    out_csv = KD_ROOT / "results" / f"adapt_{backbone}.csv"
    fields = ["model", "condition", "shots", "split", "map50", "map50_95"]
    rows: List[Dict[str, Any]] = []

    def _eval_student(ckpt_path: Path, tag: str) -> None:
        model = build_student(backbone, num_classes=int(cfg["num_classes"]), pretrained=False, imgsz=imgsz).to(device)
        model.load_state_dict(load_checkpoint(ckpt_path)["student"])
        model.eval()
        def _predict_no_grad(imgs_batch: Sequence[Any], m: Any = model) -> Any:
            with torch.no_grad():
                return m([i.to(device) for i in imgs_batch], None)[0]

        m0 = evaluate_detector(
            lambda imgs: _predict_no_grad(imgs, model),
            eval_loader,
            split="test" if allow_test else "val",
            allow_test=allow_test,
        )
        row0 = {"model": tag, "condition": "zero_shot", "shots": 0, "split": eval_split, "map50": m0["map50"], "map50_95": m0["map50_95"]}
        append_csv_row(out_csv, fields, row0)
        rows.append(row0)

        for k in cfg["adapt"]["shots"]:
            k_count = min(len(pool_indices), int(k) * int(cfg["num_classes"]))
            ft_model = build_student(backbone, num_classes=int(cfg["num_classes"]), pretrained=False, imgsz=imgsz).to(device)
            ft_model.load_state_dict(load_checkpoint(ckpt_path)["student"])
            ft_model.train()
            opt = torch.optim.SGD(ft_model.parameters(), lr=float(cfg["adapt"]["lr"]), momentum=0.9)
            ft_loader = DataLoader(Subset(adapt_pool, pool_indices[:k_count]), batch_size=4, shuffle=True, collate_fn=detection_collate_fn)
            for _ in range(int(cfg["adapt"]["epochs"])):
                for imgs, tgts in ft_loader:
                    opt.zero_grad(set_to_none=True)
                    losses, _ = ft_model(
                        [i.to(device) for i in imgs],
                        [{kk: (vv.to(device) if hasattr(vv, "to") else vv) for kk, vv in t.items()} for t in tgts],
                    )
                    sum(losses.values()).backward()
                    opt.step()
            ft_model.eval()
            mk = evaluate_detector(
                lambda imgs, m=ft_model: _predict_no_grad(imgs, m),
                eval_loader,
                split="test" if allow_test else "val",
                allow_test=allow_test,
            )
            rk = {"model": tag, "condition": "few_shot", "shots": k, "split": eval_split, "map50": mk["map50"], "map50_95": mk["map50_95"]}
            append_csv_row(out_csv, fields, rk)
            rows.append(rk)

    t_w = resolve_kd_path(cfg["teacher"]["weights"])
    if t_w.is_file():
        teacher = YOLO26Teacher(t_w, num_classes=int(cfg["num_classes"]), device=device)
        tm = evaluate_detector(
            lambda imgs: teacher.predict_boxes(imgs, conf_thr=float(cfg["eval"]["conf_thr"]), imgsz=imgsz),
            eval_loader,
            split="test" if allow_test else "val",
            allow_test=allow_test,
            labels_are_one_indexed=False,
        )
        teacher.close()
        t_row = {"model": "teacher_yolo26s", "condition": "zero_shot", "shots": 0, "split": eval_split, "map50": tm["map50"], "map50_95": tm["map50_95"]}
        append_csv_row(out_csv, fields, t_row)
        rows.append(t_row)

    _eval_student(Path(e1_ckpt), f"E1_{backbone}")
    _eval_student(Path(kd_ckpt), f"KD_{backbone}")
    return rows


def main(argv: Optional[Sequence[str]] = None) -> None:
    parser = argparse.ArgumentParser(description="Phase 6 domain shift adaptation.")
    parser.add_argument("--config", default=None)
    parser.add_argument("--backbone", default=None)
    parser.add_argument("--e1-ckpt", required=True)
    parser.add_argument("--kd-ckpt", required=True)
    parser.add_argument("--seed", type=int, default=0)
    parser.add_argument("--final", action="store_true")
    args = parser.parse_args(argv)

    cfg = load_config(args.config)
    backbone = args.backbone or cfg["student"]["main_backbone"]
    res = run_domain_adaptation(
        cfg, backbone=backbone, e1_ckpt=args.e1_ckpt, kd_ckpt=args.kd_ckpt, seed=args.seed, allow_test=args.final
    )
    print(json.dumps(res, indent=2))


if __name__ == "__main__":
    main()
