"""Freeze and verify the deterministic 4-source Kaggle merged dataset split.

Mirrors the MD5 deduplication and 3x field-photo upsampling logic from
`ml/kaggle/retrain_yolo26_merged.py`, while persisting exact split manifests under
`ml/kd/splits/{train,val,test,field_val,field_test}.txt` (Rule 5).
"""

from __future__ import annotations

import argparse
import collections
import glob
import hashlib
import json
import os
import random
import shutil
from pathlib import Path
from typing import Any, Dict, Iterable, List, Optional, Sequence, Tuple

import yaml
from PIL import Image

from .utils import CANONICAL_NAMES, KD_ROOT, ensure_dir, load_config

IMAGE_EXTS = {".jpg", ".jpeg", ".png", ".webp", ".bmp"}
FARUK_CLASS_MAP: Dict[int, int] = {0: 0, 1: 1, 2: 2, 3: 3, 4: 4, 5: 8}


def parse_names(raw_names: Any) -> List[str]:
    if isinstance(raw_names, list):
        return [str(x) for x in raw_names]
    if isinstance(raw_names, dict):
        return [str(raw_names[k]) for k in sorted(raw_names.keys(), key=lambda x: int(x))]
    return []


def md5_file(path: str | Path) -> str:
    h = hashlib.md5()
    with open(path, "rb") as fh:
        for chunk in iter(lambda: fh.read(65536), b""):
            h.update(chunk)
    return h.hexdigest()


def is_valid_image(path: str | Path) -> bool:
    try:
        with Image.open(path) as im:
            w, h = im.size
            return w >= 16 and h >= 16
    except Exception:
        return False


def parse_and_sanitize_labels(
    lbl_path: Optional[str | Path],
    class_map: Optional[Dict[int, int]] = None,
    allowed_range: int = 10,
) -> List[Tuple[int, float, float, float, float]]:
    if not lbl_path or not os.path.isfile(lbl_path):
        return []
    boxes: List[Tuple[int, float, float, float, float]] = []
    with open(lbl_path, "r", encoding="utf-8", errors="replace") as fh:
        for raw in fh:
            parts = raw.strip().split()
            if len(parts) < 5:
                continue
            try:
                cid = int(float(parts[0]))
                xc, yc, bw, bh = [float(x) for x in parts[1:5]]
            except ValueError:
                continue
            if class_map is not None:
                if cid not in class_map:
                    continue
                cid = class_map[cid]
            if cid < 0 or cid >= allowed_range:
                continue

            x1 = max(0.0, min(1.0, xc - bw / 2.0))
            y1 = max(0.0, min(1.0, yc - bh / 2.0))
            x2 = max(0.0, min(1.0, xc + bw / 2.0))
            y2 = max(0.0, min(1.0, yc + bh / 2.0))
            nw = x2 - x1
            nh = y2 - y1
            if nw <= 0.002 or nh <= 0.002:
                continue
            boxes.append((cid, (x1 + x2) / 2.0, (y1 + y2) / 2.0, nw, nh))
    return boxes


def write_manifest(path: str | Path, records: Sequence[Dict[str, Any]]) -> Path:
    manifest_path = Path(path)
    ensure_dir(manifest_path.parent)
    with open(manifest_path, "w", encoding="utf-8") as fh:
        for rec in records:
            fh.write(json.dumps(rec, separators=(",", ":")) + "\n")
    return manifest_path


def read_manifest(path: str | Path) -> List[Dict[str, Any]]:
    manifest_path = Path(path)
    if not manifest_path.exists():
        raise FileNotFoundError(f"Split manifest not found: {manifest_path}")
    records: List[Dict[str, Any]] = []
    with open(manifest_path, "r", encoding="utf-8") as fh:
        for line in fh:
            stripped = line.strip()
            if stripped:
                records.append(json.loads(stripped))
    return records


def summarize_manifest_records(
    split_records: Dict[str, List[Dict[str, Any]]]
) -> Dict[str, int]:
    train = split_records.get("train", [])
    val = split_records.get("val", [])
    test = split_records.get("test", [])
    return {
        "train_unique": len({r["md5"] for r in train}),
        "train_effective": len(train),
        "val": len(val),
        "test": len(test),
        "field_val": sum(1 for r in val if r.get("is_field")),
        "field_test": sum(1 for r in test if r.get("is_field")),
        "neg_train": sum(1 for r in train if r.get("is_neg")),
        "neg_val": sum(1 for r in val if r.get("is_neg")),
        "neg_test": sum(1 for r in test if r.get("is_neg")),
    }


