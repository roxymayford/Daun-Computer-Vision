"""Frozen YOLO26s/YOLO26n teacher wrapper and Phase 1 teacher training helper.

Enforces Rule 1:
- Teacher weights are frozen (`requires_grad_(False)`), always `.eval()`, and executed
  exclusively inside `torch.no_grad()`.
- Captures P3/P4/P5 neck features from `model.model[-1].f` and dense one-to-many
  logits `[B, nc, H_l, W_l]` per level when available.
"""

from __future__ import annotations

import logging
import shutil
from pathlib import Path
from typing import Any, Dict, List, Optional, Sequence, Tuple

from .utils import CANONICAL_NAMES, ensure_dir

logger = logging.getLogger(__name__)


class YOLO26Teacher:
    """Frozen teacher detector wrapper exposing neck features, dense logits, and boxes."""

    def __init__(
        self,
        weights_path: str | Path,
        num_classes: int = 10,
        device: Optional[Any] = None,
    ) -> None:
        import torch
        from ultralytics import YOLO

        self.torch = torch
        self.weights_path = str(weights_path)
        self.num_classes = num_classes
        self.device = device or torch.device("cuda" if torch.cuda.is_available() else "cpu")

        self.yolo = YOLO(self.weights_path)
        self.nn_model = self.yolo.model.to(self.device)
        self.nn_model.eval()
        for param in self.nn_model.parameters():
            param.requires_grad_(False)

        self.detect_head = self.nn_model.model[-1]
        raw_f = getattr(self.detect_head, "f", [-1])
        if isinstance(raw_f, int):
            self.neck_indices: List[int] = [raw_f]
        else:
            self.neck_indices = [int(i) for i in raw_f]

        self._captured_feats: Dict[int, Any] = {}
        self._handles: List[Any] = []
        self._logit_branch_name: str = "uninitialized"
        self._attach_hooks()

    def _attach_hooks(self) -> None:
        for h in self._handles:
            h.remove()
        self._handles.clear()

        for idx in self.neck_indices:
            layer = self.nn_model.model[idx]

            def _make_hook(layer_idx: int):
                def _hook(_mod, _inp, out):
                    self._captured_feats[layer_idx] = out.detach()

                return _hook

            self._handles.append(layer.register_forward_hook(_make_hook(idx)))

        # Detect whether one-to-many classification branches exist (YOLO26 end2end).
        if hasattr(self.detect_head, "one2many") and isinstance(
            getattr(self.detect_head, "one2many"), dict
        ) and "cv3" in self.detect_head.one2many:
            self._logit_branch_name = "one2many.cv3"
        elif hasattr(self.detect_head, "one2many_cv3"):
            self._logit_branch_name = "one2many_cv3"
        elif hasattr(self.detect_head, "cv3"):
            self._logit_branch_name = "cv3"
            logger.warning(
                "YOLO26 head has no explicit one2many cls branch; using head.cv3."
            )
        else:
            self._logit_branch_name = "unknown"
            logger.warning("Could not locate Detect cls branch on YOLO26 teacher.")

    def _compute_dense_logits(self, neck_feats: List[Any]) -> List[Any]:
        """Run the Detect classification conv branch per P3/P4/P5 neck feature map."""
        head = self.detect_head
        if self._logit_branch_name == "one2many.cv3":
            branches = head.one2many["cv3"]
        elif self._logit_branch_name == "one2many_cv3":
            branches = head.one2many_cv3
        elif self._logit_branch_name == "cv3":
            branches = head.cv3
        else:
            raise RuntimeError(
                f"Unsupported YOLO26 Detect head structure: {type(head)}"
            )

        logits: List[Any] = []
        for feat, branch in zip(neck_feats, branches):
            out = branch(feat)
            if out.shape[1] != self.num_classes:
                raise RuntimeError(
                    f"Expected teacher dense logits with {self.num_classes} channels, "
                    f"got {tuple(out.shape)}"
                )
            logits.append(out.detach())
        return logits

    def extract(self, images: Any) -> Tuple[List[Any], List[Any]]:
        """Run frozen teacher on `[B, 3, H, W]` RGB `[0, 1]` batch inside `torch.no_grad()`.

        Returns `(neck_features, dense_logits)` aligned for P3, P4, P5.
        """
        assert not self.nn_model.training, "Teacher must always stay in eval() mode"
        self._captured_feats.clear()
        with self.torch.no_grad():
            x = images.to(self.device, non_blocking=True)
            _ = self.nn_model(x)
            neck_feats = [self._captured_feats[idx] for idx in self.neck_indices]
            dense_logits = self._compute_dense_logits(neck_feats)
        return neck_feats, dense_logits

    def feature_channels(self, imgsz: int = 640) -> List[int]:
        """Probe teacher neck channel counts per level using one dummy forward pass."""
        dummy = self.torch.zeros((1, 3, imgsz, imgsz), device=self.device)
        feats, _ = self.extract(dummy)
        return [int(f.shape[1]) for f in feats]

    def predict_boxes(
        self,
        images: Sequence[Any],
        conf_thr: float = 0.001,
        imgsz: int = 640,
    ) -> List[Dict[str, Any]]:
        """Predict standardized 0-indexed xyxy detections for the single evaluator."""
        assert not self.nn_model.training, "Teacher must remain in eval() mode"
        torch = self.torch
        # Convert normalized RGB tensors [3, H, W] -> uint8 HWC numpy/PIL or tensor batch
        batch = torch.stack([im.to(self.device) for im in images], dim=0)
        outputs: List[Dict[str, Any]] = []
        with torch.no_grad():
            results = self.yolo.predict(
                source=batch,
                imgsz=imgsz,
                conf=conf_thr,
                verbose=False,
                device=self.device,
            )
            for res in results:
                if res.boxes is None or len(res.boxes) == 0:
                    outputs.append(
                        {
                            "boxes": torch.zeros((0, 4), dtype=torch.float32),
                            "scores": torch.zeros((0,), dtype=torch.float32),
                            "labels": torch.zeros((0,), dtype=torch.int64),
                        }
                    )
                else:
                    outputs.append(
                        {
                            "boxes": res.boxes.xyxy.detach().cpu().to(torch.float32),
                            "scores": res.boxes.conf.detach().cpu().to(torch.float32),
                            "labels": res.boxes.cls.detach().cpu().to(torch.int64),
                        }
                    )
        return outputs

    def close(self) -> None:
        for h in self._handles:
            h.remove()
        self._handles.clear()


