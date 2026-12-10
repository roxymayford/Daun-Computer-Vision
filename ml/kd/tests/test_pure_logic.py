"""Pure-Python unit tests for ml/kd/ safe to run on 2 GB RAM without PyTorch."""

from __future__ import annotations

import copy
import sys
import tempfile
import unittest
from pathlib import Path

KD_ROOT = Path(__file__).resolve().parents[1]
if str(KD_ROOT) not in sys.path:
    sys.path.insert(0, str(KD_ROOT))

from src.analyze import (
    aggregate_experiment_csvs,
    mean_std,
    paired_bootstrap_pvalue,
    paired_ttest_stat,
    retention_per_ms,
)
from src.data import (
    from_torchvision_label,
    parse_yolo_txt,
    to_torchvision_label,
    xyxy_to_yolo,
    yolo_to_xyxy,
)
from src.embed_head import PrototypeBank, compute_auroc, cosine_similarity, l2_normalize
from src.evaluate import check_ultralytics_parity, compute_fpr, compute_retention
from src.freeze_split import (
    parse_and_sanitize_labels,
    read_manifest,
    summarize_manifest_records,
    verify_manifest_counts,
    write_manifest,
)
from src.student import select_stride_indices_from_reductions
from src.utils import (
    BASE_CLASSES,
    CANONICAL_NAMES,
    NOVEL_CLASSES,
    append_csv_row,
    is_run_completed,
    load_config,
    validate_config,
)


class TestConfigAndLabels(unittest.TestCase):
    def test_config_matches_flutter_labels_exact_order(self) -> None:
        cfg = load_config(KD_ROOT / "config.yaml")
        labels_path = KD_ROOT.parent / "models" / "flutter" / "labels.txt"
        flutter_labels = [
            ln.strip()
            for ln in labels_path.read_text(encoding="utf-8").splitlines()
            if ln.strip()
        ]
        self.assertEqual(cfg["class_names"], CANONICAL_NAMES)
        self.assertEqual(flutter_labels, CANONICAL_NAMES)
        self.assertEqual(len(cfg["class_names"]), 10)

    def test_base_novel_split_integrity(self) -> None:
        cfg = load_config(KD_ROOT / "config.yaml")
        base = cfg["phase7"]["base_classes"]
        novel = cfg["phase7"]["novel_classes"]
        self.assertEqual(base, BASE_CLASSES)
        self.assertEqual(novel, NOVEL_CLASSES)
        self.assertEqual(len(base), 7)
        self.assertEqual(len(novel), 3)
        self.assertEqual(set(base) & set(novel), set())
        self.assertEqual(set(base) | set(novel), set(CANONICAL_NAMES))
        self.assertIn("healthy", base)
        self.assertIn("mosaic_virus", base)
        self.assertEqual(set(novel), {"leaf_mold", "spotted_spider_mites", "target_spot"})

    def test_invalid_config_rejected(self) -> None:
        cfg = load_config(KD_ROOT / "config.yaml")
        bad = copy.deepcopy(cfg)
        bad["class_names"] = list(reversed(bad["class_names"]))
        with self.assertRaises(ValueError):
            validate_config(bad)

        bad_overlap = copy.deepcopy(cfg)
        bad_overlap["phase7"]["novel_classes"] = ["healthy", "leaf_mold", "target_spot"]
        with self.assertRaises(ValueError):
            validate_config(bad_overlap)


class TestDataAndLabelOffsets(unittest.TestCase):
    def test_label_offset_roundtrip_and_guards(self) -> None:
        for cid in range(10):
            tv = to_torchvision_label(cid, num_classes=10)
            self.assertEqual(tv, cid + 1)
            self.assertEqual(from_torchvision_label(tv, num_classes=10), cid)

        with self.assertRaises(ValueError):
            to_torchvision_label(-1, num_classes=10)
        with self.assertRaises(ValueError):
            to_torchvision_label(10, num_classes=10)
        with self.assertRaises(ValueError):
            from_torchvision_label(0, num_classes=10)  # background 0 disallowed
        with self.assertRaises(ValueError):
            from_torchvision_label(11, num_classes=10)

    def test_yolo_xyxy_roundtrip_and_degenerate_filter(self) -> None:
        x1, y1, x2, y2 = yolo_to_xyxy(0.5, 0.5, 0.25, 0.5, 640, 640)
        self.assertAlmostEqual(x1, 240.0)
        self.assertAlmostEqual(y1, 160.0)
        self.assertAlmostEqual(x2, 400.0)
        self.assertAlmostEqual(y2, 480.0)
        xc, yc, bw, bh = xyxy_to_yolo(x1, y1, x2, y2, 640, 640)
        self.assertAlmostEqual(xc, 0.5)
        self.assertAlmostEqual(yc, 0.5)
        self.assertAlmostEqual(bw, 0.25)
        self.assertAlmostEqual(bh, 0.5)

    def test_parse_yolo_txt_handles_empty_and_class_agnostic(self) -> None:
        boxes, labels, raw_cnt = parse_yolo_txt([], 640, 640)
        self.assertEqual((boxes, labels, raw_cnt), ([], [], 0))

        lines = [
            "0 0.5 0.5 0.2 0.2",
            "4 0.3 0.3 0.1 0.1",  # leaf_mold (novel)
            "2 0.5 0.5 0.001 0.001",  # degenerate <= 1px at 640 -> dropped
        ]
        boxes, labels, raw_cnt = parse_yolo_txt(lines, 640, 640)
        self.assertEqual(raw_cnt, 3)
        self.assertEqual(labels, [1, 5])
        self.assertEqual(len(boxes), 2)

        base_only = {0, 2}
        boxes_b, labels_b, _ = parse_yolo_txt(
            lines, 640, 640, allowed_classes=base_only, class_agnostic=True
        )
        self.assertEqual(labels_b, [1])
        self.assertEqual(len(boxes_b), 1)