def verify_manifest_counts(
    actual_counts: Dict[str, int], expected_counts: Dict[str, int]
) -> List[str]:
    mismatches: List[str] = []
    for key, expected in expected_counts.items():
        actual = actual_counts.get(key)
        if actual != expected:
            mismatches.append(f"{key}: expected {expected}, got {actual}")
    return mismatches


def discover_datasets(input_root: str = "/kaggle/input") -> Dict[str, Tuple[str, dict]]:
    yaml_files = sorted(
        set(
            glob.glob(os.path.join(input_root, "**", "data.yaml"), recursive=True)
            + glob.glob(os.path.join(input_root, "**", "dataset.yaml"), recursive=True)
        )
    )
    found: Dict[str, Tuple[str, dict]] = {}
    for yf in yaml_files:
        with open(yf, "r", encoding="utf-8") as fh:
            cfg = yaml.safe_load(fh) or {}
        names = parse_names(cfg.get("names"))
        lower_path = yf.lower()
        root_dir = os.path.dirname(yf)
        if "plantdoc" in lower_path or len(names) == 29:
            found["plantdoc"] = (root_dir, cfg)
        elif names and names[0] == "Tomato__BacterialSpot":
            found["yusuf_tomato"] = (root_dir, cfg)
        elif any("black spot" in n.lower() for n in names) or len(names) == 7:
            found["farukalam"] = (root_dir, cfg)
        elif names == CANONICAL_NAMES:
            found["v4"] = (root_dir, cfg)
    missing = {"yusuf_tomato", "farukalam", "v4", "plantdoc"} - set(found.keys())
    if missing:
        raise RuntimeError(
            f"Missing expected Kaggle datasets under {input_root}: {sorted(missing)}"
        )
    return found


def find_split_pairs(
    root_dir: str, split_names: Tuple[str, ...]
) -> List[Tuple[str, Optional[str]]]:
    pairs: List[Tuple[str, Optional[str]]] = []
    seen_imgs = set()
    for sp in split_names:
        candidates = [
            (os.path.join(root_dir, sp, "images"), os.path.join(root_dir, sp, "labels")),
            (os.path.join(root_dir, "images", sp), os.path.join(root_dir, "labels", sp)),
        ]
        for img_dir, lbl_dir in candidates:
            if not os.path.isdir(img_dir):
                continue
            for fn in sorted(os.listdir(img_dir)):
                if os.path.splitext(fn)[1].lower() not in IMAGE_EXTS:
                    continue
                img_p = os.path.join(img_dir, fn)
                if img_p in seen_imgs:
                    continue
                seen_imgs.add(img_p)
                stem = os.path.splitext(fn)[0]
                lbl_p = os.path.join(lbl_dir, f"{stem}.txt")
                pairs.append((img_p, lbl_p if os.path.isfile(lbl_p) else None))
    return pairs


def _link_sample(
    dst_root: str,
    split: str,
    sample_id: str,
    src_img: str,
    boxes: Sequence[Sequence[float]],
) -> None:
    ext = os.path.splitext(src_img)[1].lower()
    img_dir = os.path.join(dst_root, "images", split)
    lbl_dir = os.path.join(dst_root, "labels", split)
    os.makedirs(img_dir, exist_ok=True)
    os.makedirs(lbl_dir, exist_ok=True)
    dst_img = os.path.join(img_dir, f"{sample_id}{ext}")
    dst_lbl = os.path.join(lbl_dir, f"{sample_id}.txt")
    if not os.path.exists(dst_img):
        try:
            os.symlink(src_img, dst_img)
        except OSError:
            shutil.copy2(src_img, dst_img)
    with open(dst_lbl, "w", encoding="utf-8") as fh:
        for cid, xc, yc, bw, bh in boxes:
            fh.write(f"{int(cid)} {xc:.6f} {yc:.6f} {bw:.6f} {bh:.6f}\n")


