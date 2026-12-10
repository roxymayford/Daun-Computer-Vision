"""Phase 7.3: Export static-input student graph (without NMS) to LiteRT (.tflite) & check parity."""

from __future__ import annotations

import argparse
import json
import logging
from pathlib import Path
from typing import Any, Dict, List, Optional, Sequence, Tuple

from .utils import KD_ROOT, ensure_dir, load_checkpoint, load_config

logger = logging.getLogger(__name__)


def build_raw_export_wrapper(student: Any, imgsz: int = 640):
    """Wrap backbone + FPN + raw FCOS/embedding heads without post-processing or NMS."""
    import torch
    import torch.nn as nn

    class RawStudentExportWrapper(nn.Module):
        def __init__(self, det: Any) -> None:
            super().__init__()
            self.backbone = det.detector.backbone
            self.head = det.detector.head
            self.embed_branch = det.embed_branch
            self.register_buffer("mean", torch.tensor([0.485, 0.456, 0.406]).view(1, 3, 1, 1))
            self.register_buffer("std", torch.tensor([0.229, 0.224, 0.225]).view(1, 3, 1, 1))

        def forward(self, x: torch.Tensor) -> Tuple[torch.Tensor, ...]:
            normed = (x - self.mean) / self.std
            feat_dict = self.backbone(normed)
            feats = list(feat_dict.values())
            # Raw per-level outputs concatenated or flattened for static TFLite signature
            cls_raw = self.head.classification_head(feats)
            cls_logits = (
                torch.cat(cls_raw, dim=1) if isinstance(cls_raw, (tuple, list)) else cls_raw
            )
            reg_raw = self.head.regression_head(feats)
            outs: List[torch.Tensor] = [cls_logits]
            if isinstance(reg_raw, (tuple, list)):
                outs.extend(list(reg_raw))
            else:
                outs.append(reg_raw)
            if self.embed_branch is not None:
                p3_p5 = feats[:3]
                embeds = self.embed_branch(p3_p5)
                flat_embeds = torch.cat(
                    [e.flatten(2).transpose(1, 2) for e in embeds], dim=1
                )
                outs.append(flat_embeds)
            return tuple(outs)

    return RawStudentExportWrapper(student).eval()


def export_to_litert(
    student: Any,
    out_dir: str | Path,
    stem: str,
    imgsz: int = 640,
    quant: str = "fp32",
) -> Dict[str, Any]:
    """Export student graph to ONNX (check) and LiteRT `.tflite`."""
    import torch

    from .student import reparameterize_for_export

    dst_dir = ensure_dir(out_dir)
    student = reparameterize_for_export(student)
    wrapper = build_raw_export_wrapper(student, imgsz=imgsz).cpu().eval()
    sample = torch.rand((1, 3, imgsz, imgsz), dtype=torch.float32)

    with torch.no_grad():
        n_outs = len(wrapper(sample))
    out_names = ["cls_logits", "bbox_regs"]
    if n_outs == 3 and student.embed_branch is None:
        out_names.append("bbox_ctrness")
    elif n_outs == 3:
        out_names.append("embeddings")
    elif n_outs >= 4:
        out_names.extend(["bbox_ctrness", "embeddings"])
        for extra_idx in range(4, n_outs):
            out_names.append(f"extra_{extra_idx}")

    onnx_path = dst_dir / f"{stem}.onnx"
    onnx_kwargs = {
        "opset_version": 17,
        "input_names": ["images"],
        "output_names": out_names,
        "do_constant_folding": True,
    }
    try:
        torch.onnx.export(wrapper, (sample,), str(onnx_path), dynamo=False, **onnx_kwargs)
    except TypeError:
        torch.onnx.export(wrapper, (sample,), str(onnx_path), **onnx_kwargs)

    tflite_path = dst_dir / f"{stem}_{quant}.tflite"
    converter_used = None
    for mod_name in ("litert_torch", "ai_edge_torch"):
        try:
            conv_mod = __import__(mod_name)
            edge_model = conv_mod.convert(wrapper, (sample,))
            edge_model.export(str(tflite_path))
            converter_used = mod_name
            break
        except ImportError:
            continue
        except Exception as exc:
            logger.warning("%s conversion failed: %s", mod_name, exc)

    if converter_used is None:
        raise RuntimeError(
            "Neither litert_torch nor ai_edge_torch succeeded. Install `litert-torch` on Kaggle."
        )

    return {
        "converter": converter_used,
        "onnx_path": str(onnx_path),
        "tflite_path": str(tflite_path),
        "tflite_mb": round(tflite_path.stat().st_size / (1024.0 ** 2), 4),
    }


