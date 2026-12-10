"""YOLO-format dataset adapter for torchvision FCOS / detection models.

Handles:
- Canonical 0..9 -> torchvision 1..10 label offset (0 is reserved for background).
- Empty-label negative images (e.g. PlantDoc non-tomato samples) with valid 0-box tensors.
- Base-only filtering for Phase 7 while avoiding false-negative leakage from novel-only images.
- Shared lightweight student augmentations and 640x640 fixed sizing (no external resize).
"""

from __future__ import annotations

import os
import random
from pathlib import Path
from typing import Any, Callable, Dict, Iterable, List, Optional, Sequence, Set, Tuple

from PIL import Image, ImageDraw, ImageEnhance

from .utils import CANONICAL_NAMES, ensure_dir

IMAGE_EXTS = {".jpg", ".jpeg", ".png", ".webp", ".bmp"}


def to_torchvision_label(yolo_id: int, num_classes: int = 10) -> int:
    if yolo_id < 0 or yolo_id >= num_classes:
        raise ValueError(f"YOLO class ID {yolo_id} out of range [0, {num_classes})")
    return yolo_id + 1


def from_torchvision_label(tv_id: int, num_classes: int = 10) -> int:
    if tv_id <= 0 or tv_id > num_classes:
        raise ValueError(
            f"Torchvision label {tv_id} invalid (0 is background; expected 1..{num_classes})"
        )
    return tv_id - 1


def yolo_to_xyxy(
    xc: float, yc: float, w: float, h: float, img_w: int, img_h: int
) -> Tuple[float, float, float, float]:
    x1 = max(0.0, min(float(img_w), (xc - w / 2.0) * img_w))
    y1 = max(0.0, min(float(img_h), (yc - h / 2.0) * img_h))
    x2 = max(0.0, min(float(img_w), (xc + w / 2.0) * img_w))
    y2 = max(0.0, min(float(img_h), (yc + h / 2.0) * img_h))
    return x1, y1, x2, y2


def xyxy_to_yolo(
    x1: float, y1: float, x2: float, y2: float, img_w: int, img_h: int
) -> Tuple[float, float, float, float]:
    cx1 = max(0.0, min(float(img_w), x1))
    cy1 = max(0.0, min(float(img_h), y1))
    cx2 = max(0.0, min(float(img_w), x2))
    cy2 = max(0.0, min(float(img_h), y2))
    bw = max(0.0, (cx2 - cx1) / float(img_w))
    bh = max(0.0, (cy2 - cy1) / float(img_h))
    xc = ((cx1 + cx2) / 2.0) / float(img_w)
    yc = ((cy1 + cy2) / 2.0) / float(img_h)
    return xc, yc, bw, bh


def parse_yolo_txt(
    lines: Iterable[str],
    img_w: int,
    img_h: int,
    num_classes: int = 10,
    allowed_classes: Optional[Set[int]] = None,
    class_agnostic: bool = False,
) -> Tuple[List[List[float]], List[int], int]:
    """Parse YOLO label lines into xyxy pixel boxes and 1-indexed torchvision labels.

    Returns (boxes_xyxy, tv_labels, raw_box_count).
    """
    boxes: List[List[float]] = []
    labels: List[int] = []
    raw_box_count = 0

    for raw in lines:
        parts = raw.strip().split()
        if len(parts) < 5:
            continue
        try:
            cid = int(float(parts[0]))
            xc, yc, bw, bh = [float(x) for x in parts[1:5]]
        except ValueError:
            continue
        if cid < 0 or cid >= num_classes:
            continue
        raw_box_count += 1
        if allowed_classes is not None and cid not in allowed_classes:
            continue
        x1, y1, x2, y2 = yolo_to_xyxy(xc, yc, bw, bh, img_w, img_h)
        if (x2 - x1) <= 1.0 or (y2 - y1) <= 1.0:
            continue
        boxes.append([x1, y1, x2, y2])
        labels.append(1 if class_agnostic else to_torchvision_label(cid, num_classes))

    return boxes, labels, raw_box_count


