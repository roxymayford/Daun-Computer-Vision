"""Phase 5: Cross-architecture tables, retention/ms, significance tests, and figures."""

from __future__ import annotations

import argparse
import glob
import math
import random
from pathlib import Path
from typing import Any, Dict, List, Optional, Sequence, Tuple

from .evaluate import compute_retention
from .utils import KD_ROOT, ensure_dir, load_config, read_csv_rows


def mean_std(values: Sequence[float]) -> Tuple[float, float]:
    if not values:
        return 0.0, 0.0
    n = float(len(values))
    mu = sum(float(v) for v in values) / n
    if len(values) == 1:
        return mu, 0.0
    var = sum((float(v) - mu) ** 2 for v in values) / float(len(values) - 1)
    return mu, math.sqrt(var)


def retention_per_ms(retention: float, latency_ms: float) -> float:
    if latency_ms <= 0.0:
        return 0.0
    return float(retention) / float(latency_ms)


def paired_ttest_stat(a: Sequence[float], b: Sequence[float]) -> float:
    if len(a) != len(b) or len(a) < 2:
        return 0.0
    diffs = [float(x) - float(y) for x, y in zip(a, b)]
    mu, sd = mean_std(diffs)
    if sd <= 0.0:
        return 0.0 if mu == 0.0 else math.copysign(math.inf, mu)
    return mu / (sd / math.sqrt(float(len(diffs))))


def paired_bootstrap_pvalue(
    a: Sequence[float],
    b: Sequence[float],
    n_resamples: int = 10000,
    seed: int = 0,
) -> float:
    """Two-sided paired bootstrap p-value testing H0: mean(a - b) == 0."""
    if len(a) != len(b) or not a:
        return 1.0
    diffs = [float(x) - float(y) for x, y in zip(a, b)]
    obs_mean = sum(diffs) / float(len(diffs))
    if obs_mean == 0.0:
        return 1.0
    centered = [d - obs_mean for d in diffs]
    rng = random.Random(seed)
    n = len(centered)
    extreme = 0
    for _ in range(n_resamples):
        sample_mean = sum(centered[rng.randrange(n)] for _ in range(n)) / float(n)
        if abs(sample_mean) >= abs(obs_mean):
            extreme += 1
    return extreme / float(n_resamples)


def aggregate_experiment_csvs(results_dir: str | Path | None = None) -> Dict[str, Any]:
    rdir = Path(results_dir) if results_dir else (KD_ROOT / "results")
    baselines = read_csv_rows(rdir / "phase1_baselines.csv")
    teacher_m95 = 0.0
    comp_m95 = 0.0
    for row in baselines:
        if row.get("model_id") == "teacher_yolo26s":
            teacher_m95 = float(row.get("map50_95") or 0.0)
        elif row.get("model_id") == "comparator_yolo26n":
            comp_m95 = float(row.get("map50_95") or 0.0)

    exp_rows: List[Dict[str, Any]] = []
    for path in sorted(glob.glob(str(rdir / "E[1-4]_*.csv"))):
        rows = read_csv_rows(path)
        if not rows:
            continue
        m50s = [float(r["best_val_map50"]) for r in rows if r.get("best_val_map50")]
        m95s = [float(r["best_val_map50_95"]) for r in rows if r.get("best_val_map50_95")]
        mu50, sd50 = mean_std(m50s)
        mu95, sd95 = mean_std(m95s)
        exp_rows.append(
            {
                "exp": rows[0]["exp"],
                "backbone": rows[0]["backbone"],
                "n_seeds": len(rows),
                "map50_mean": round(mu50, 4),
                "map50_std": round(sd50, 4),
                "map50_95_mean": round(mu95, 4),
                "map50_95_std": round(sd95, 4),
                "ret_teacher": round(compute_retention(mu95, teacher_m95), 4),
                "ret_yolo26n": round(compute_retention(mu95, comp_m95), 4),
                "raw_m95": m95s,
            }
        )

    lines = [
        "# Ringkasan Agregat Hasil (`ml/kd/results/`)",
        "",
        f"- Acuan Teacher YOLO26s `mAP50:95`: `{teacher_m95:.4f}`",
        f"- Acuan Pembanding YOLO26n `mAP50:95`: `{comp_m95:.4f}`",
        "",
        "| Exp | Backbone | Seeds | mAP@0.5 (mean±std) | mAP@0.5:0.95 (mean±std) | Retention vs Teacher | Retention vs YOLO26n |",
        "|---|---|---:|---:|---:|---:|---:|",
    ]
    for r in exp_rows:
        lines.append(
            f"| {r['exp']} | {r['backbone']} | {r['n_seeds']} | "
            f"{r['map50_mean']:.4f} ± {r['map50_std']:.4f} | "
            f"{r['map50_95_mean']:.4f} ± {r['map50_95_std']:.4f} | "
            f"{r['ret_teacher']:.4f} | {r['ret_yolo26n']:.4f} |"
        )
    out_md = rdir / "summary_tables.md"
    out_md.write_text("\n".join(lines) + "\n", encoding="utf-8")
    return {"teacher_m95": teacher_m95, "comp_m95": comp_m95, "rows": exp_rows, "summary_md": str(out_md)}


