"""Knowledge Distillation loss functions (E2 Feature, E3 Dense Logit, E4 Both, E6 Objectness)."""

from __future__ import annotations

import logging
from typing import Any, Dict, List, Sequence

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
logger = logging.getLogger(__name__)


def _align_spatial(tensor: Any, target_hw: Sequence[int], warn_state: Dict[str, bool], tag: str) -> Any:
    if tuple(tensor.shape[-2:]) == tuple(target_hw):
        return tensor
    if not warn_state.get(tag, False):
        logger.warning(
            "Spatial grid mismatch on %s: student %s vs teacher %s; interpolating bilinearly.",
            tag,
            tuple(tensor.shape[-2:]),
            tuple(target_hw),
        )
        warn_state[tag] = True
    return F.interpolate(tensor, size=tuple(target_hw), mode="bilinear", align_corners=False)


class FeatureKDAdapter(_BaseModule):
    """1x1 convolution adapters aligning student FPN P3..P5 features to teacher neck channels."""

    def __init__(
        self,
        student_channels: Sequence[int],
        teacher_channels: Sequence[int],
        loss_type: str = "mse",
    ) -> None:
        if not _HAS_TORCH:
            raise RuntimeError("PyTorch is required for FeatureKDAdapter")
        if len(student_channels) != len(teacher_channels):
            raise ValueError(
                f"Level count mismatch: student {len(student_channels)} vs teacher {len(teacher_channels)}"
            )
        super().__init__()
        self.loss_type = loss_type
        self.adapters = nn.ModuleList(
            [nn.Conv2d(int(sc), int(tc), kernel_size=1) for sc, tc in zip(student_channels, teacher_channels)]
        )
        self._warned: Dict[str, bool] = {}

    def forward(self, student_feats: List[Any], teacher_feats: List[Any]) -> Any:
        losses: List[Any] = []
        for lvl, (adapter, s_feat, t_feat) in enumerate(zip(self.adapters, student_feats, teacher_feats)):
            s_proj = adapter(s_feat)
            s_proj = _align_spatial(s_proj, t_feat.shape[-2:], self._warned, f"feat_p{lvl + 3}")
            t_det = t_feat.detach().to(s_proj.dtype)
            if self.loss_type == "cosine":
                cos = F.cosine_similarity(s_proj, t_det, dim=1)
                losses.append((1.0 - cos).mean())
            else:
                s_norm = F.normalize(s_proj, p=2, dim=1)
                t_norm = F.normalize(t_det, p=2, dim=1)
                losses.append(F.mse_loss(s_norm, t_norm))
        return torch.stack(losses).mean()


class DenseLogitKDLoss(_BaseModule):
    """Per-location dense classification logit distillation across P3..P5."""

    def __init__(self, temperature: float = 2.0, loss_type: str = "bce") -> None:
        if not _HAS_TORCH:
            raise RuntimeError("PyTorch is required for DenseLogitKDLoss")
        super().__init__()
        self.temperature = float(temperature)
        self.loss_type = loss_type
        self._warned: Dict[str, bool] = {}

    def forward(self, student_logits: List[Any], teacher_logits: List[Any]) -> Any:
        losses: List[Any] = []
        t = max(1e-4, self.temperature)
        for lvl, (s_lg, t_lg) in enumerate(zip(student_logits, teacher_logits)):
            s_aligned = _align_spatial(s_lg, t_lg.shape[-2:], self._warned, f"logit_p{lvl + 3}")
            t_det = t_lg.detach().to(s_aligned.dtype)
            if self.loss_type == "kl":
                s_log_p = F.log_softmax(s_aligned / t, dim=1)
                t_prob = F.softmax(t_det / t, dim=1)
                losses.append(F.kl_div(s_log_p, t_prob, reduction="batchmean") * (t * t))
            else:
                t_soft = torch.sigmoid(t_det / t)
                losses.append(F.binary_cross_entropy_with_logits(s_aligned / t, t_soft) * (t * t))
        return torch.stack(losses).mean()