def letterbox_image_and_boxes(
    img: Image.Image,
    boxes: List[List[float]],
    labels: List[int],
    target_size: int = 640,
    fill: Tuple[int, int, int] = (114, 114, 114),
) -> Tuple[Image.Image, List[List[float]], List[int]]:
    """Resize preserving aspect ratio into (target_size, target_size) with gray padding."""
    orig_w, orig_h = img.size
    if orig_w == target_size and orig_h == target_size:
        return img, boxes, labels

    scale = min(target_size / float(orig_w), target_size / float(orig_h))
    new_w = max(1, int(round(orig_w * scale)))
    new_h = max(1, int(round(orig_h * scale)))
    resized = img.resize((new_w, new_h), Image.BILINEAR)

    canvas = Image.new("RGB", (target_size, target_size), fill)
    pad_x = (target_size - new_w) // 2
    pad_y = (target_size - new_h) // 2
    canvas.paste(resized, (pad_x, pad_y))

    out_boxes: List[List[float]] = []
    out_labels: List[int] = []
    for box, lbl in zip(boxes, labels):
        x1 = max(0.0, min(float(target_size), box[0] * scale + pad_x))
        y1 = max(0.0, min(float(target_size), box[1] * scale + pad_y))
        x2 = max(0.0, min(float(target_size), box[2] * scale + pad_x))
        y2 = max(0.0, min(float(target_size), box[3] * scale + pad_y))
        if (x2 - x1) > 1.0 and (y2 - y1) > 1.0:
            out_boxes.append([x1, y1, x2, y2])
            out_labels.append(lbl)
    return canvas, out_boxes, out_labels


def apply_student_augmentations(
    img: Image.Image,
    boxes: List[List[float]],
    labels: List[int],
    imgsz: int = 640,
    rng: Optional[random.Random] = None,
) -> Tuple[Image.Image, List[List[float]], List[int]]:
    """Shared lightweight student augmentations: hflip, color jitter, light scale/translate."""
    r = rng or random
    out_img = img
    out_boxes = [list(b) for b in boxes]
    out_labels = list(labels)

    if r.random() < 0.5:
        out_img = out_img.transpose(Image.FLIP_LEFT_RIGHT)
        out_boxes = [[float(imgsz) - b[2], b[1], float(imgsz) - b[0], b[3]] for b in out_boxes]

    # Light color jitter
    if r.random() < 0.8:
        out_img = ImageEnhance.Brightness(out_img).enhance(r.uniform(0.85, 1.15))
        out_img = ImageEnhance.Contrast(out_img).enhance(r.uniform(0.85, 1.15))
        out_img = ImageEnhance.Color(out_img).enhance(r.uniform(0.85, 1.15))

    # Light scale & translate
    if r.random() < 0.5:
        scale = r.uniform(0.88, 1.12)
        tx = r.uniform(-0.05, 0.05) * imgsz
        ty = r.uniform(-0.05, 0.05) * imgsz
        scaled_w = max(16, int(round(imgsz * scale)))
        scaled_h = max(16, int(round(imgsz * scale)))
        resized = out_img.resize((scaled_w, scaled_h), Image.BILINEAR)
        canvas = Image.new("RGB", (imgsz, imgsz), (114, 114, 114))
        ox = int(round((imgsz - scaled_w) / 2.0 + tx))
        oy = int(round((imgsz - scaled_h) / 2.0 + ty))
        canvas.paste(resized, (ox, oy))
        out_img = canvas

        clipped_boxes: List[List[float]] = []
        clipped_labels: List[int] = []
        for b, lbl in zip(out_boxes, out_labels):
            x1 = max(0.0, min(float(imgsz), b[0] * scale + ox))
            y1 = max(0.0, min(float(imgsz), b[1] * scale + oy))
            x2 = max(0.0, min(float(imgsz), b[2] * scale + ox))
            y2 = max(0.0, min(float(imgsz), b[3] * scale + oy))
            if (x2 - x1) > 2.0 and (y2 - y1) > 2.0:
                clipped_boxes.append([x1, y1, x2, y2])
                clipped_labels.append(lbl)
        out_boxes = clipped_boxes
        out_labels = clipped_labels

    return out_img, out_boxes, out_labels