def train_teacher(
    config: Dict[str, Any],
    data_yaml: str | Path,
    output_weights: str | Path,
    project_dir: str | Path = "/tmp/kd_teacher_runs",
) -> Dict[str, Any]:
    """Train YOLO26s teacher (Phase 1) using exact E4_merged_n_640 hyperparameters."""
    from ultralytics import YOLO

    t_cfg = config["teacher"]
    t_args = dict(t_cfg["train_args"])
    out_w = Path(output_weights)
    ensure_dir(out_w.parent)

    model = YOLO(t_cfg["init_weights"])
    model.train(
        data=str(data_yaml),
        project=str(project_dir),
        name="teacher_yolo26s",
        exist_ok=True,
        plots=True,
        **t_args,
    )

    best_src = Path(project_dir) / "teacher_yolo26s" / "weights" / "best.pt"
    if not best_src.is_file():
        raise FileNotFoundError(f"Expected trained teacher weights at {best_src}")
    shutil.copy2(best_src, out_w)

    trained = YOLO(str(out_w))
    val_metrics = trained.val(data=str(data_yaml), split="val", imgsz=t_args["imgsz"], verbose=False)
    return {
        "weights": str(out_w),
        "ultralytics_val_map50": float(val_metrics.box.map50),
        "ultralytics_val_map50_95": float(val_metrics.box.map),
        "class_names": CANONICAL_NAMES,
    }
