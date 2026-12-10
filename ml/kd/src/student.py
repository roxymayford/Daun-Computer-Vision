"""Generic timm + FPN + FCOS student detector builder.

Pure-Python `select_stride_indices_from_reductions` runs without PyTorch so unit tests
can validate stride selection on low-RAM local environments.
"""

from __future__ import annotations

from collections import OrderedDict
from typing import Any, Dict, List, Optional, Sequence, Tuple

try:
    import torch
    import torch.nn as nn
    from torchvision.ops.feature_pyramid_network import ExtraFPNBlock, FeaturePyramidNetwork

    _HAS_TORCH = True
except ImportError:  # pragma: no cover - local 2 GB RAM environment without PyTorch
    torch = None  # type: ignore[assignment]
    nn = None  # type: ignore[assignment]
    ExtraFPNBlock = object  # type: ignore[assignment,misc]
    FeaturePyramidNetwork = object  # type: ignore[assignment,misc]
    _HAS_TORCH = False

_BaseModule = nn.Module if _HAS_TORCH else object


def select_stride_indices_from_reductions(
    reductions: Sequence[int],
    target_strides: Sequence[int] = (8, 16, 32),
) -> Tuple[int, ...]:
    """Select timm `out_indices` matching exact feature strides `(8, 16, 32)`."""
    selected: List[int] = []
    for target in target_strides:
        matches = [idx for idx, stride in enumerate(reductions) if int(stride) == int(target)]
        if not matches:
            raise ValueError(
                f"Backbone reductions {list(reductions)} missing required stride {target}. "
                "Pick an equivalent timm backbone supporting strides (8, 16, 32)."
            )
        selected.append(matches[-1])
    return tuple(selected)


class _P6P7FromP5(ExtraFPNBlock if _HAS_TORCH else object):  # type: ignore[misc]
    """Version-independent P6/P7 pyramid generator taking FPN P5 (`channels`)."""

    def __init__(self, channels: int) -> None:
        if not _HAS_TORCH:
            raise RuntimeError("PyTorch is required to instantiate _P6P7FromP5")
        super().__init__()
        self.p6 = nn.Conv2d(channels, channels, kernel_size=3, stride=2, padding=1)
        self.p7 = nn.Conv2d(channels, channels, kernel_size=3, stride=2, padding=1)
        self.relu = nn.ReLU(inplace=True)

    def forward(
        self,
        results: List[Any],
        x: List[Any],
        names: List[str],
    ) -> Tuple[List[Any], List[str]]:
        p6 = self.p6(results[-1])
        p7 = self.p7(self.relu(p6))
        results.extend([p6, p7])
        names.extend(["p6", "p7"])
        return results, names


class TimmBackboneWithFPN(_BaseModule):
    """Wrap any timm `features_only` backbone + FPN (`P3..P7`) for torchvision FCOS."""

    def __init__(
        self,
        backbone_name: str,
        pretrained: bool = True,
        fpn_channels: int = 256,
        target_strides: Tuple[int, ...] = (8, 16, 32),
    ) -> None:
        if not _HAS_TORCH:
            raise RuntimeError("PyTorch and timm are required to build TimmBackboneWithFPN")
        import timm

        super().__init__()
        probe = timm.create_model(backbone_name, features_only=True, pretrained=False)
        reductions = list(probe.feature_info.reduction())
        del probe
        out_indices = select_stride_indices_from_reductions(reductions, target_strides)

        self.body = timm.create_model(
            backbone_name,
            features_only=True,
            pretrained=pretrained,
            out_indices=out_indices,
        )
        in_channels_list = list(self.body.feature_info.channels())
        self.fpn = FeaturePyramidNetwork(
            in_channels_list=in_channels_list,
            out_channels=fpn_channels,
            extra_blocks=_P6P7FromP5(fpn_channels),
        )
        self.out_channels = fpn_channels
        self.backbone_name = backbone_name
        self.last_p3_p5: List[Any] = []

    def forward(self, x: Any) -> "OrderedDict[str, Any]":
        raw_feats = self.body(x)
        feat_dict = OrderedDict(
            (str(i), f) for i, f in enumerate(raw_feats)
        )
        fpn_out = self.fpn(feat_dict)
        # Keep P3, P4, P5 (first 3 FPN levels) for feature KD and embedding branch.
        self.last_p3_p5 = [fpn_out["0"], fpn_out["1"], fpn_out["2"]]
        return fpn_out