def verify_export_parity(
    wrapper: Any,
    tflite_path: str | Path,
    imgsz: int = 640,
    num_images: int = 50,
    images: Optional[Sequence[Any]] = None,
) -> Dict[str, Any]:
    """Compare raw PyTorch vs `.tflite` outputs across up to 50 images."""
    import numpy as np
    import torch

    try:
        from ai_edge_litert.interpreter import Interpreter
    except ImportError:
        try:
            from tflite_runtime.interpreter import Interpreter
        except ImportError:
            import tensorflow as tf

            Interpreter = tf.lite.Interpreter

    interp = Interpreter(model_path=str(tflite_path))
    interp.allocate_tensors()
    in_det = interp.get_input_details()[0]
    out_dets = interp.get_output_details()

    box_diffs: List[float] = []
    cls_diffs: List[float] = []
    emb_cos: List[float] = []

    count = len(images) if images is not None else num_images
    with torch.no_grad():
        for i in range(count):
            x = images[i].unsqueeze(0).cpu() if images is not None else torch.rand((1, 3, imgsz, imgsz))
            pt_outs = wrapper(x)

            interp.set_tensor(in_det["index"], x.numpy().astype(np.float32))
            interp.invoke()
            tfl_outs = [interp.get_tensor(d["index"]) for d in out_dets]

            pt_cls = pt_outs[0].numpy()
            pt_box = pt_outs[1].numpy()
            cls_diffs.append(float(np.max(np.abs(pt_cls - tfl_outs[0]))))
            box_diffs.append(float(np.max(np.abs(pt_box - tfl_outs[1]))))
            if getattr(wrapper, "embed_branch", None) is not None and len(pt_outs) >= 3 and len(tfl_outs) >= 3:
                pt_emb = pt_outs[-1].numpy()
                tfl_emb = next(
                    (arr for arr in tfl_outs if tuple(arr.shape) == tuple(pt_emb.shape)),
                    tfl_outs[-1],
                )
                a = pt_emb.reshape(-1, pt_emb.shape[-1])
                b = tfl_emb.reshape(-1, tfl_emb.shape[-1])
                num = np.sum(a * b, axis=-1)
                den = np.clip(np.linalg.norm(a, axis=-1) * np.linalg.norm(b, axis=-1), 1e-12, None)
                emb_cos.append(float(np.mean(num / den)))

    return {
        "checked_images": count,
        "cls_max_abs_diff": round(max(cls_diffs) if cls_diffs else 0.0, 6),
        "box_max_abs_diff": round(max(box_diffs) if box_diffs else 0.0, 6),
        "embed_mean_cosine": round(float(np.mean(emb_cos)), 6) if emb_cos else None,
    }


def main(argv: Optional[Sequence[str]] = None) -> None:
    parser = argparse.ArgumentParser(description="Export KD student to LiteRT (.tflite).")
    parser.add_argument("--config", default=None)
    parser.add_argument("--backbone", default=None)
    parser.add_argument("--ckpt", default=None)
    parser.add_argument("--quant", default="fp32", choices=["fp32", "fp16", "int8"])
    parser.add_argument("--e6", action="store_true")
    parser.add_argument("--smoke", action="store_true")
    args = parser.parse_args(argv)

    cfg = load_config(args.config)
    backbone = args.backbone or cfg["student"]["main_backbone"]
    imgsz = int(cfg["imgsz"])

    from .student import build_student

    is_e6 = args.e6 or args.smoke
    student = build_student(
        backbone_name=backbone,
        num_classes=int(cfg["num_classes"]),
        pretrained=False,
        fpn_channels=int(cfg["student"]["fpn_channels"]),
        imgsz=imgsz,
        class_agnostic=is_e6,
        embed_dim=int(cfg["phase7"]["embed_dim"]) if is_e6 else 0,
        cosine_scale=float(cfg["phase7"]["cosine_scale"]),
    )
    if args.ckpt:
        student.load_state_dict(load_checkpoint(args.ckpt)["student"])

    stem = f"student_{backbone}_{'e6' if is_e6 else 'kd'}"
    exp_res = export_to_litert(
        student, out_dir=KD_ROOT / "mobile", stem=stem, imgsz=imgsz, quant=args.quant
    )
    wrapper = build_raw_export_wrapper(student, imgsz=imgsz).cpu().eval()
    n_chk = 2 if args.smoke else int(cfg["phase7"]["parity_images"])
    parity = verify_export_parity(wrapper, exp_res["tflite_path"], imgsz=imgsz, num_images=n_chk)
    print(json.dumps({"export": exp_res, "parity": parity}, indent=2))


if __name__ == "__main__":
    main()