class YoloTorchvisionDataset:
    """Lazy-PyTorch dataset reading frozen YOLO directory layouts for torchvision detectors."""

    def __init__(
        self,
        root_dir: str | Path,
        split: str = "train",
        imgsz: int = 640,
        is_train: bool = False,
        num_classes: int = 10,
        allowed_classes: Optional[Set[int]] = None,
        class_agnostic: bool = False,
        keep_negative_images: bool = True,
        max_samples: Optional[int] = None,
        transform: Optional[Callable[..., Any]] = None,
    ) -> None:
        self.root_dir = Path(root_dir)
        self.split = split
        self.imgsz = imgsz
        self.is_train = is_train
        self.num_classes = num_classes
        self.allowed_classes = allowed_classes
        self.class_agnostic = class_agnostic
        self.transform = transform

        img_dir = self.root_dir / "images" / split
        lbl_dir = self.root_dir / "labels" / split
        if not img_dir.is_dir():
            raise FileNotFoundError(f"Image split directory not found: {img_dir}")

        self.samples: List[Tuple[Path, Optional[Path]]] = []
        for fn in sorted(os.listdir(img_dir)):
            if Path(fn).suffix.lower() not in IMAGE_EXTS:
                continue
            img_p = img_dir / fn
            lbl_p = lbl_dir / f"{Path(fn).stem}.txt"
            has_lbl = lbl_p.is_file()
            if allowed_classes is not None and has_lbl:
                lines = lbl_p.read_text(encoding="utf-8", errors="replace").splitlines()
                non_empty_cids = []
                for ln in lines:
                    parts = ln.strip().split()
                    if len(parts) >= 5:
                        non_empty_cids.append(int(float(parts[0])))
                # Exclude images that originally had boxes, none of which belong to allowed_classes
                if non_empty_cids and not any(c in allowed_classes for c in non_empty_cids):
                    continue
                if not non_empty_cids and not keep_negative_images:
                    continue
            elif not keep_negative_images and (not has_lbl or lbl_p.stat().st_size == 0):
                continue

            self.samples.append((img_p, lbl_p if has_lbl else None))
            if max_samples is not None and len(self.samples) >= max_samples:
                break

    def __len__(self) -> int:
        return len(self.samples)

    def __getitem__(self, idx: int):
        import torch
        from torchvision.transforms import functional as TF

        img_p, lbl_p = self.samples[idx]
        with Image.open(img_p) as raw_im:
            img = raw_im.convert("RGB")
        orig_w, orig_h = img.size

        lines: List[str] = []
        if lbl_p is not None and lbl_p.is_file():
            lines = lbl_p.read_text(encoding="utf-8", errors="replace").splitlines()

        boxes, labels, _ = parse_yolo_txt(
            lines,
            orig_w,
            orig_h,
            num_classes=self.num_classes,
            allowed_classes=self.allowed_classes,
            class_agnostic=False,
        )
        img, boxes, labels = letterbox_image_and_boxes(img, boxes, labels, target_size=self.imgsz)
        if self.is_train:
            img, boxes, labels = apply_student_augmentations(img, boxes, labels, imgsz=self.imgsz)

        if self.transform is not None:
            img, boxes, labels = self.transform(img, boxes, labels)

        img_tensor = TF.to_tensor(img)  # [3, imgsz, imgsz] float32 in [0, 1]
        if boxes:
            box_tensor = torch.tensor(boxes, dtype=torch.float32)
            orig_lbl_tensor = torch.tensor([lbl - 1 for lbl in labels], dtype=torch.int64)
            lbl_tensor = (
                torch.ones_like(orig_lbl_tensor)
                if self.class_agnostic
                else torch.tensor(labels, dtype=torch.int64)
            )
            assert int(lbl_tensor.min().item()) >= 1, (
                f"Torchvision labels must be >= 1, got {lbl_tensor.tolist()}"
            )
            is_negative = False
        else:
            box_tensor = torch.zeros((0, 4), dtype=torch.float32)
            orig_lbl_tensor = torch.zeros((0,), dtype=torch.int64)
            lbl_tensor = torch.zeros((0,), dtype=torch.int64)
            is_negative = True

        target: Dict[str, Any] = {
            "boxes": box_tensor,
            "labels": lbl_tensor,
            "orig_labels": orig_lbl_tensor,
            "image_id": torch.tensor([idx], dtype=torch.int64),
            "is_negative": is_negative,
            "image_path": str(img_p),
        }
        return img_tensor, target


def detection_collate_fn(batch: Sequence[Tuple[Any, Dict[str, Any]]]):
    return [b[0] for b in batch], [b[1] for b in batch]


def visualize_gt_samples(
    dataset: YoloTorchvisionDataset,
    out_dir: str | Path,
    n: int = 10,
    class_names: Optional[Sequence[str]] = None,
) -> List[Path]:
    """Save `n` annotated GT sanity-check images (Phase 2) using PIL."""
    from torchvision.transforms import functional as TF

    names = list(class_names or CANONICAL_NAMES)
    dst_dir = ensure_dir(out_dir)
    saved: List[Path] = []

    count = min(n, len(dataset))
    for i in range(count):
        img_tensor, target = dataset[i]
        pil_im = TF.to_pil_image(img_tensor.clamp(0.0, 1.0))
        draw = ImageDraw.Draw(pil_im)
        boxes = target["boxes"].tolist()
        labels = target["labels"].tolist()
        for box, tv_lbl in zip(boxes, labels):
            cid = from_torchvision_label(int(tv_lbl), num_classes=len(names))
            cls_name = names[cid]
            draw.rectangle(box, outline=(255, 61, 139), width=2)
            draw.text((box[0] + 2, max(0.0, box[1] - 12)), cls_name, fill=(255, 61, 139))
        if not boxes:
            draw.text((8, 8), "NEGATIVE (0 boxes)", fill=(216, 203, 179))
        out_p = dst_dir / f"gt_sample_{i:02d}.png"
        pil_im.save(out_p)
        saved.append(out_p)
    return saved