class StudentDetector(_BaseModule):
    """Torchvision FCOS (or RetinaNet fallback) wrapper exposing KD & embedding hooks."""

    def __init__(
        self,
        backbone_name: str,
        num_classes: int = 10,
        pretrained: bool = True,
        fpn_channels: int = 256,
        imgsz: int = 640,
        class_agnostic: bool = False,
        embed_dim: int = 0,
        cosine_scale: float = 16.0,
        head: str = "fcos",
    ) -> None:
        if not _HAS_TORCH:
            raise RuntimeError("PyTorch and torchvision are required to build StudentDetector")
        from torchvision.models.detection import FCOS, RetinaNet
        from torchvision.models.detection.anchor_utils import AnchorGenerator

        super().__init__()
        self.backbone_name = backbone_name
        self.num_classes = num_classes
        self.class_agnostic = class_agnostic
        self.embed_dim = embed_dim
        self.head_type = head

        # Torchvision reserves class 0 for background -> 2 classes if class-agnostic else nc + 1.
        tv_num_classes = 2 if class_agnostic else (num_classes + 1)
        backbone = TimmBackboneWithFPN(
            backbone_name=backbone_name,
            pretrained=pretrained,
            fpn_channels=fpn_channels,
        )

        if head == "fcos":
            self.detector = FCOS(
                backbone=backbone,
                num_classes=tv_num_classes,
                min_size=imgsz,
                max_size=imgsz,
                fixed_size=(imgsz, imgsz),
            )
        elif head == "retinanet_resnet50_fpn":
            anchor_sizes = tuple((s,) for s in (32, 64, 128, 256, 512))
            aspect_ratios = ((0.5, 1.0, 2.0),) * len(anchor_sizes)
            self.detector = RetinaNet(
                backbone=backbone,
                num_classes=tv_num_classes,
                anchor_generator=AnchorGenerator(anchor_sizes, aspect_ratios),
                min_size=imgsz,
                max_size=imgsz,
                fixed_size=(imgsz, imgsz),
            )
        else:
            raise ValueError(f"Unsupported student head '{head}'")

        self.embed_branch = None
        self.cosine_cls = None
        if embed_dim > 0:
            from .embed_head import CosineClassifier, EmbeddingBranch

            self.embed_branch = EmbeddingBranch(in_channels=fpn_channels, embed_dim=embed_dim)
            self.cosine_cls = CosineClassifier(
                embed_dim=embed_dim, num_classes=num_classes, scale=cosine_scale
            )

        self._cls_logits_per_level: List[Any] = []
        self._install_cls_hook()

    def _install_cls_hook(self) -> None:
        cls_head = getattr(self.detector.head, "classification_head", None)
        cls_conv = getattr(cls_head, "cls_logits", None)
        if cls_conv is None:
            return

        def _cls_hook(_mod, _inp, out):
            # FCOS applies shared cls_logits once per level P3..P7; capture first 3 (P3..P5).
            if len(self._cls_logits_per_level) < 3:
                self._cls_logits_per_level.append(out)

        cls_conv.register_forward_hook(_cls_hook)

    def forward(
        self,
        images: List[Any],
        targets: Optional[List[Dict[str, Any]]] = None,
    ) -> Tuple[Any, Dict[str, Any]]:
        self._cls_logits_per_level.clear()
        out = self.detector(images, targets)
        fpn_feats = list(self.detector.backbone.last_p3_p5)
        raw_logits = list(self._cls_logits_per_level)

        if raw_logits:
            if self.class_agnostic:
                # Foreground objectness logit is channel 1 (channel 0 is background).
                cls_logits = [lg[:, 1:2, :, :] for lg in raw_logits]
            else:
                # Strip background channel 0 -> [B, num_classes, H_l, W_l] aligned with YOLO26.
                cls_logits = [lg[:, 1:, :, :] for lg in raw_logits]
        else:
            cls_logits = []

        extras: Dict[str, Any] = {
            "fpn_feats": fpn_feats,
            "cls_logits": cls_logits,
        }
        if self.embed_branch is not None and fpn_feats:
            extras["embed_maps"] = self.embed_branch(fpn_feats)
        return out, extras


def build_student(
    backbone_name: str,
    num_classes: int = 10,
    pretrained: bool = True,
    fpn_channels: int = 256,
    imgsz: int = 640,
    class_agnostic: bool = False,
    embed_dim: int = 0,
    cosine_scale: float = 16.0,
    head: str = "fcos",
) -> StudentDetector:
    return StudentDetector(
        backbone_name=backbone_name,
        num_classes=num_classes,
        pretrained=pretrained,
        fpn_channels=fpn_channels,
        imgsz=imgsz,
        class_agnostic=class_agnostic,
        embed_dim=embed_dim,
        cosine_scale=cosine_scale,
        head=head,
    )


def reparameterize_for_export(student: StudentDetector) -> StudentDetector:
    """Fuse reparameterizable timm blocks (e.g. RepVGG) before mobile export."""
    import timm

    student.eval()
    if hasattr(timm, "utils") and hasattr(timm.utils, "reparameterize_model"):
        student.detector.backbone.body = timm.utils.reparameterize_model(
            student.detector.backbone.body
        )
    return student
