import 'package:material_ui/material_ui.dart';

import '../../../../app/l10n/app_localizations.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';

/// Opens a zoomable fullscreen dialog for bundled About images (`SCR-11`).
Future<void> showAboutImagePreviewDialog({
  required BuildContext context,
  required String assetPath,
  required String title,
  required String closeTooltip,
}) {
  return showDialog<void>(
    context: context,
    builder: (BuildContext dialogContext) {
      return Dialog(
        backgroundColor: AppColors.surface,
        insetPadding: const EdgeInsets.all(AppSpacing.lg),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSpacing.radiusCard),
        ),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Expanded(
                    child: Text(
                      title,
                      style: AppTextStyles.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  IconButton(
                    key: const Key('about-image-preview-close'),
                    onPressed: () => Navigator.of(dialogContext).pop(),
                    tooltip: closeTooltip,
                    constraints: const BoxConstraints(
                      minWidth: AppSpacing.minTouchTarget,
                      minHeight: AppSpacing.minTouchTarget,
                    ),
                    icon: const Icon(Icons.close_rounded, color: AppColors.ink),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight: MediaQuery.sizeOf(dialogContext).height * 0.78,
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(
                    AppSpacing.radiusSmallCard,
                  ),
                  child: InteractiveViewer(
                    minScale: 1.0,
                    maxScale: 4.0,
                    child: Image.asset(
                      assetPath,
                      fit: BoxFit.contain,
                      errorBuilder: (_, _, _) => const SizedBox(
                        height: 160,
                        child: Center(
                          child: Icon(
                            Icons.broken_image_outlined,
                            color: AppColors.inkMuted,
                            size: 32,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}

/// Visual and numerical evidence of dataset EDA, model evaluation plots, and
/// training/export hyperparameters for `SCR-11`.
class AboutEdaHyperparamsSection extends StatelessWidget {
  /// Creates an [AboutEdaHyperparamsSection].
  const AboutEdaHyperparamsSection({super.key});

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        _EvidenceCard(
          title: l10n.aboutEdaSectionTitle,
          badge: 'E4_merged_n_640',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              _SubHeading(text: l10n.aboutEdaPlotsHeading),
              const SizedBox(height: AppSpacing.sm),
              for (int i = 0; i < _edaPlots.length; i++) ...<Widget>[
                if (i > 0) const SizedBox(height: AppSpacing.md),
                _PlotEvidenceTile(plot: _edaPlots[i], l10n: l10n),
              ],
              const SizedBox(height: AppSpacing.lg),
              const Divider(height: 1, color: AppColors.divider),
              const SizedBox(height: AppSpacing.lg),
              _SubHeading(text: l10n.aboutEdaSplitHeading),
              const SizedBox(height: AppSpacing.sm),
              for (final _KeyValueRow row in _splitRows)
                _DataLine(label: row.label, value: row.value),
              const SizedBox(height: AppSpacing.lg),
              const Divider(height: 1, color: AppColors.divider),
              const SizedBox(height: AppSpacing.lg),
              _SubHeading(text: l10n.aboutEdaSourceHeading),
              const SizedBox(height: AppSpacing.sm),
              for (final _KeyValueRow row in _sourceRows)
                _DataLine(label: row.label, value: row.value),
              const SizedBox(height: AppSpacing.lg),
              const Divider(height: 1, color: AppColors.divider),
              const SizedBox(height: AppSpacing.lg),
              _SubHeading(text: l10n.aboutEdaClassHeading),
              const SizedBox(height: AppSpacing.xs),
              Text(
                '23.538 / 3.330 / 525 · rasio 4,60x',
                style: AppTextStyles.caption,
              ),
              const SizedBox(height: AppSpacing.sm),
              for (final _ClassCount row in _classDistribution)
                _ClassCountBarRow(item: row),
              const SizedBox(height: AppSpacing.lg),
              const Divider(height: 1, color: AppColors.divider),
              const SizedBox(height: AppSpacing.lg),
              _SubHeading(text: l10n.aboutEdaMetricsHeading),
              const SizedBox(height: AppSpacing.sm),
              for (final _KeyValueRow row in _metricRows)
                _DataLine(label: row.label, value: row.value),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.cardGap),
        _EvidenceCard(
          key: const Key('about-kd-evidence-card'),
          title: l10n.aboutKdSectionTitle,
          badge: 'YOLO26s -> FCOS',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              _SubHeading(text: l10n.aboutKdBaselinesHeading),
              const SizedBox(height: AppSpacing.sm),
              for (final _KeyValueRow row in _kdBaselineRows)
                _DataLine(label: row.label, value: row.value),
              const SizedBox(height: AppSpacing.lg),
              const Divider(height: 1, color: AppColors.divider),
              const SizedBox(height: AppSpacing.lg),
              _SubHeading(text: l10n.aboutKdAblationHeading),
              const SizedBox(height: AppSpacing.sm),
              for (final _KdMetricItem row in _kdGhostnetAblation)
                _KdMetricBarRow(item: row, bestLabel: l10n.aboutKdBestBadge),
              const SizedBox(height: AppSpacing.lg),
              const Divider(height: 1, color: AppColors.divider),
              const SizedBox(height: AppSpacing.lg),
              _SubHeading(text: l10n.aboutKdBackboneHeading),
              const SizedBox(height: AppSpacing.sm),
              for (final _KdMetricItem row in _kdBackboneComparison)
                _KdMetricBarRow(item: row, bestLabel: l10n.aboutKdBestBadge),
              const SizedBox(height: AppSpacing.lg),
              const Divider(height: 1, color: AppColors.divider),
              const SizedBox(height: AppSpacing.lg),
              _SubHeading(text: l10n.aboutKdFieldHeading),
              const SizedBox(height: AppSpacing.sm),
              for (final _KeyValueRow row in _kdFieldRows)
                _DataLine(label: row.label, value: row.value),
              const SizedBox(height: AppSpacing.lg),
              const Divider(height: 1, color: AppColors.divider),
              const SizedBox(height: AppSpacing.lg),
              _SubHeading(text: l10n.aboutKdAdaptiveHeading),
              const SizedBox(height: AppSpacing.sm),
              for (final _KeyValueRow row in _kdAdaptiveRows)
                _DataLine(label: row.label, value: row.value),
              const SizedBox(height: AppSpacing.lg),
              const Divider(height: 1, color: AppColors.divider),
              const SizedBox(height: AppSpacing.lg),
              _SubHeading(text: l10n.aboutKdHyperparamsHeading),
              const SizedBox(height: AppSpacing.sm),
              _ParamWrap(items: _kdHyperparams),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.cardGap),
        _EvidenceCard(
          title: l10n.aboutHyperparamsSectionTitle,
          badge: 'args.yaml',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              _SubHeading(text: l10n.aboutHyperparamsTrainingHeading),
              const SizedBox(height: AppSpacing.sm),
              _ParamWrap(items: _trainingParams),
              const SizedBox(height: AppSpacing.lg),
              const Divider(height: 1, color: AppColors.divider),
              const SizedBox(height: AppSpacing.lg),
              _SubHeading(text: l10n.aboutHyperparamsAugmentHeading),
              const SizedBox(height: AppSpacing.sm),
              _ParamWrap(items: _augmentationParams),
              const SizedBox(height: AppSpacing.lg),
              const Divider(height: 1, color: AppColors.divider),
              const SizedBox(height: AppSpacing.lg),
              _SubHeading(text: l10n.aboutHyperparamsExportHeading),
              const SizedBox(height: AppSpacing.sm),
              for (final _KeyValueRow row in _exportParams)
                _DataLine(label: row.label, value: row.value),
            ],
          ),
        ),
      ],
    );
  }
}

class _EvidenceCard extends StatelessWidget {
  const _EvidenceCard({
    super.key,
    required this.title,
    required this.badge,
    required this.child,
  });

  final String title;
  final String badge;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.xl),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppSpacing.radiusCard),
        boxShadow: const <BoxShadow>[
          BoxShadow(
            color: AppColors.cardShadow,
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.xs,
            crossAxisAlignment: WrapCrossAlignment.center,
            alignment: WrapAlignment.spaceBetween,
            children: <Widget>[
              Text(title, style: AppTextStyles.title),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.sm,
                  vertical: AppSpacing.xs,
                ),
                decoration: BoxDecoration(
                  color: AppColors.primaryContainer,
                  borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
                ),
                child: Text(
                  badge,
                  style: AppTextStyles.caption.copyWith(
                    color: AppColors.onPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          child,
        ],
      ),
    );
  }
}

class _SubHeading extends StatelessWidget {
  const _SubHeading({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w700),
    );
  }
}

class _PlotEvidenceTile extends StatelessWidget {
  const _PlotEvidenceTile({required this.plot, required this.l10n});

  final _EdaPlot plot;
  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: l10n.aboutEdaZoomSemantic(plot.title),
      child: Material(
        color: AppColors.surfaceMuted,
        borderRadius: BorderRadius.circular(AppSpacing.radiusSmallCard),
        child: InkWell(
          key: Key('about-eda-plot-${plot.id}'),
          onTap: () => showAboutImagePreviewDialog(
            context: context,
            assetPath: plot.assetPath,
            title: plot.title,
            closeTooltip: l10n.aboutEdaCloseZoomSemantic,
          ),
          borderRadius: BorderRadius.circular(AppSpacing.radiusSmallCard),
          child: Container(
            padding: const EdgeInsets.all(AppSpacing.sm),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppSpacing.radiusSmallCard),
              border: Border.all(color: AppColors.divider),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Expanded(
                      child: Text(
                        plot.title,
                        style: AppTextStyles.caption.copyWith(
                          color: AppColors.ink,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    const Icon(
                      Icons.zoom_in_rounded,
                      size: 18,
                      color: AppColors.inkMuted,
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                ClipRRect(
                  borderRadius: BorderRadius.circular(AppSpacing.radiusBox),
                  child: AspectRatio(
                    aspectRatio: plot.aspectRatio,
                    child: Image.asset(
                      plot.assetPath,
                      fit: BoxFit.contain,
                      errorBuilder: (_, _, _) => const Center(
                        child: Icon(
                          Icons.insert_chart_outlined_rounded,
                          color: AppColors.inkMuted,
                          size: 28,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DataLine extends StatelessWidget {
  const _DataLine({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(label, style: AppTextStyles.caption),
          const SizedBox(height: 2),
          Text(
            value,
            style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}

class _KdMetricBarRow extends StatelessWidget {
  const _KdMetricBarRow({required this.item, required this.bestLabel});

  final _KdMetricItem item;
  final String bestLabel;

  @override
  Widget build(BuildContext context) {
    final double ratio = item.score.clamp(0.05, 1.0);

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  item.label,
                  style: AppTextStyles.body.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              if (item.isBest) ...<Widget>[
                const SizedBox(width: AppSpacing.sm),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.sm,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.primaryContainer,
                    borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
                  ),
                  child: Text(
                    bestLabel,
                    style: AppTextStyles.caption.copyWith(
                      color: AppColors.onPrimary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 2),
          Text(item.detail, style: AppTextStyles.caption),
          const SizedBox(height: AppSpacing.xs),
          Container(
            height: 6,
            decoration: BoxDecoration(
              color: AppColors.surfaceMuted,
              borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
            ),
            alignment: Alignment.centerLeft,
            child: FractionallySizedBox(
              widthFactor: ratio,
              child: Container(
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ClassCountBarRow extends StatelessWidget {
  const _ClassCountBarRow({required this.item});

  final _ClassCount item;

  @override
  Widget build(BuildContext context) {
    const int maxTrain = 4698;
    final double ratio = (item.train / maxTrain).clamp(0.05, 1.0);

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  '${item.index} ${item.classId}',
                  style: AppTextStyles.caption.copyWith(
                    color: AppColors.ink,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Text(item.summary, style: AppTextStyles.caption),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Container(
            height: 6,
            decoration: BoxDecoration(
              color: AppColors.surfaceMuted,
              borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
            ),
            alignment: Alignment.centerLeft,
            child: FractionallySizedBox(
              widthFactor: ratio,
              child: Container(
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ParamWrap extends StatelessWidget {
  const _ParamWrap({required this.items});

  final List<_KeyValueRow> items;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: AppSpacing.sm,
      runSpacing: AppSpacing.sm,
      children: <Widget>[
        for (final _KeyValueRow item in items)
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.sm,
              vertical: AppSpacing.xs,
            ),
            decoration: BoxDecoration(
              color: AppColors.surfaceMuted,
              borderRadius: BorderRadius.circular(AppSpacing.radiusBox),
              border: Border.all(color: AppColors.divider),
            ),
            child: Text(
              '${item.label}: ${item.value}',
              style: AppTextStyles.caption.copyWith(color: AppColors.ink),
            ),
          ),
      ],
    );
  }
}

class _EdaPlot {
  const _EdaPlot({
    required this.id,
    required this.title,
    required this.assetPath,
    required this.aspectRatio,
  });

  final String id;
  final String title;
  final String assetPath;
  final double aspectRatio;
}

class _KeyValueRow {
  const _KeyValueRow(this.label, this.value);

  final String label;
  final String value;
}

class _ClassCount {
  const _ClassCount(this.index, this.classId, this.train, this.summary);

  final int index;
  final String classId;
  final int train;
  final String summary;
}

class _KdMetricItem {
  const _KdMetricItem({
    required this.label,
    required this.detail,
    required this.score,
    this.isBest = false,
  });

  final String label;
  final String detail;
  final double score;
  final bool isBest;
}

const List<_EdaPlot> _edaPlots = <_EdaPlot>[
  _EdaPlot(
    id: 'results',
    title: 'Training & Val Curves · 60 epoch',
    assetPath: 'assets/images/ml/results.png',
    aspectRatio: 2.0,
  ),
  _EdaPlot(
    id: 'confusion',
    title: 'Confusion Matrix Normalized',
    assetPath: 'assets/images/ml/confusion_matrix_normalized.png',
    aspectRatio: 1.33,
  ),
  _EdaPlot(
    id: 'pr',
    title: 'PR Curve · mAP50 0.944',
    assetPath: 'assets/images/ml/pr_curve.png',
    aspectRatio: 1.5,
  ),
  _EdaPlot(
    id: 'f1',
    title: 'F1-Confidence · 0.93 @ 0.513',
    assetPath: 'assets/images/ml/f1_curve.png',
    aspectRatio: 1.5,
  ),
];

const List<_KeyValueRow> _splitRows = <_KeyValueRow>[
  _KeyValueRow('train', '14.237 (16.541 eff) · field 3.456 · neg 800'),
  _KeyValueRow('val', '3.144 · field 176 · neg 150'),
  _KeyValueRow('test', '555 · field 43 · neg 120'),
  _KeyValueRow('total', '17.936 unik · field 3.675 · neg 1.070'),
];

const List<_KeyValueRow> _sourceRows = <_KeyValueRow>[
  _KeyValueRow('yusuf_tomato', '15.193 (12.152 / 2.737 / 304)'),
  _KeyValueRow('neg_plantdoc', '1.070 (800 / 150 / 120)'),
  _KeyValueRow('v4', '1.001 (701 / 200 / 100)'),
  _KeyValueRow('farukalam', '672 (584 / 57 / 31)'),
];

const List<_ClassCount> _classDistribution = <_ClassCount>[
  _ClassCount(0, 'bacterial_spot', 2446, '2.446 / 417 / 54'),
  _ClassCount(1, 'early_blight', 4698, '4.698 / 322 / 102'),
  _ClassCount(2, 'healthy', 2811, '2.811 / 385 / 53'),
  _ClassCount(3, 'late_blight', 3009, '3.009 / 424 / 65'),
  _ClassCount(4, 'leaf_mold', 1848, '1.848 / 234 / 39'),
  _ClassCount(5, 'mosaic_virus', 1022, '1.022 / 129 / 17'),
  _ClassCount(6, 'septoria_spot', 2539, '2.539 / 409 / 59'),
  _ClassCount(7, 'spotted_spider_mites', 1419, '1.419 / 322 / 44'),
  _ClassCount(8, 'target_spot', 1311, '1.311 / 284 / 41'),
  _ClassCount(9, 'yellow_leaf_curl', 2435, '2.435 / 404 / 51'),
];

const List<_KeyValueRow> _metricRows = <_KeyValueRow>[
  _KeyValueRow(
    'best.pt · merged_val',
    'mAP50 0.9467 · mAP50-95 0.8943 · P 0.9609 · R 0.8995',
  ),
  _KeyValueRow(
    'best.pt · merged_test',
    'mAP50 0.9580 · mAP50-95 0.8694 · P 0.9392 · R 0.9139',
  ),
  _KeyValueRow(
    'best.tflite w8a32 · merged_test',
    'mAP50 0.9526 · mAP50-95 0.7472 · P 0.9487 · R 0.8827',
  ),
  _KeyValueRow(
    'best.tflite w8a32 · v4_test',
    'mAP50 0.9995 · mAP50-95 0.7896 · P 0.9792 · R 0.9580',
  ),
  _KeyValueRow(
    'best.tflite w8a32 · field_test',
    'mAP50 0.5904 · mAP50-95 0.3393 · P 0.5267 · R 0.5518',
  ),
  _KeyValueRow(
    'Negatif FPR w8a32 (120)',
    '8,33% @0.35 (10/120) · 5,83% @0.65 (7/120)',
  ),
];

const List<_KeyValueRow> _trainingParams = <_KeyValueRow>[
  _KeyValueRow('run_name', 'E4_merged_n_640'),
  _KeyValueRow('task', 'detect'),
  _KeyValueRow('mode', 'train'),
  _KeyValueRow('model', 'yolo26n.pt'),
  _KeyValueRow('ultralytics', '8.4.227'),
  _KeyValueRow('data', '/tmp/merged_dataset/data.yaml'),
  _KeyValueRow('project', '/tmp/runs'),
  _KeyValueRow('imgsz', '640'),
  _KeyValueRow('epochs', '60'),
  _KeyValueRow('time', 'null'),
  _KeyValueRow('patience', '12'),
  _KeyValueRow('batch', '32'),
  _KeyValueRow('optimizer', 'auto'),
  _KeyValueRow('pretrained', 'true'),
  _KeyValueRow('exist_ok', 'true'),
  _KeyValueRow('verbose', 'true'),
  _KeyValueRow('amp', 'true'),
  _KeyValueRow('cos_lr', 'true'),
  _KeyValueRow('close_mosaic', '10'),
  _KeyValueRow('resume', 'false'),
  _KeyValueRow('cache', 'false'),
  _KeyValueRow('device', '0'),
  _KeyValueRow('workers', '4'),
  _KeyValueRow('seed', '0'),
  _KeyValueRow('deterministic', 'true'),
  _KeyValueRow('single_cls', 'false'),
  _KeyValueRow('rect', 'false'),
  _KeyValueRow('fraction', '1.0'),
  _KeyValueRow('profile', 'false'),
  _KeyValueRow('freeze', 'null'),
  _KeyValueRow('multi_scale', '0.0'),
  _KeyValueRow('compile', 'false'),
  _KeyValueRow('save', 'true'),
  _KeyValueRow('save_period', '-1'),
  _KeyValueRow('plots', 'true'),
  _KeyValueRow('nms', 'null'),
  _KeyValueRow('augment', 'false'),
  _KeyValueRow('agnostic_nms', 'false'),
];

const List<_KeyValueRow> _augmentationParams = <_KeyValueRow>[
  _KeyValueRow('hsv_h', '0.02'),
  _KeyValueRow('hsv_s', '0.7'),
  _KeyValueRow('hsv_v', '0.45'),
  _KeyValueRow('degrees', '15.0'),
  _KeyValueRow('translate', '0.12'),
  _KeyValueRow('scale', '0.55'),
  _KeyValueRow('shear', '0.0'),
  _KeyValueRow('perspective', '0.0'),
  _KeyValueRow('flipud', '0.15'),
  _KeyValueRow('fliplr', '0.5'),
  _KeyValueRow('bgr', '0.0'),
  _KeyValueRow('mosaic', '1.0'),
  _KeyValueRow('mixup', '0.1'),
  _KeyValueRow('cutmix', '0.0'),
  _KeyValueRow('erasing', '0.3'),
];

const List<_KeyValueRow> _exportParams = <_KeyValueRow>[
  _KeyValueRow('best.pt', '5,19 MB (5.443.845 B)'),
  _KeyValueRow(
    'onnx_e2e',
    'format=onnx, imgsz=640, simplify=True, nms=False (9,42 MB)',
  ),
  _KeyValueRow(
    'tflite_e2e_fp32',
    'format=litert, imgsz=640, nms=False (9,41 MB)',
  ),
  _KeyValueRow(
    'tflite_e2e_w8a32',
    'format=litert, quantize=w8a32, imgsz=640, nms=False (2,69 MB)',
  ),
];

const List<_KeyValueRow> _kdBaselineRows = <_KeyValueRow>[
  _KeyValueRow(
    'Teacher · YOLO26s (val)',
    'mAP50 0.9397 (Ultralytics 0.9519) · mAP50-95 0.7440 · FPR@0.65 3,33% · 9,96M · 19,37 MB',
  ),
  _KeyValueRow(
    'Pembanding · YOLO26n (val)',
    'mAP50 0.9275 (Ultralytics 0.9467) · mAP50-95 0.7534 · FPR@0.65 4,00% · 2,54M · 5,19 MB',
  ),
];

const List<_KdMetricItem> _kdGhostnetAblation = <_KdMetricItem>[
  _KdMetricItem(
    label: 'E1 · Tanpa KD',
    detail: 'Test mAP50 0.9531 · mAP50-95 0.8653 · FPR@0.65 0,83% · 38,1 ms',
    score: 0.9531,
  ),
  _KdMetricItem(
    label: 'E2 · Feature KD',
    detail: 'Test mAP50 0.9537 · mAP50-95 0.8641 · FPR@0.65 0,83% · 26,8 ms',
    score: 0.9537,
  ),
  _KdMetricItem(
    label: 'E3 · Logit KD',
    detail: 'Test mAP50 0.9624 · mAP50-95 0.8707 · FPR@0.65 0,83% · 34,7 ms',
    score: 0.9624,
    isBest: true,
  ),
  _KdMetricItem(
    label: 'E4 · Feature + Logit KD',
    detail: 'Test mAP50 0.9496 · mAP50-95 0.8573 · FPR@0.65 0,83% · 27,4 ms',
    score: 0.9496,
  ),
];

const List<_KdMetricItem> _kdBackboneComparison = <_KdMetricItem>[
  _KdMetricItem(
    label: 'MobileNetV3-Large (10,97M)',
    detail: 'E1 0.9525 -> E4 0.9474 · FPR@0.65 3,33% -> 1,67% · 25,6 ms',
    score: 0.9474,
  ),
  _KdMetricItem(
    label: 'ResNet-18 (19,12M)',
    detail: 'E1 0.9469 -> E4 0.9483 · FPR@0.65 3,33% -> 0,83% · 20,4 ms',
    score: 0.9483,
  ),
  _KdMetricItem(
    label: 'ResNet-50 (32,14M)',
    detail: 'E1 0.9503 -> E4 0.9425 · FPR@0.65 2,50% -> 1,67% · 28,1 ms',
    score: 0.9425,
  ),
];

const List<_KeyValueRow> _kdFieldRows = <_KeyValueRow>[
  _KeyValueRow('Teacher YOLO26s (zero-shot)', 'mAP50 0.6117 · mAP50-95 0.3347'),
  _KeyValueRow('GhostNet E1 (zero-shot)', 'mAP50 0.7316 · mAP50-95 0.4563'),
  _KeyValueRow('GhostNet KD E4 (zero-shot)', 'mAP50 0.7074 · mAP50-95 0.4343'),
  _KeyValueRow('GhostNet KD E4 (20-shot)', 'mAP50 0.6513 · mAP50-95 0.4192'),
];

const List<_KeyValueRow> _kdAdaptiveRows = <_KeyValueRow>[
  _KeyValueRow(
    'Lokalisasi class-agnostic (val)',
    'mAP50 0.9713 · mAP50-95 0.8773',
  ),
  _KeyValueRow(
    'Deteksi kelas asing (unknown)',
    'AUROC 0.9641 · ambang tau 0.9000',
  ),
  _KeyValueRow(
    'Tambah 3 kelas novel (test)',
    '1-shot 9,68% · 5-shot 24,19% · 10-shot 29,84% · base 66,08% -> 59,10%',
  ),
  _KeyValueRow(
    'Ekspor LiteRT FP32 (50 uji)',
    '37,19 MB · selisih maks cls 7.2e-5 · box 2.8e-5 · cosine 1.0000',
  ),
];

const List<_KeyValueRow> _kdHyperparams = <_KeyValueRow>[
  _KeyValueRow('teacher', 'yolo26s'),
  _KeyValueRow('head', 'fcos_fpn256'),
  _KeyValueRow('imgsz', '640'),
  _KeyValueRow('batch', '8'),
  _KeyValueRow('optimizer', 'sgd'),
  _KeyValueRow('lr', '0.01'),
  _KeyValueRow('lambda_feat', '1.0'),
  _KeyValueRow('lambda_logit', '1.0'),
  _KeyValueRow('temperature', '2.0'),
  _KeyValueRow('embed_dim', '128'),
  _KeyValueRow('cosine_scale', '16.0'),
  _KeyValueRow('e5_pseudo', 'skipped'),
];