class ObjectnessKDLoss(_BaseModule):
    """Phase 7 class-agnostic objectness distillation from max teacher class confidence."""

    def __init__(self, temperature: float = 2.0) -> None:
        if not _HAS_TORCH:
            raise RuntimeError("PyTorch is required for ObjectnessKDLoss")
        super().__init__()
        self.temperature = float(temperature)
        self._warned: Dict[str, bool] = {}

    def forward(self, student_obj_logits: List[Any], teacher_logits: List[Any]) -> Any:
        losses: List[Any] = []
        t = max(1e-4, self.temperature)
        for lvl, (s_obj, t_lg) in enumerate(zip(student_obj_logits, teacher_logits)):
            s_aligned = _align_spatial(s_obj, t_lg.shape[-2:], self._warned, f"obj_p{lvl + 3}")
            with torch.no_grad():
                t_obj_prob = torch.sigmoid(t_lg / t).max(dim=1, keepdim=True).values
            losses.append(F.binary_cross_entropy_with_logits(s_aligned / t, t_obj_prob.to(s_aligned.dtype)))
        return torch.stack(losses).mean()


class DistillationLoss(_BaseModule):
    """Unified KD objective supporting experiments E1 (no KD), E2, E3, E4, and E6."""

    def __init__(
        self,
        exp_id: str,
        student_channels: Sequence[int] = (256, 256, 256),
        teacher_channels: Sequence[int] = (128, 256, 512),
        lambda_feat: float = 1.0,
        lambda_logit: float = 1.0,
        temperature: float = 2.0,
        feat_loss_type: str = "mse",
        logit_loss_type: str = "bce",
    ) -> None:
        if not _HAS_TORCH:
            raise RuntimeError("PyTorch is required for DistillationLoss")
        super().__init__()
        self.exp_id = exp_id.upper()
        self.lambda_feat = float(lambda_feat)
        self.lambda_logit = float(lambda_logit)

        self.use_feat = self.exp_id in {"E2", "E4", "E6"}
        self.use_logit = self.exp_id in {"E3", "E4"}
        self.use_obj = self.exp_id == "E6"

        self.feat_kd = (
            FeatureKDAdapter(student_channels, teacher_channels, loss_type=feat_loss_type)
            if self.use_feat
            else None
        )
        self.logit_kd = (
            DenseLogitKDLoss(temperature=temperature, loss_type=logit_loss_type)
            if self.use_logit
            else None
        )
        self.obj_kd = ObjectnessKDLoss(temperature=temperature) if self.use_obj else None

    def forward(
        self,
        det_losses: Dict[str, Any],
        student_extras: Dict[str, Any],
        teacher_feats: Optional[List[Any]] = None,
        teacher_logits: Optional[List[Any]] = None,
        embed_loss: Optional[Any] = None,
    ) -> Tuple[Any, Dict[str, float]]:
        det_total = sum(det_losses.values())
        total = det_total
        zero = det_total.detach() * 0.0

        feat_val = zero
        logit_val = zero
        if self.feat_kd is not None and teacher_feats is not None:
            feat_val = self.feat_kd(student_extras["fpn_feats"], teacher_feats)
            total = total + self.lambda_feat * feat_val

        if self.logit_kd is not None and teacher_logits is not None:
            logit_val = self.logit_kd(student_extras["cls_logits"], teacher_logits)
            total = total + self.lambda_logit * logit_val
        elif self.obj_kd is not None and teacher_logits is not None:
            logit_val = self.obj_kd(student_extras["cls_logits"], teacher_logits)
            total = total + self.lambda_logit * logit_val

        embed_val = zero
        if embed_loss is not None:
            embed_val = embed_loss
            total = total + embed_val

        # Guard against NaNs on edge batches (e.g. all-negative batches)
        if not torch.isfinite(total):
            raise FloatingPointError(
                f"Non-finite KD loss encountered: det={det_total.item()}, "
                f"feat={feat_val.item()}, logit={logit_val.item()}"
            )

        metrics = {
            "loss_total": float(total.detach().item()),
            "loss_det": float(det_total.detach().item()),
            "loss_feat": float(feat_val.detach().item()),
            "loss_logit": float(logit_val.detach().item()),
            "loss_embed": float(embed_val.detach().item()),
        }
        return total, metrics
