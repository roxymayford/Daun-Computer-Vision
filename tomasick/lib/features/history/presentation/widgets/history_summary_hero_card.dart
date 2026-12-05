import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../../app/l10n/app_localizations.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/overlapping_card_motion.dart';
import '../../domain/scan_record.dart';

/// Botanical dark Bento hero card with dual-segment healthy vs attention ring
/// (`DESIGN.md` §4-5).
class HistorySummaryHeroCard extends StatelessWidget {
  /// Creates a [HistorySummaryHeroCard].
  const HistorySummaryHeroCard({
    super.key,
    required this.stats,
    required this.l10n,
    this.storageLabel,
  });

  /// Aggregated scan counts across all saved entries.
  final HistoryStats stats;

  /// Localized strings.
  final AppLocalizations l10n;

  /// Optional formatted storage size string rendered inside a compact pill.
  final String? storageLabel;

  @override
  Widget build(BuildContext context) {
    final int percent = (stats.healthyRatio * 100).round().clamp(0, 100);

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: AppColors.bentoDarkSurface,
        borderRadius: BorderRadius.circular(AppSpacing.radiusCard),
        border: Border.all(color: AppColors.bentoDarkBorder),
        boxShadow: const <BoxShadow>[
          BoxShadow(
            color: AppColors.cardShadow,
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppSpacing.radiusCard),
        child: Stack(
          children: <Widget>[
            const Positioned(
              right: AppSpacing.sm,
              bottom: 0,
              child: BentoHeroDecorBars(),
            ),
            Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: <Widget>[
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: <Widget>[
                      Semantics(
                        label: l10n.historyHeroRingSemantic(percent),
                        child: ExcludeSemantics(
                          child: SizedBox(
                            width: 62,
                            height: 62,
                            child: CustomPaint(
                              painter: _DualSegmentRingPainter(
                                healthyRatio: stats.healthyRatio,
                                hasAttention: stats.needsAttentionCount > 0,
                              ),
                              child: Center(
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Text(
                                    '$percent%',
                                    style: AppTextStyles.body.copyWith(
                                      color: AppColors.bentoDarkOnSurface,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Text(
                          l10n.historyHeroTitleHealthy(
                            stats.healthyCount,
                            stats.totalScans,
                          ),
                          style: AppTextStyles.title.copyWith(
                            color: AppColors.bentoDarkOnSurface,
                          ),
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  if (storageLabel != null)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.md,
                        vertical: AppSpacing.xs + 2,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.bentoDarkSurfaceElevated,
                        borderRadius: BorderRadius.circular(
                          AppSpacing.radiusPill,
                        ),
                      ),
                      child: Row(
                        children: <Widget>[
                          const Icon(
                            Icons.sd_storage_outlined,
                            size: 14,
                            color: AppColors.primaryContainer,
                          ),
                          const SizedBox(width: AppSpacing.xs + 2),
                          Expanded(
                            child: Text(
                              storageLabel!,
                              style: AppTextStyles.caption.copyWith(
                                color: AppColors.bentoDarkOnSurfaceMuted,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    )
                  else
                    Text(
                      l10n.historyHeroSubtitle,
                      style: AppTextStyles.caption.copyWith(
                        color: AppColors.bentoDarkOnSurfaceMuted,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DualSegmentRingPainter extends CustomPainter {
  const _DualSegmentRingPainter({
    required this.healthyRatio,
    required this.hasAttention,
  });

  final double healthyRatio;
  final bool hasAttention;

  @override
  void paint(Canvas canvas, Size size) {
    const double strokeWidth = 8;
    final double clampedHealthy = healthyRatio.clamp(0.0, 1.0);
    final Offset center = Offset(size.width / 2, size.height / 2);
    final double radius = (math.min(size.width, size.height) - strokeWidth) / 2;
    final Rect rect = Rect.fromCircle(center: center, radius: radius);

    final Paint trackPaint = Paint()
      ..color = AppColors.bentoDarkSurfaceElevated
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;
    canvas.drawCircle(center, radius, trackPaint);

    final bool split = clampedHealthy > 0.0 && hasAttention;
    final double gapRad = split ? 0.18 : 0.0;

    if (clampedHealthy > 0) {
      final double sweep = math.max(
        0.04,
        2 * math.pi * clampedHealthy - gapRad,
      );
      final Paint healthyPaint = Paint()
        ..color = AppColors.primary
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round;
      canvas.drawArc(
        rect,
        -math.pi / 2 + gapRad / 2,
        sweep,
        false,
        healthyPaint,
      );
    }

    if (hasAttention && clampedHealthy < 1.0) {
      final double attentionRatio = 1.0 - clampedHealthy;
      final double sweep = math.max(
        0.04,
        2 * math.pi * attentionRatio - gapRad,
      );
      final double start =
          -math.pi / 2 + 2 * math.pi * clampedHealthy + gapRad / 2;
      final Paint attentionPaint = Paint()
        ..color = AppColors.tomato
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round;
      canvas.drawArc(rect, start, sweep, false, attentionPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _DualSegmentRingPainter oldDelegate) =>
      oldDelegate.healthyRatio != healthyRatio ||
      oldDelegate.hasAttention != hasAttention;
}
