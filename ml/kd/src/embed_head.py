"""Phase 7: Class-agnostic embedding head, cosine classifier, and versioned PrototypeBank.

Pure-Python helpers (`l2_normalize`, `cosine_similarity`, `PrototypeBank`, `compute_auroc`)
have zero PyTorch/NumPy dependencies so they run safely on local 2 GB RAM environments.
"""

from __future__ import annotations

import argparse
import json
import math
import time
from pathlib import Path
from typing import Any, Dict, List, Optional, Sequence, Tuple

from .utils import CANONICAL_NAMES, KD_ROOT, append_csv_row, ensure_dir, load_checkpoint, load_config

try:
    import torch
    import torch.nn as nn
    import torch.nn.functional as F

    _HAS_TORCH = True
except ImportError:  # pragma: no cover - local 2 GB RAM environment without PyTorch
    torch = None  # type: ignore[assignment]
    nn = None  # type: ignore[assignment]
    F = None  # type: ignore[assignment]
    _HAS_TORCH = False

_BaseModule = nn.Module if _HAS_TORCH else object


def l2_normalize(vec: Sequence[float], eps: float = 1e-12) -> List[float]:
    norm = math.sqrt(sum(float(x) * float(x) for x in vec))
    denom = max(norm, eps)
    return [float(x) / denom for x in vec]


def cosine_similarity(a: Sequence[float], b: Sequence[float], eps: float = 1e-12) -> float:
    if len(a) != len(b):
        raise ValueError(f"Vector dimension mismatch: {len(a)} vs {len(b)}")
    na = l2_normalize(a, eps=eps)
    nb = l2_normalize(b, eps=eps)
    return sum(x * y for x, y in zip(na, nb))


def mean_embedding(vectors: Sequence[Sequence[float]]) -> List[float]:
    if not vectors:
        raise ValueError("Cannot compute prototype from 0 embeddings")
    dim = len(vectors[0])
    acc = [0.0] * dim
    for v in vectors:
        if len(v) != dim:
            raise ValueError(f"Embedding dimension mismatch: expected {dim}, got {len(v)}")
        nv = l2_normalize(v)
        for i in range(dim):
            acc[i] += nv[i]
    n = float(len(vectors))
    return l2_normalize([x / n for x in acc])


def compute_auroc(scores: Sequence[float], labels: Sequence[int]) -> float:
    """Compute exact trapezoidal AUROC (`1` = known, `0` = novel/unknown)."""
    if len(scores) != len(labels) or not scores:
        return 0.0
    n_pos = sum(1 for y in labels if y == 1)
    n_neg = sum(1 for y in labels if y == 0)
    if n_pos == 0 or n_neg == 0:
        return 0.5
    paired = sorted(zip(scores, labels), key=lambda x: x[0], reverse=True)
    tp = 0
    fp = 0
    prev_tpr = 0.0
    prev_fpr = 0.0
    area = 0.0
    for _, y in paired:
        if y == 1:
            tp += 1
        else:
            fp += 1
        tpr = tp / float(n_pos)
        fpr = fp / float(n_neg)
        area += (fpr - prev_fpr) * (tpr + prev_tpr) * 0.5
        prev_tpr, prev_fpr = tpr, fpr
    return area