def write_data_yaml(root_dir: str, test_subdir: str = "images/test") -> str:
    cfg = {
        "path": root_dir,
        "nc": len(CANONICAL_NAMES),
        "names": {i: n for i, n in enumerate(CANONICAL_NAMES)},
        "train": "images/train",
        "val": "images/val",
        "test": test_subdir,
    }
    yp = os.path.join(root_dir, "data.yaml")
    with open(yp, "w", encoding="utf-8") as fh:
        yaml.safe_dump(cfg, fh, sort_keys=False)
    return yp


def build_and_freeze_splits(
    input_root: str = "/kaggle/input",
    splits_dir: str | Path | None = None,
    out_root: str = "/tmp/kd_dataset",
    expected_counts: Optional[Dict[str, int]] = None,
    allow_count_mismatch: bool = False,
) -> Dict[str, Any]:
    """Build deterministic E4 merged dataset, freeze MD5 manifests, and verify counts."""
    splits_path = Path(splits_dir) if splits_dir else (KD_ROOT / "splits")
    ensure_dir(splits_path)

    datasets = discover_datasets(input_root)
    rng = random.Random(0)
    plantdoc_root, plantdoc_cfg = datasets["plantdoc"]
    pd_names = parse_names(plantdoc_cfg.get("names"))
    tomato_cls_ids = {i for i, n in enumerate(pd_names) if "tomato" in n.lower()}

    pd_neg_candidates: List[Tuple[str, str]] = []
    for img_p, lbl_p in find_split_pairs(plantdoc_root, ("val", "valid", "test", "train")):
        if not lbl_p or not is_valid_image(img_p):
            continue
        has_tomato, has_any_box = False, False
        with open(lbl_p, "r", encoding="utf-8", errors="replace") as fh:
            for ln in fh:
                parts = ln.strip().split()
                if len(parts) < 5:
                    continue
                has_any_box = True
                if int(float(parts[0])) in tomato_cls_ids:
                    has_tomato = True
                    break
        if has_any_box and not has_tomato:
            pd_neg_candidates.append((img_p, md5_file(img_p)))
    rng.shuffle(pd_neg_candidates)

    yusuf_root, _ = datasets["yusuf_tomato"]
    faruk_root, _ = datasets["farukalam"]
    v4_root, _ = datasets["v4"]

    seen_md5 = set()
    idx_counter = 0

    def next_id(prefix: str) -> str:
        nonlocal idx_counter
        idx_counter += 1
        return f"{prefix}_{idx_counter:06d}"

    def make_rec(
        sid: str,
        md5: str,
        source: str,
        src_root: str,
        img_p: str,
        boxes: List[Tuple[int, float, float, float, float]],
        is_field: bool,
        is_neg: bool,
    ) -> Dict[str, Any]:
        return {
            "sample_id": sid,
            "md5": md5,
            "source": source,
            "rel_path": os.path.relpath(img_p, src_root),
            "is_field": is_field,
            "is_neg": is_neg,
            "boxes": [list(b) for b in boxes],
        }

    records: Dict[str, List[Dict[str, Any]]] = {
        "train": [],
        "val": [],
        "test": [],
        "field_val": [],
        "field_test": [],
    }

    # 1. TEST split first (strictly held out)
    for img_p, lbl_p in find_split_pairs(v4_root, ("test",)):
        if not is_valid_image(img_p):
            continue
        boxes = parse_and_sanitize_labels(lbl_p)
        if not boxes:
            continue
        h = md5_file(img_p)
        if h in seen_md5:
            continue
        seen_md5.add(h)
        rec = make_rec(next_id("v4test"), h, "v4", v4_root, img_p, boxes, False, False)
        records["test"].append(rec)

    for img_p, lbl_p in find_split_pairs(faruk_root, ("test",)):
        if not is_valid_image(img_p):
            continue
        boxes = parse_and_sanitize_labels(lbl_p, class_map=FARUK_CLASS_MAP)
        if not boxes:
            continue
        h = md5_file(img_p)
        if h in seen_md5:
            continue
        seen_md5.add(h)
        rec = make_rec(
            next_id("faruktest"), h, "farukalam", faruk_root, img_p, boxes, True, False
        )
        records["test"].append(rec)
        records["field_test"].append(rec)

    yusuf_val_all = []
    for img_p, lbl_p in find_split_pairs(yusuf_root, ("val", "valid")):
        if not is_valid_image(img_p):
            continue
        boxes = parse_and_sanitize_labels(lbl_p)
        if not boxes:
            continue
        h = md5_file(img_p)
        if h not in seen_md5:
            yusuf_val_all.append((img_p, boxes, h))

    by_cls = collections.defaultdict(list)
    for item in yusuf_val_all:
        by_cls[item[1][0][0]].append(item)
    yusuf_test_items, yusuf_val_items = [], []
    for cid in sorted(by_cls.keys()):
        bucket = by_cls[cid]
        rng.shuffle(bucket)
        n_test = max(1, int(round(len(bucket) * 0.10)))
        yusuf_test_items.extend(bucket[:n_test])
        yusuf_val_items.extend(bucket[n_test:])

    for img_p, boxes, h in yusuf_test_items:
        if h in seen_md5:
            continue
        seen_md5.add(h)
        bn = os.path.basename(img_p).lower()
        is_field = bn.startswith("pd_") or len(boxes) >= 2
        rec = make_rec(
            next_id("yusuftest"), h, "yusuf_tomato", yusuf_root, img_p, boxes, is_field, False
        )
        records["test"].append(rec)
        if is_field:
            records["field_test"].append(rec)

    neg_val_pool, neg_train_pool = [], []
    neg_test_count = 0
    for img_p, h in pd_neg_candidates:
        if h in seen_md5:
            continue
        seen_md5.add(h)
        if neg_test_count < 120:
            neg_test_count += 1
            rec = make_rec(
                next_id("negtest"), h, "plantdoc", plantdoc_root, img_p, [], False, True
            )
            records["test"].append(rec)
        elif len(neg_val_pool) < 150:
            neg_val_pool.append((img_p, h))
        elif len(neg_train_pool) < 800:
            neg_train_pool.append((img_p, h))

    # 2. VAL split
    for img_p, boxes, h in yusuf_val_items:
        if h in seen_md5:
            continue
        seen_md5.add(h)
        bn = os.path.basename(img_p).lower()
        is_field = bn.startswith("pd_") or len(boxes) >= 2
        rec = make_rec(
            next_id("yusufval"), h, "yusuf_tomato", yusuf_root, img_p, boxes, is_field, False
        )
        records["val"].append(rec)
        if is_field:
            records["field_val"].append(rec)

    for src_name, src_root, pairs, cmap in [
        ("farukalam", faruk_root, find_split_pairs(faruk_root, ("valid", "val")), FARUK_CLASS_MAP),
        ("v4", v4_root, find_split_pairs(v4_root, ("valid", "val")), None),
    ]:
        for img_p, lbl_p in pairs:
            if not is_valid_image(img_p):
                continue
            boxes = parse_and_sanitize_labels(lbl_p, class_map=cmap)
            if not boxes:
                continue
            h = md5_file(img_p)
            if h in seen_md5:
                continue
            seen_md5.add(h)
            is_field = src_name == "farukalam" or len(boxes) >= 2
            rec = make_rec(
                next_id(f"{src_name}val"), h, src_name, src_root, img_p, boxes, is_field, False
            )
            records["val"].append(rec)
            if is_field:
                records["field_val"].append(rec)

    for img_p, h in neg_val_pool:
        rec = make_rec(next_id("negval"), h, "plantdoc", plantdoc_root, img_p, [], False, True)
        records["val"].append(rec)

    # 3. TRAIN split (3x upsampling on real field photos)
    for src_name, src_root, pairs, cmap in [
        ("yusuf_tomato", yusuf_root, find_split_pairs(yusuf_root, ("train",)), None),
        ("farukalam", faruk_root, find_split_pairs(faruk_root, ("train",)), FARUK_CLASS_MAP),
        ("v4", v4_root, find_split_pairs(v4_root, ("train",)), None),
    ]:
        for img_p, lbl_p in pairs:
            if not is_valid_image(img_p):
                continue
            boxes = parse_and_sanitize_labels(lbl_p, class_map=cmap)
            if not boxes:
                continue
            h = md5_file(img_p)
            if h in seen_md5:
                continue
            seen_md5.add(h)
            bn = os.path.basename(img_p).lower()
            is_field = src_name == "farukalam" or bn.startswith("pd_") or len(boxes) >= 2
            repeats = 3 if is_field else 1
            for rep in range(repeats):
                suffix = f"_up{rep}" if rep > 0 else ""
                rec = make_rec(
                    next_id(f"{src_name}tr{suffix}"),
                    h,
                    src_name,
                    src_root,
                    img_p,
                    boxes,
                    is_field,
                    False,
                )
                records["train"].append(rec)

    for img_p, h in neg_train_pool:
        rec = make_rec(next_id("negtr"), h, "plantdoc", plantdoc_root, img_p, [], False, True)
        records["train"].append(rec)

    summary = summarize_manifest_records(records)
    if expected_counts:
        mismatches = verify_manifest_counts(summary, expected_counts)
        if mismatches and not allow_count_mismatch:
            raise RuntimeError(
                "Frozen split count verification failed: " + "; ".join(mismatches)
            )

    for name, recs in records.items():
        write_manifest(splits_path / f"{name}.txt", recs)
    (splits_path / "summary.json").write_text(
        json.dumps(summary, indent=2) + "\n", encoding="utf-8"
    )

    data_yaml = materialize_from_manifests(splits_path, out_root, input_root=input_root)
    return {"summary": summary, "splits_dir": str(splits_path), "data_yaml": data_yaml}


