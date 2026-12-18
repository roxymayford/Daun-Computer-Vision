#!/usr/bin/env python3
"""Self-contained Kaggle GPU script to merge 4 datasets, retrain YOLO26n, evaluate, and export LiteRT."""

import collections
import glob
import hashlib
import json
import os
import random
import shutil
import subprocess
import sys
import zipfile
from typing import Dict, List, Optional, Tuple


def pip_install(*pkgs: str) -> None:
    subprocess.check_call([sys.executable, "-m", "pip", "install", "-q", *pkgs])


pip_install("-U", "ultralytics[export-litert]>=8.4.227", "ai-edge-litert", "onnx", "onnxslim", "onnxruntime")

os.environ["WANDB_DISABLED"] = "true"
os.environ["WANDB_MODE"] = "disabled"

import torch
import ultralytics
import yaml
from PIL import Image
from ultralytics import YOLO

try:
    if "wandb" in ultralytics.settings:
        ultralytics.settings.update({"wandb": False})
except Exception:
    pass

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

IMAGE_EXTS = {".jpg", ".jpeg", ".png", ".webp", ".bmp"}
WORKING_FINAL = "/kaggle/working/final"
MERGED_ROOT = "/tmp/merged_dataset"
FIELD_TEST_ROOT = "/tmp/field_test"
V4_TEST_ROOT = "/tmp/v4_test"
RUNS_PROJECT = "/tmp/runs"
RUN_NAME = "E4_merged_n_640"

os.makedirs(WORKING_FINAL, exist_ok=True)


def parse_names(raw_names) -> List[str]:
    if isinstance(raw_names, list):
        return [str(x) for x in raw_names]
    if isinstance(raw_names, dict):
        return [
            str(raw_names[k])
            for k in sorted(raw_names.keys(), key=lambda x: int(x))
        ]
    return []


def discover_datasets() -> Dict[str, Tuple[str, dict]]:
    yaml_files = sorted(
        set(
            glob.glob("/kaggle/input/**/data.yaml", recursive=True)
            + glob.glob("/kaggle/input/**/dataset.yaml", recursive=True)
        )
    )
    print(f"Discovered YAML manifests: {yaml_files}")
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

    print("Resolved datasets:", {k: v[0] for k, v in found.items()})
    missing = {"yusuf_tomato", "farukalam", "v4", "plantdoc"} - set(found.keys())
    if missing:
        raise RuntimeError(f"Missing expected Kaggle datasets: {missing}")
    return found


def find_split_pairs(
    root_dir: str, split_names: Tuple[str, ...]
) -> List[Tuple[str, Optional[str]]]:
    """Locate (image_path, label_path) pairs under Roboflow or Ultralytics folder layouts."""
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
                ext = os.path.splitext(fn)[1].lower()
                if ext not in IMAGE_EXTS:
                    continue
                img_p = os.path.join(img_dir, fn)
                if img_p in seen_imgs:
                    continue
                seen_imgs.add(img_p)
                stem = os.path.splitext(fn)[0]
                lbl_p = os.path.join(lbl_dir, f"{stem}.txt")
                pairs.append((img_p, lbl_p if os.path.isfile(lbl_p) else None))
    return pairs


def md5_file(path: str) -> str:
    h = hashlib.md5()
    with open(path, "rb") as fh:
        for chunk in iter(lambda: fh.read(65536), b""):
            h.update(chunk)
    return h.hexdigest()


def is_valid_image(path: str) -> bool:
    try:
        with Image.open(path) as im:
            w, h = im.size
            return w >= 16 and h >= 16
    except Exception:
        return False