class TestStudentStrideSelection(unittest.TestCase):
    def test_select_stride_indices_for_all_backbones(self) -> None:
        self.assertEqual(
            select_stride_indices_from_reductions([2, 4, 8, 16, 32]), (2, 3, 4)
        )
        # Pick last feature stage matching each stride when multiple exist
        self.assertEqual(
            select_stride_indices_from_reductions([2, 4, 8, 8, 16, 32]), (3, 4, 5)
        )

    def test_missing_stride_raises(self) -> None:
        with self.assertRaises(ValueError):
            select_stride_indices_from_reductions([2, 4, 8, 16])


class TestFreezeSplitAndManifests(unittest.TestCase):
    def test_parse_and_sanitize_labels_clamping(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            lbl = Path(tmp) / "sample.txt"
            lbl.write_text(
                "0 0.0 0.5 0.2 0.2\n"  # extends left of 0 -> clamped
                "6 0.5 0.5 0.001 0.5\n"  # too narrow <= 0.002 -> dropped
                "5 0.5 0.5 0.4 0.4\n",
                encoding="utf-8",
            )
            mapped = parse_and_sanitize_labels(lbl, class_map={0: 0, 5: 8})
            self.assertEqual(len(mapped), 2)
            self.assertEqual(mapped[0][0], 0)
            self.assertEqual(mapped[1][0], 8)
            self.assertAlmostEqual(mapped[0][3], 0.1, places=5)

    def test_manifest_roundtrip_and_count_verification(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            p = Path(tmp) / "train.txt"
            records = [
                {
                    "sample_id": "yusuftr_000001",
                    "md5": "abc",
                    "source": "yusuf_tomato",
                    "rel_path": "a.jpg",
                    "is_field": False,
                    "is_neg": False,
                    "boxes": [[0, 0.5, 0.5, 0.2, 0.2]],
                },
                {
                    "sample_id": "faruktr_up1_000002",
                    "md5": "def",
                    "source": "farukalam",
                    "rel_path": "b.jpg",
                    "is_field": True,
                    "is_neg": False,
                    "boxes": [[1, 0.4, 0.4, 0.3, 0.3]],
                },
                {
                    "sample_id": "faruktr_up2_000003",
                    "md5": "def",
                    "source": "farukalam",
                    "rel_path": "b.jpg",
                    "is_field": True,
                    "is_neg": False,
                    "boxes": [[1, 0.4, 0.4, 0.3, 0.3]],
                },
                {
                    "sample_id": "negtr_000004",
                    "md5": "ghi",
                    "source": "plantdoc",
                    "rel_path": "c.jpg",
                    "is_field": False,
                    "is_neg": True,
                    "boxes": [],
                },
            ]
            write_manifest(p, records)
            loaded = read_manifest(p)
            self.assertEqual(loaded, records)

            summary = summarize_manifest_records({"train": loaded, "val": [], "test": []})
            self.assertEqual(summary["train_unique"], 3)
            self.assertEqual(summary["train_effective"], 4)
            self.assertEqual(summary["neg_train"], 1)

            self.assertEqual(
                verify_manifest_counts(summary, {"train_unique": 3, "train_effective": 4}),
                [],
            )
            mismatches = verify_manifest_counts(summary, {"train_unique": 99})
            self.assertEqual(len(mismatches), 1)


class TestPrototypeBank(unittest.TestCase):
    def test_add_classify_immutability_and_versioned_switch(self) -> None:
        bank = PrototypeBank(model_id="ghostnet100_e6", model_version="1.0.0")
        bank.add_class("healthy", [[1.0, 0.0, 0.0], [1.0, 0.0, 0.0]], crops=[{"path": "h.jpg"}])
        healthy_before = list(bank.entries["healthy"]["prototype"])

        bank.add_class("leaf_mold", [[0.0, 1.0, 0.0], [0.0, 0.8, 0.2]])
        self.assertEqual(bank.entries["healthy"]["prototype"], healthy_before)

        cls_pred, sim = bank.classify([0.99, 0.01, 0.0], unknown_thr=0.7)
        self.assertEqual(cls_pred, "healthy")
        self.assertGreater(sim, 0.9)

        unk_pred, unk_sim = bank.classify([0.0, 0.0, 1.0], unknown_thr=0.7)
        self.assertEqual(unk_pred, "unknown")
        self.assertLess(unk_sim, 0.7)

        recapture = bank.switch_model("resnet18_e6", "2.0.0")
        self.assertEqual(recapture, ["leaf_mold"])
        self.assertFalse(bank.entries["healthy"]["needs_recapture"])
        self.assertTrue(bank.entries["leaf_mold"]["needs_recapture"])

        with tempfile.TemporaryDirectory() as tmp:
            jpath = Path(tmp) / "bank.json"
            bank.save_json(jpath)
            loaded = PrototypeBank.load_json(jpath)
            self.assertEqual(loaded.model_id, "resnet18_e6")
            self.assertEqual(loaded.model_version, "2.0.0")
            self.assertEqual(loaded.entries["healthy"]["prototype"], healthy_before)


class TestEvaluationAndStats(unittest.TestCase):
    def test_fpr_retention_and_ultralytics_parity(self) -> None:
        scores = [0.1, 0.2, 0.4, 0.7, 0.9]
        self.assertAlmostEqual(compute_fpr(scores, 0.35), 0.6)
        self.assertAlmostEqual(compute_fpr(scores, 0.65), 0.4)
        self.assertEqual(compute_fpr([], 0.5), 0.0)

        self.assertAlmostEqual(compute_retention(0.75, 0.80), 0.9375)
        ok, diff = check_ultralytics_parity(0.942, 0.947, tol=0.01)
        self.assertTrue(ok)
        self.assertAlmostEqual(diff, 0.005)
        bad_ok, _ = check_ultralytics_parity(0.900, 0.947, tol=0.01)
        self.assertFalse(bad_ok)

    def test_stats_auroc_and_csv_aggregation(self) -> None:
        mu, sd = mean_std([1.0, 2.0, 3.0])
        self.assertAlmostEqual(mu, 2.0)
        self.assertAlmostEqual(sd, 1.0)
        self.assertAlmostEqual(retention_per_ms(0.9, 10.0), 0.09)

        t_stat = paired_ttest_stat([0.85, 0.87, 0.89], [0.75, 0.76, 0.77])
        self.assertAlmostEqual(t_stat, 19.05255888, places=4)
        p_val = paired_bootstrap_pvalue([0.85, 0.87, 0.89], [0.75, 0.76, 0.77], n_resamples=1000)
        self.assertLess(p_val, 0.05)

        self.assertAlmostEqual(compute_auroc([0.9, 0.8, 0.2, 0.1], [1, 1, 0, 0]), 1.0)
        self.assertAlmostEqual(l2_normalize([3.0, 4.0])[0], 0.6)
        self.assertAlmostEqual(cosine_similarity([1.0, 0.0], [0.0, 1.0]), 0.0)

        with tempfile.TemporaryDirectory() as tmp:
            rdir = Path(tmp)
            append_csv_row(
                rdir / "phase1_baselines.csv",
                ["model_id", "map50_95"],
                {"model_id": "teacher_yolo26s", "map50_95": 0.90},
            )
            append_csv_row(
                rdir / "phase1_baselines.csv",
                ["model_id", "map50_95"],
                {"model_id": "comparator_yolo26n", "map50_95": 0.85},
            )
            for seed, m95 in enumerate([0.80, 0.81, 0.82]):
                append_csv_row(
                    rdir / "E4_ghostnet_100.csv",
                    ["exp", "backbone", "seed", "best_val_map50", "best_val_map50_95"],
                    {
                        "exp": "E4",
                        "backbone": "ghostnet_100",
                        "seed": seed,
                        "best_val_map50": 0.90,
                        "best_val_map50_95": m95,
                    },
                )
            self.assertTrue(
                is_run_completed(
                    rdir / "E4_ghostnet_100.csv",
                    {"exp": "E4", "backbone": "ghostnet_100", "seed": 2},
                )
            )
            agg = aggregate_experiment_csvs(rdir)
            self.assertEqual(len(agg["rows"]), 1)
            self.assertAlmostEqual(agg["rows"][0]["map50_95_mean"], 0.81, places=4)
            self.assertAlmostEqual(agg["rows"][0]["ret_teacher"], 0.9, places=4)


if __name__ == "__main__":
    unittest.main()