def materialize_from_manifests(
    splits_dir: str | Path,
    out_root: str = "/tmp/kd_dataset",
    input_root: str = "/kaggle/input",
    verify_md5: bool = False,
) -> str:
    """Materialize YOLO directory layout from frozen split manifests."""
    splits_path = Path(splits_dir)
    datasets = discover_datasets(input_root)
    source_roots = {k: v[0] for k, v in datasets.items()}

    shutil.rmtree(out_root, ignore_errors=True)
    os.makedirs(out_root, exist_ok=True)

    for split in ("train", "val", "test", "field_val", "field_test"):
        mpath = splits_path / f"{split}.txt"
        if not mpath.exists():
            continue
        for rec in read_manifest(mpath):
            src_img = os.path.join(source_roots[rec["source"]], rec["rel_path"])
            if not os.path.isfile(src_img):
                raise FileNotFoundError(f"Manifest source image missing: {src_img}")
            if verify_md5 and md5_file(src_img) != rec["md5"]:
                raise RuntimeError(f"MD5 mismatch for {src_img}")
            _link_sample(out_root, split, rec["sample_id"], src_img, rec["boxes"])

    return write_data_yaml(out_root)


def main(argv: Optional[Sequence[str]] = None) -> None:
    parser = argparse.ArgumentParser(description="Freeze and verify E4 KD dataset split.")
    parser.add_argument("--config", default=None)
    parser.add_argument("--kaggle-input", default="/kaggle/input")
    parser.add_argument("--out-root", default=None)
    parser.add_argument("--splits-dir", default=None)
    parser.add_argument("--verify-only", action="store_true")
    parser.add_argument("--allow-count-mismatch", action="store_true")
    args = parser.parse_args(argv)

    cfg = load_config(args.config)
    splits_dir = Path(args.splits_dir) if args.splits_dir else (KD_ROOT / cfg["data"]["splits_dir"])
    out_root = args.out_root or cfg["data"]["merged_root"]
    expected = cfg["data"]["expected_counts"]

    if args.verify_only:
        recs = {sp: read_manifest(splits_dir / f"{sp}.txt") for sp in ("train", "val", "test")}
        actual = summarize_manifest_records(recs)
        mismatches = verify_manifest_counts(actual, expected)
        if mismatches and not args.allow_count_mismatch:
            raise RuntimeError("Manifest verification failed: " + "; ".join(mismatches))
        data_yaml = materialize_from_manifests(
            splits_dir, out_root, input_root=args.kaggle_input, verify_md5=True
        )
        print(json.dumps({"verified": actual, "data_yaml": data_yaml}, indent=2))
        return

    res = build_and_freeze_splits(
        input_root=args.kaggle_input,
        splits_dir=splits_dir,
        out_root=out_root,
        expected_counts=expected,
        allow_count_mismatch=args.allow_count_mismatch,
    )
    print(json.dumps(res, indent=2))


if __name__ == "__main__":
    main()