def parse_and_sanitize_labels(
    lbl_path: Optional[str],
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

            # Clamp box edges safely into [0, 1].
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


def link_sample(
    dst_root: str,
    split: str,
    sample_id: str,
    src_img: str,
    boxes: List[Tuple[int, float, float, float, float]],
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
            fh.write(f"{cid} {xc:.6f} {yc:.6f} {bw:.6f} {bh:.6f}\n")


def write_yaml(root_dir: str, include_train_val: bool = True) -> str:
    cfg = {
        "path": root_dir,
        "nc": len(CANONICAL_NAMES),
        "names": {i: n for i, n in enumerate(CANONICAL_NAMES)},
        "test": "images/test",
    }
    if include_train_val:
        cfg["train"] = "images/train"
        cfg["val"] = "images/val"
    else:
        cfg["train"] = "images/test"
        cfg["val"] = "images/test"

    yp = os.path.join(root_dir, "data.yaml")
    with open(yp, "w", encoding="utf-8") as fh:
        yaml.safe_dump(cfg, fh, sort_keys=False)
    return yp


def build_datasets(datasets: Dict[str, Tuple[str, dict]]) -> Dict[str, object]:
    for d in (MERGED_ROOT, FIELD_TEST_ROOT, V4_TEST_ROOT):
        shutil.rmtree(d, ignore_errors=True)
        os.makedirs(d, exist_ok=True)

    rng = random.Random(0)
    faruk_map = {0: 0, 1: 1, 2: 2, 3: 3, 4: 4, 5: 8}

    plantdoc_root, plantdoc_cfg = datasets["plantdoc"]
    pd_names = parse_names(plantdoc_cfg.get("names"))
    tomato_cls_ids = {
        i for i, n in enumerate(pd_names) if "tomato" in n.lower()
    }
    print(f"PlantDoc non-tomato negative filter excludes tomato class IDs: {sorted(tomato_cls_ids)}")

    # Gather non-tomato negative images from PlantDoc.
    pd_neg_candidates: List[Tuple[str, str]] = []
    for img_p, lbl_p in find_split_pairs(plantdoc_root, ("val", "valid", "test", "train")):
        if not lbl_p or not is_valid_image(img_p):
            continue
        has_tomato = False
        has_any_box = False
        with open(lbl_p, "r", encoding="utf-8", errors="replace") as fh:
            for ln in fh:
                parts = ln.strip().split()
                if len(parts) < 5:
                    continue
                has_any_box = True
                cid = int(float(parts[0]))
                if cid in tomato_cls_ids:
                    has_tomato = True
                    break
        if has_any_box and not has_tomato:
            pd_neg_candidates.append((img_p, md5_file(img_p)))

    rng.shuffle(pd_neg_candidates)
    seen_md5 = set()

    yusuf_root, _ = datasets["yusuf_tomato"]
    faruk_root, _ = datasets["farukalam"]
    v4_root, _ = datasets["v4"]

    stats = collections.defaultdict(lambda: collections.Counter())
    cls_counts = {sp: collections.Counter() for sp in ("train", "val", "test")}
    field_counts = collections.Counter()
    neg_test_images: List[str] = []
    idx_counter = 0

    def next_id(prefix: str) -> str:
        nonlocal idx_counter
        idx_counter += 1
        return f"{prefix}_{idx_counter:06d}"

    # ---- 1. TEST SPLIT (strictly held out first to avoid any MD5 leakage) ----
    # 1a. v4 test (for apple-to-apple comparison with E3)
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
        sid = next_id("v4test")
        link_sample(MERGED_ROOT, "test", sid, img_p, boxes)
        link_sample(V4_TEST_ROOT, "test", sid, img_p, boxes)
        stats["test"]["v4"] += 1
        for b in boxes:
            cls_counts["test"][b[0]] += 1

    # 1b. farukalam test (real field camera)
    for img_p, lbl_p in find_split_pairs(faruk_root, ("test",)):
        if not is_valid_image(img_p):
            continue
        boxes = parse_and_sanitize_labels(lbl_p, class_map=faruk_map)
        if not boxes:
            continue
        h = md5_file(img_p)
        if h in seen_md5:
            continue
        seen_md5.add(h)
        sid = next_id("faruktest")
        link_sample(MERGED_ROOT, "test", sid, img_p, boxes)
        link_sample(FIELD_TEST_ROOT, "test", sid, img_p, boxes)
        stats["test"]["farukalam"] += 1
        field_counts["test"] += 1
        for b in boxes:
            cls_counts["test"][b[0]] += 1

    # 1c. Stratified ~10% slice from yusuf_tomato/val into test (and remaining 90% to val)
    yusuf_val_all = []
    for img_p, lbl_p in find_split_pairs(yusuf_root, ("val", "valid")):
        if not is_valid_image(img_p):
            continue
        boxes = parse_and_sanitize_labels(lbl_p)
        if not boxes:
            continue
        h = md5_file(img_p)
        if h in seen_md5:
            continue
        yusuf_val_all.append((img_p, boxes, h))

    # Deterministic stratify by primary class so every class appears in test & val.
    by_cls = collections.defaultdict(list)
    for item in yusuf_val_all:
        by_cls[item[1][0][0]].append(item)

    yusuf_test_items = []
    yusuf_val_items = []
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
        sid = next_id("yusuftest")
        link_sample(MERGED_ROOT, "test", sid, img_p, boxes)
        if is_field:
            link_sample(FIELD_TEST_ROOT, "test", sid, img_p, boxes)
            field_counts["test"] += 1
        stats["test"]["yusuf_tomato"] += 1
        for b in boxes:
            cls_counts["test"][b[0]] += 1

    # Reserve up to 120 held-out negative PlantDoc images for negative FPR check.
    neg_val_pool = []
    neg_train_pool = []
    for img_p, h in pd_neg_candidates:
        if h in seen_md5:
            continue
        seen_md5.add(h)
        if len(neg_test_images) < 120:
            neg_test_images.append(img_p)
            sid = next_id("negtest")
            link_sample(MERGED_ROOT, "test", sid, img_p, [])
            link_sample(FIELD_TEST_ROOT, "test", sid, img_p, [])
            stats["test"]["neg_plantdoc"] += 1
        elif len(neg_val_pool) < 150:
            neg_val_pool.append(img_p)
        elif len(neg_train_pool) < 800:
            neg_train_pool.append(img_p)

    # ---- 2. VAL SPLIT ----
    for img_p, boxes, h in yusuf_val_items:
        if h in seen_md5:
            continue
        seen_md5.add(h)
        sid = next_id("yusufval")
        link_sample(MERGED_ROOT, "val", sid, img_p, boxes)
        stats["val"]["yusuf_tomato"] += 1
        bn = os.path.basename(img_p).lower()
        if bn.startswith("pd_") or len(boxes) >= 2:
            field_counts["val"] += 1
        for b in boxes:
            cls_counts["val"][b[0]] += 1

    for src_name, pairs, cmap in [
        ("farukalam", find_split_pairs(faruk_root, ("valid", "val")), faruk_map),
        ("v4", find_split_pairs(v4_root, ("valid", "val")), None),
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
            sid = next_id(f"{src_name}val")
            link_sample(MERGED_ROOT, "val", sid, img_p, boxes)
            stats["val"][src_name] += 1
            if src_name == "farukalam" or len(boxes) >= 2:
                field_counts["val"] += 1
            for b in boxes:
                cls_counts["val"][b[0]] += 1

    for img_p in neg_val_pool:
        sid = next_id("negval")
        link_sample(MERGED_ROOT, "val", sid, img_p, [])
        stats["val"]["neg_plantdoc"] += 1

    # ---- 3. TRAIN SPLIT (with 3x upsampling for real field photos) ----
    for src_name, pairs, cmap in [
        ("yusuf_tomato", find_split_pairs(yusuf_root, ("train",)), None),
        ("farukalam", find_split_pairs(faruk_root, ("train",)), faruk_map),
        ("v4", find_split_pairs(v4_root, ("train",)), None),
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
            is_field = (
                src_name == "farukalam"
                or bn.startswith("pd_")
                or len(boxes) >= 2
            )
            repeats = 3 if is_field else 1
            stats["train"][f"{src_name}_unique"] += 1
            for rep in range(repeats):
                suffix = f"_up{rep}" if rep > 0 else ""
                sid = next_id(f"{src_name}tr{suffix}")
                link_sample(MERGED_ROOT, "train", sid, img_p, boxes)
                stats["train"][f"{src_name}_effective"] += 1
                if is_field:
                    field_counts["train_effective"] += 1
                for b in boxes:
                    cls_counts["train"][b[0]] += 1

    for img_p in neg_train_pool:
        sid = next_id("negtr")
        link_sample(MERGED_ROOT, "train", sid, img_p, [])
        stats["train"]["neg_plantdoc"] += 1

    merged_yaml = write_yaml(MERGED_ROOT, include_train_val=True)
    field_yaml = write_yaml(FIELD_TEST_ROOT, include_train_val=False)
    v4_yaml = write_yaml(V4_TEST_ROOT, include_train_val=False)

    print("\n=== MERGED DATASET AUDIT ===")
    for sp in ("train", "val", "test"):
        print(f"Split {sp}:", dict(stats[sp]))
        print(
            f"  Class instances {sp}:",
            {CANONICAL_NAMES[k]: cls_counts[sp][k] for k in range(len(CANONICAL_NAMES))},
        )
    print("Field counts:", dict(field_counts))

    return {
        "merged_yaml": merged_yaml,
        "field_yaml": field_yaml,
        "v4_yaml": v4_yaml,
        "neg_test_images": neg_test_images,
        "stats": {k: dict(v) for k, v in stats.items()},
        "class_instances": {
            sp: {CANONICAL_NAMES[k]: int(cls_counts[sp][k]) for k in range(len(CANONICAL_NAMES))}
            for sp in ("train", "val", "test")
        },
        "field_counts": dict(field_counts),
    }


def extract_metrics(val_res) -> Dict[str, object]:
    per_cls_map50 = {}
    per_cls_map50_95 = {}
    if hasattr(val_res.box, "ap50"):
        for idx, v in enumerate(val_res.box.ap50):
            if idx < len(CANONICAL_NAMES):
                per_cls_map50[CANONICAL_NAMES[idx]] = round(float(v), 4)
    if hasattr(val_res.box, "maps"):
        for idx, v in enumerate(val_res.box.maps):
            if idx < len(CANONICAL_NAMES):
                per_cls_map50_95[CANONICAL_NAMES[idx]] = round(float(v), 4)

    return {
        "map50": round(float(val_res.box.map50), 4),
        "map50_95": round(float(val_res.box.map), 4),
        "precision": round(float(val_res.box.mp), 4),
        "recall": round(float(val_res.box.mr), 4),
        "per_class_map50": per_cls_map50,
        "per_class_map50_95": per_cls_map50_95,
    }


def eval_negative_fpr(model: YOLO, neg_paths: List[str], imgsz: int = 640) -> Dict[str, object]:
    if not neg_paths:
        return {"count": 0}
    results = model.predict(
        source=neg_paths,
        imgsz=imgsz,
        conf=0.35,
        verbose=False,
        stream=True,
    )
    fp_035 = 0
    fp_065 = 0
    cls_035 = collections.Counter()
    cls_065 = collections.Counter()
    for r in results:
        boxes = r.boxes
        if boxes is None or len(boxes) == 0:
            continue
        confs = boxes.conf.cpu().tolist()
        clss = [int(c) for c in boxes.cls.cpu().tolist()]
        if any(c >= 0.35 for c in confs):
            fp_035 += 1
            for c, k in zip(confs, clss):
                if c >= 0.35:
                    name = CANONICAL_NAMES[k] if k < len(CANONICAL_NAMES) else str(k)
                    cls_035[name] += 1
        if any(c >= 0.65 for c in confs):
            fp_065 += 1
            for c, k in zip(confs, clss):
                if c >= 0.65:
                    name = CANONICAL_NAMES[k] if k < len(CANONICAL_NAMES) else str(k)
                    cls_065[name] += 1

    total = len(neg_paths)
    return {
        "count": total,
        "fp_images_conf_035": fp_035,
        "fpr_conf_035": round(fp_035 / total, 4),
        "fp_images_conf_065": fp_065,
        "fpr_conf_065": round(fp_065 / total, 4),
        "top_hallucinated_035": dict(cls_035.most_common(5)),
        "top_hallucinated_065": dict(cls_065.most_common(5)),
    }


def copy_eval_file(run_dir: str, candidates: Tuple[str, ...], dst_path: str) -> bool:
    for name in candidates:
        p = os.path.join(run_dir, name)
        if os.path.isfile(p):
            shutil.copy2(p, dst_path)
            return True
    return False


def main() -> None:
    ultralytics.checks()
    device = 0 if torch.cuda.is_available() else "cpu"
    print(f"Training device: {device} | PyTorch: {torch.__version__} | Ultralytics: {ultralytics.__version__}")

    datasets = discover_datasets()
    ds_info = build_datasets(datasets)
    merged_yaml = str(ds_info["merged_yaml"])
    field_yaml = str(ds_info["field_yaml"])
    v4_yaml = str(ds_info["v4_yaml"])
    neg_test_images: List[str] = list(ds_info["neg_test_images"])

    train_kwargs = dict(
        data=merged_yaml,
        epochs=100,
        patience=0,
        imgsz=640,
        batch=32,
        amp=True,
        workers=4,
        cache=False,
        cos_lr=True,
        close_mosaic=10,
        seed=0,
        device=device,
        project=RUNS_PROJECT,
        name=RUN_NAME,
        exist_ok=True,
        plots=True,
        hsv_h=0.02,
        hsv_s=0.7,
        hsv_v=0.45,
        degrees=15.0,
        translate=0.12,
        scale=0.55,
        fliplr=0.5,
        flipud=0.15,
        mosaic=1.0,
        mixup=0.1,
        erasing=0.3,
    )

    try:
        model = YOLO("yolo26n.pt")
        model.train(**train_kwargs)
    except RuntimeError as exc:
        if "out of memory" in str(exc).lower() and train_kwargs["batch"] > 16:
            print("CUDA OOM with batch=32, retrying with batch=16...")
            torch.cuda.empty_cache()
            train_kwargs["batch"] = 16
            model = YOLO("yolo26n.pt")
            model.train(**train_kwargs)
        else:
            raise

    run_dir = os.path.join(RUNS_PROJECT, RUN_NAME)
    best_pt_src = os.path.join(run_dir, "weights", "best.pt")
    if not os.path.isfile(best_pt_src):
        raise FileNotFoundError(f"Training did not produce {best_pt_src}")

    best_pt_dst = os.path.join(WORKING_FINAL, "best.pt")
    shutil.copy2(best_pt_src, best_pt_dst)

    eval_dir = os.path.join(WORKING_FINAL, "evaluation")
    os.makedirs(eval_dir, exist_ok=True)
    copy_eval_file(run_dir, ("args.yaml",), os.path.join(eval_dir, "args.yaml"))
    copy_eval_file(run_dir, ("results.csv",), os.path.join(eval_dir, "results.csv"))
    copy_eval_file(run_dir, ("results.png",), os.path.join(eval_dir, "results.png"))
    copy_eval_file(
        run_dir,
        ("confusion_matrix_normalized.png",),
        os.path.join(eval_dir, "confusion_matrix_normalized.png"),
    )
    copy_eval_file(run_dir, ("BoxF1_curve.png", "F1_curve.png"), os.path.join(eval_dir, "F1_curve.png"))
    copy_eval_file(run_dir, ("BoxPR_curve.png", "PR_curve.png"), os.path.join(eval_dir, "PR_curve.png"))

    best_pt_model = YOLO(best_pt_src)
    print("\nEvaluating best.pt across validation & held-out splits...")
    pt_merged_val = extract_metrics(
        best_pt_model.val(data=merged_yaml, split="val", imgsz=640, workers=2)
    )
    pt_merged_test = extract_metrics(
        best_pt_model.val(data=merged_yaml, split="test", imgsz=640, workers=2)
    )
    pt_field_test = extract_metrics(
        best_pt_model.val(data=field_yaml, split="test", imgsz=640, workers=2)
    )
    pt_v4_test = extract_metrics(
        best_pt_model.val(data=v4_yaml, split="test", imgsz=640, workers=2)
    )
    neg_fpr_pt = eval_negative_fpr(best_pt_model, neg_test_images, imgsz=640)

    print("\nExporting ONNX + LiteRT FP32 + LiteRT w8a32...")
    onnx_path = best_pt_model.export(format="onnx", imgsz=640, simplify=True, nms=False)
    best_onnx_dst = os.path.join(WORKING_FINAL, "best.onnx")
    shutil.copy2(str(onnx_path), best_onnx_dst)

    fp32_path = best_pt_model.export(format="litert", imgsz=640, nms=False)
    best_fp32_dst = os.path.join(WORKING_FINAL, "best_e2e_fp32.tflite")
    shutil.copy2(str(fp32_path), best_fp32_dst)

    w8a32_path = best_pt_model.export(
        format="litert", quantize="w8a32", imgsz=640, nms=False
    )
    best_tflite_dst = os.path.join(WORKING_FINAL, "best.tflite")
    shutil.copy2(str(w8a32_path), best_tflite_dst)

    # IMPORTANT: workers=0 after JAX/LiteRT initialization to avoid fork deadlock.
    print("\nValidating exported TFLite parity on merged test split (workers=0)...")
    fp32_metrics = extract_metrics(
        YOLO(best_fp32_dst, task="detect").val(
            data=merged_yaml, split="test", imgsz=640, workers=0, device="cpu"
        )
    )
    w8a32_model = YOLO(best_tflite_dst, task="detect")
    w8a32_metrics = extract_metrics(
        w8a32_model.val(
            data=merged_yaml, split="test", imgsz=640, workers=0, device="cpu"
        )
    )
    w8a32_field = extract_metrics(
        w8a32_model.val(
            data=field_yaml, split="test", imgsz=640, workers=0, device="cpu"
        )
    )
    w8a32_v4 = extract_metrics(
        w8a32_model.val(
            data=v4_yaml, split="test", imgsz=640, workers=0, device="cpu"
        )
    )
    neg_fpr_w8a32 = eval_negative_fpr(w8a32_model, neg_test_images, imgsz=640)

    # Verify embedded metadata.json inside best.tflite.
    with zipfile.ZipFile(best_tflite_dst, "r") as zf:
        meta = json.loads(zf.read("metadata.json").decode("utf-8"))
    meta_names = [meta["names"][str(i)] for i in range(len(CANONICAL_NAMES))]
    if meta.get("task") != "detect" or meta.get("end2end") is not True or meta_names != CANONICAL_NAMES:
        raise RuntimeError(f"Embedded TFLite metadata mismatch: {meta}")

    with open(os.path.join(WORKING_FINAL, "labels.txt"), "w", encoding="utf-8") as fh:
        fh.write("\n".join(CANONICAL_NAMES) + "\n")

    clean_data_yaml = {
        "nc": len(CANONICAL_NAMES),
        "names": CANONICAL_NAMES,
    }
    with open(os.path.join(WORKING_FINAL, "data.yaml"), "w", encoding="utf-8") as fh:
        yaml.safe_dump(clean_data_yaml, fh, sort_keys=False)

    summary = {
        "run_name": RUN_NAME,
        "batch_used": train_kwargs["batch"],
        "epochs_configured": train_kwargs["epochs"],
        "patience_configured": train_kwargs["patience"],
        "ultralytics_version": ultralytics.__version__,
        "model_sizes_bytes": {
            "best_pt": os.path.getsize(best_pt_dst),
            "best_onnx": os.path.getsize(best_onnx_dst),
            "best_e2e_fp32_tflite": os.path.getsize(best_fp32_dst),
            "best_tflite_w8a32": os.path.getsize(best_tflite_dst),
        },
        "dataset_audit": {
            "stats": ds_info["stats"],
            "class_instances": ds_info["class_instances"],
            "field_counts": ds_info["field_counts"],
        },
        "metrics": {
            "pt_merged_val": pt_merged_val,
            "pt_merged_test": pt_merged_test,
            "pt_field_test": pt_field_test,
            "pt_v4_test": pt_v4_test,
            "tflite_e2e_fp32_merged_test": fp32_metrics,
            "tflite_e2e_w8a32_merged_test": w8a32_metrics,
            "tflite_e2e_w8a32_field_test": w8a32_field,
            "tflite_e2e_w8a32_v4_test": w8a32_v4,
            "negative_fpr_pt": neg_fpr_pt,
            "negative_fpr_w8a32": neg_fpr_w8a32,
        },
        "embedded_metadata": meta,
    }
    summary_path = os.path.join(WORKING_FINAL, "retrain_summary.json")
    with open(summary_path, "w", encoding="utf-8") as fh:
        json.dump(summary, fh, indent=2)

    print("\n=== DONE! SUMMARY ===")
    print(json.dumps({
        "pt_merged_test": pt_merged_test["map50"],
        "w8a32_merged_test": w8a32_metrics["map50"],
        "w8a32_field_test": w8a32_field["map50"],
        "w8a32_v4_test": w8a32_v4["map50"],
        "neg_fpr_w8a32": neg_fpr_w8a32,
    }, indent=2))


if __name__ == "__main__":
    main()