class PrototypeBank:
    """Versioned local prototype store supporting zero-backprop class addition."""

    def __init__(self, model_id: str, model_version: str) -> None:
        self.model_id = str(model_id)
        self.model_version = str(model_version)
        self.entries: Dict[str, Dict[str, Any]] = {}

    def add_class(
        self,
        class_name: str,
        embeddings: Sequence[Sequence[float]],
        crops: Optional[Sequence[Dict[str, Any]]] = None,
        created_at: Optional[str] = None,
    ) -> Dict[str, Any]:
        """Compute prototype mean without altering any other existing class prototype."""
        proto = mean_embedding(embeddings)
        entry = {
            "prototype": proto,
            "sample_count": len(embeddings),
            "model_id": self.model_id,
            "model_version": self.model_version,
            "created_at": created_at or "",
            "needs_recapture": False,
            "crops": list(crops or []),
        }
        self.entries[class_name] = entry
        return entry

    def rename_class(self, old_name: str, new_name: str) -> None:
        if old_name not in self.entries:
            raise KeyError(f"Unknown class '{old_name}'")
        if new_name in self.entries and new_name != old_name:
            raise ValueError(f"Target class '{new_name}' already exists")
        self.entries[new_name] = self.entries.pop(old_name)

    def remove_class(self, class_name: str) -> None:
        self.entries.pop(class_name, None)

    def classify(
        self, embedding: Sequence[float], unknown_thr: float = 0.5
    ) -> Tuple[str, float]:
        if not self.entries:
            return "unknown", 0.0
        best_cls = "unknown"
        best_sim = -1.0
        for name, entry in self.entries.items():
            sim = cosine_similarity(embedding, entry["prototype"])
            if sim > best_sim:
                best_sim = sim
                best_cls = name
        if best_sim < float(unknown_thr):
            return "unknown", best_sim
        return best_cls, best_sim

    def switch_model(self, new_model_id: str, new_model_version: str) -> List[str]:
        """Update bank version and flag classes lacking crops as `needs_recapture`."""
        self.model_id = str(new_model_id)
        self.model_version = str(new_model_version)
        recapture_needed: List[str] = []
        for name, entry in self.entries.items():
            if not entry.get("crops"):
                entry["needs_recapture"] = True
                recapture_needed.append(name)
            else:
                entry["needs_recapture"] = False
                entry["model_id"] = self.model_id
                entry["model_version"] = self.model_version
        return recapture_needed

    def to_dict(self) -> Dict[str, Any]:
        return {
            "model_id": self.model_id,
            "model_version": self.model_version,
            "entries": self.entries,
        }

    @classmethod
    def from_dict(cls, data: Dict[str, Any]) -> "PrototypeBank":
        bank = cls(model_id=data["model_id"], model_version=data["model_version"])
        bank.entries = dict(data.get("entries", {}))
        return bank

    def save_json(self, path: str | Path) -> Path:
        out = Path(path)
        ensure_dir(out.parent)
        out.write_text(json.dumps(self.to_dict(), indent=2) + "\n", encoding="utf-8")
        return out

    @classmethod
    def load_json(cls, path: str | Path) -> "PrototypeBank":
        return cls.from_dict(json.loads(Path(path).read_text(encoding="utf-8")))


class EmbeddingBranch(_BaseModule):
    """Per-location L2-normalized embedding tower producing `[B, E, H, W]` on P3..P5."""

    def __init__(self, in_channels: int = 256, embed_dim: int = 128) -> None:
        if not _HAS_TORCH:
            raise RuntimeError("PyTorch is required for EmbeddingBranch")
        super().__init__()
        self.tower = nn.Sequential(
            nn.Conv2d(in_channels, in_channels, kernel_size=3, padding=1),
            nn.GroupNorm(32, in_channels),
            nn.ReLU(inplace=True),
            nn.Conv2d(in_channels, embed_dim, kernel_size=3, padding=1),
        )

    def forward(self, fpn_feats: List[Any]) -> List[Any]:
        return [F.normalize(self.tower(feat), p=2, dim=1) for feat in fpn_feats]


class CosineClassifier(_BaseModule):
    """Normalized cosine similarity head `scale * cos(emb, W)` for base-class training."""

    def __init__(self, embed_dim: int = 128, num_classes: int = 7, scale: float = 16.0) -> None:
        if not _HAS_TORCH:
            raise RuntimeError("PyTorch is required for CosineClassifier")
        super().__init__()
        self.weight = nn.Parameter(torch.randn(num_classes, embed_dim) * 0.02)
        self.scale = float(scale)

    def forward(self, embeddings: Any) -> Any:
        e_norm = F.normalize(embeddings, p=2, dim=-1)
        w_norm = F.normalize(self.weight, p=2, dim=-1)
        return self.scale * F.linear(e_norm, w_norm)


def sample_box_embeddings(
    embed_maps: List[Any], boxes_xyxy: Sequence[Sequence[float]]
) -> List[List[float]]:
    """Sample L2-normalized embeddings at predicted box centers (no RoIAlign)."""
    strides = (8, 16, 32)
    out: List[List[float]] = []
    for box in boxes_xyxy:
        x1, y1, x2, y2 = box
        area = max(1.0, (x2 - x1) * (y2 - y1))
        lvl = 0 if area < (64.0 ** 2) else (1 if area < (128.0 ** 2) else 2)
        fmap = embed_maps[lvl]
        _, _, fh, fw = fmap.shape
        gx = max(0, min(fw - 1, int(round(((x1 + x2) * 0.5) / strides[lvl]))))
        gy = max(0, min(fh - 1, int(round(((y1 + y2) * 0.5) / strides[lvl]))))
        vec = fmap[0, :, gy, gx].detach().cpu().tolist()
        out.append(l2_normalize(vec))
    return out


