import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../../app/l10n/app_localizations.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../domain/scan_record.dart';

/// Lime summary hero card with circular healthy proportion ring (`DESIGN.md` §4–5).
class HistorySummaryHeroCard extends StatelessWidget {
  /// Creates a [HistorySummaryHeroCard].
  const HistorySummaryHeroCard({
    super.key,
    required this.stats,
    required this.l10n,
  });

  /// Aggregated scan counts across all saved entries.
  final HistoryStats stats;

  /// Localized strings.
  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context) {
    final int percent = (stats.healthyRatio * 100).round().clamp(0, 100);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.xl),
      decoration: BoxDecoration(
        color: AppColors.primaryContainer,
        borderRadius: BorderRadius.circular(AppSpacing.radiusCard),
        boxShadow: const <BoxShadow>[
          BoxShadow(
            color: AppColors.cardShadow,
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  l10n.historyHeroTitleHealthy(
                    stats.healthyCount,
                    stats.totalScans,
                  ),
                  style: AppTextStyles.h2.copyWith(color: AppColors.onPrimary),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  l10n.historyHeroSubtitle,
                  style: AppTextStyles.body.copyWith(
                    color: AppColors.onPrimary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.lg),
          Semantics(
            label: l10n.historyHeroRingSemantic(percent),
            child: ExcludeSemantics(
              child: SizedBox(
                width: 80,
                height: 80,
                child: CustomPaint(
                  painter: _ProgressRingPainter(ratio: stats.healthyRatio),
                  child: Center(
                    child: Text(
                      '$percent%',
                      style: AppTextStyles.title.copyWith(
                        color: AppColors.onPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ProgressRingPainter extends CustomPainter {
  const _ProgressRingPainter({required this.ratio});

  final double ratio;

  @override
  void paint(Canvas canvas, Size size) {
    const double strokeWidth = 8;
    final double clamped = ratio.clamp(0.0, 1.0);
    final Offset center = Offset(size.width / 2, size.height / 2);
    final double radius = (math.min(size.width, size.height) - strokeWidth) / 2;
    final Rect rect = Rect.fromCircle(center: center, radius: radius);

    final Paint trackPaint = Paint()
      ..color = AppColors.onPrimary.withValues(alpha: 0.14)
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;
    canvas.drawCircle(center, radius, trackPaint);

    if (clamped > 0) {
      final Paint arcPaint = Paint()
        ..color = AppColors.onPrimary
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round;
      canvas.drawArc(
        rect,
        -math.pi / 2,
        2 * math.pi * clamped,
        false,
        arcPaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _ProgressRingPainter oldDelegate) =>
      oldDelegate.ratio != ratio;
}