def generate_figures(results_dir: str | Path | None = None, figures_dir: str | Path | None = None) -> List[Path]:
    import matplotlib.pyplot as plt

    rdir = Path(results_dir) if results_dir else (KD_ROOT / "results")
    fdir = ensure_dir(Path(figures_dir) if figures_dir else (KD_ROOT / "figures"))
    agg = aggregate_experiment_csvs(rdir)
    saved: List[Path] = []

    if agg["rows"]:
        labels = [f"{r['exp']}\n{r['backbone']}" for r in agg["rows"]]
        vals = [r["ret_teacher"] for r in agg["rows"]]
        fig, ax = plt.subplots(figsize=(10, 4.5))
        ax.bar(range(len(labels)), vals)
        ax.set_xticks(range(len(labels)))
        ax.set_xticklabels(labels, rotation=25, ha="right", fontsize=8)
        ax.set_ylabel("Retention vs Teacher (mAP50:95)")
        ax.set_title("Student Retention Across Experiments & Backbones")
        fig.tight_layout()
        p = fdir / "retention_bar.png"
        fig.savefig(p, dpi=150)
        plt.close(fig)
        saved.append(p)

    # Training curves
    hist_files = sorted(glob.glob(str(rdir / "*_history.csv")))
    if hist_files:
        fig, ax = plt.subplots(figsize=(8, 4.5))
        for hf in hist_files[:8]:
            rows = read_csv_rows(hf)
            pairs = [
                (int(r["epoch"]), float(r["val_map50_95"]))
                for r in rows
                if r.get("epoch") and r.get("val_map50_95")
            ]
            if pairs:
                epochs = [p[0] for p in pairs]
                m95 = [p[1] for p in pairs]
                ax.plot(epochs, m95, label=Path(hf).stem.replace("_history", ""))
        ax.set_xlabel("Epoch")
        ax.set_ylabel("Val mAP@0.5:0.95")
        ax.set_title("Validation mAP Curves")
        ax.legend(fontsize=7)
        fig.tight_layout()
        p = fdir / "training_curves.png"
        fig.savefig(p, dpi=150)
        plt.close(fig)
        saved.append(p)

    return saved


def main(argv: Optional[Sequence[str]] = None) -> None:
    parser = argparse.ArgumentParser(description="Analyze KD results and generate Phase 5 figures.")
    parser.add_argument("--config", default=None)
    parser.add_argument("--no-plots", action="store_true")
    args = parser.parse_args(argv)

    _ = load_config(args.config)
    agg = aggregate_experiment_csvs()
    print(f"Wrote summary table: {agg['summary_md']}")
    if not args.no_plots:
        figs = generate_figures()
        print(f"Generated {len(figs)} figures in {KD_ROOT / 'figures'}")


if __name__ == "__main__":
    main()