def tune_unknown_threshold_on_val(
    known_sims: Sequence[float], novel_sims: Sequence[float]
) -> float:
    """Select unknown similarity threshold `tau` strictly on validation samples."""
    candidates = [round(0.2 + 0.05 * i, 2) for i in range(15)]
    best_tau = 0.5
    best_bal_acc = -1.0
    for tau in candidates:
        tpr = sum(1 for s in known_sims if s >= tau) / float(max(1, len(known_sims)))
        tnr = sum(1 for s in novel_sims if s < tau) / float(max(1, len(novel_sims)))
        bal = 0.5 * (tpr + tnr)
        if bal > best_bal_acc:
            best_bal_acc = bal
            best_tau = tau
    return best_tau


def evaluate_base_novel_protocol(
    cfg: Dict[str, Any],
    backbone: str,
    ckpt_path: str | Path,
    seed: int = 0,
    allow_test: bool = False,
) -> List[Dict[str, Any]]:
    """Run Phase 7.2 base vs novel k={1,5,10} zero-backprop prototype evaluation."""
    import torch
    from torch.utils.data import DataLoader

    from .data import YoloTorchvisionDataset, detection_collate_fn
    from .student import build_student
    from .utils import get_device

    if not allow_test:
        eval_split = "val"
    else:
        eval_split = "test"

    device = get_device()
    imgsz = int(cfg["imgsz"])
    base_names = list(cfg["phase7"]["base_classes"])
    novel_names = list(cfg["phase7"]["novel_classes"])
    base_ids = {CANONICAL_NAMES.index(n) for n in base_names}
    novel_ids = {CANONICAL_NAMES.index(n) for n in novel_names}

    student = build_student(
        backbone_name=backbone,
        num_classes=int(cfg["num_classes"]),
        pretrained=False,
        fpn_channels=int(cfg["student"]["fpn_channels"]),
        imgsz=imgsz,
        class_agnostic=True,
        embed_dim=int(cfg["phase7"]["embed_dim"]),
        cosine_scale=float(cfg["phase7"]["cosine_scale"]),
    ).to(device)
    student.load_state_dict(load_checkpoint(ckpt_path)["student"])
    student.eval()

    data_root = cfg["data"]["merged_root"]
    # Build base prototypes from train split
    base_ds = YoloTorchvisionDataset(
        data_root, split="train", imgsz=imgsz, is_train=False, allowed_classes=base_ids, max_samples=500
    )
    val_novel_ds = YoloTorchvisionDataset(
        data_root, split="val", imgsz=imgsz, is_train=False, allowed_classes=novel_ids, max_samples=200
    )
    eval_ds = YoloTorchvisionDataset(
        data_root, split=eval_split, imgsz=imgsz, is_train=False
    )

    bank = PrototypeBank(model_id=f"{backbone}_e6", model_version=f"seed{seed}")
    per_cls_embs: Dict[str, List[List[float]]] = {n: [] for n in CANONICAL_NAMES}
    with torch.no_grad():
        for i in range(len(base_ds)):
            im, tgt = base_ds[i]
            _, extras = student([im.to(device)], None)
            for box, lbl in zip(tgt["boxes"].tolist(), tgt["labels"].tolist()):
                cname = CANONICAL_NAMES[int(lbl) - 1]
                emb = sample_box_embeddings(extras["embed_maps"], [box])[0]
                per_cls_embs[cname].append(emb)
    for bname in base_names:
        if per_cls_embs[bname]:
            bank.add_class(bname, per_cls_embs[bname])

    # Calibrate tau on val before looking at test
    known_sims, novel_sims = [], []
    with torch.no_grad():
        for i in range(min(100, len(val_novel_ds))):
            im, _ = val_novel_ds[i]
            preds, extras = student([im.to(device)], None)
            if len(preds[0]["boxes"]) > 0:
                emb = sample_box_embeddings(extras["embed_maps"], [preds[0]["boxes"][0].tolist()])[0]
                _, sim = bank.classify(emb, unknown_thr=0.0)
                novel_sims.append(sim)
        for i in range(min(100, len(base_ds))):
            im, _ = base_ds[i]
            preds, extras = student([im.to(device)], None)
            if len(preds[0]["boxes"]) > 0:
                emb = sample_box_embeddings(extras["embed_maps"], [preds[0]["boxes"][0].tolist()])[0]
                _, sim = bank.classify(emb, unknown_thr=0.0)
                known_sims.append(sim)

    tau = tune_unknown_threshold_on_val(known_sims, novel_sims)
    auroc = compute_auroc(known_sims + novel_sims, [1] * len(known_sims) + [0] * len(novel_sims))

    out_csv = KD_ROOT / "results" / f"E6_{backbone}.csv"
    fields = ["backbone", "seed", "split", "shots", "tau", "unknown_auroc", "add_class_ms", "base_acc_before", "base_acc_after", "novel_acc"]
    rows: List[Dict[str, Any]] = []

    def _eval_acc(allowed: set) -> float:
        correct, total = 0, 0
        loader = DataLoader(eval_ds, batch_size=1, shuffle=False, collate_fn=detection_collate_fn)
        with torch.no_grad():
            for imgs, tgts in loader:
                tgt = tgts[0]
                if len(tgt["boxes"]) == 0:
                    continue
                _, extras = student([imgs[0].to(device)], None)
                for box, lbl in zip(tgt["boxes"].tolist(), tgt["labels"].tolist()):
                    cid = int(lbl) - 1
                    if cid not in allowed:
                        continue
                    emb = sample_box_embeddings(extras["embed_maps"], [box])[0]
                    pred_cls, _ = bank.classify(emb, unknown_thr=-1.0)
                    if pred_cls == CANONICAL_NAMES[cid]:
                        correct += 1
                    total += 1
        return correct / float(max(1, total))

    base_before = _eval_acc(base_ids)
    for k in cfg["phase7"]["shots"]:
        shot_bank = PrototypeBank.from_dict(bank.to_dict())
        t0 = time.perf_counter()
        novel_support: Dict[str, List[List[float]]] = {n: [] for n in novel_names}
        with torch.no_grad():
            for i in range(len(val_novel_ds)):
                im, tgt = val_novel_ds[i]
                _, extras = student([im.to(device)], None)
                for box, lbl in zip(tgt["boxes"].tolist(), tgt["labels"].tolist()):
                    cname = CANONICAL_NAMES[int(lbl) - 1]
                    if cname in novel_support and len(novel_support[cname]) < int(k):
                        novel_support[cname].append(sample_box_embeddings(extras["embed_maps"], [box])[0])
        for nname, embs in novel_support.items():
            if embs:
                shot_bank.add_class(nname, embs)
        add_ms = (time.perf_counter() - t0) * 1000.0

        # Swap active bank briefly to measure post-addition accuracy without forgetting
        orig_entries = bank.entries
        bank.entries = shot_bank.entries
        base_after = _eval_acc(base_ids)
        novel_acc = _eval_acc(novel_ids)
        bank.entries = orig_entries

        row = {
            "backbone": backbone,
            "seed": seed,
            "split": eval_split,
            "shots": int(k),
            "tau": tau,
            "unknown_auroc": round(auroc, 4),
            "add_class_ms": round(add_ms, 2),
            "base_acc_before": round(base_before, 4),
            "base_acc_after": round(base_after, 4),
            "novel_acc": round(novel_acc, 4),
        }
        append_csv_row(out_csv, fields, row)
        rows.append(row)

    bank.save_json(KD_ROOT / "mobile" / f"prototype_bank_{backbone}_seed{seed}.json")
    return rows


def main(argv: Optional[Sequence[str]] = None) -> None:
    parser = argparse.ArgumentParser(description="Phase 7 base/novel prototype evaluation.")
    parser.add_argument("--config", default=None)
    parser.add_argument("--backbone", default=None)
    parser.add_argument("--ckpt", required=True)
    parser.add_argument("--seed", type=int, default=0)
    parser.add_argument("--final", action="store_true")
    args = parser.parse_args(argv)

    cfg = load_config(args.config)
    backbone = args.backbone or cfg["student"]["main_backbone"]
    res = evaluate_base_novel_protocol(
        cfg, backbone=backbone, ckpt_path=args.ckpt, seed=args.seed, allow_test=args.final
    )
    print(json.dumps(res, indent=2))


if __name__ == "__main__":
    main()
