import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/l10n/app_localizations.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../domain/dashboard_summary.dart';

/// Section 1: Lime hero summary card with `fl_chart` donut (`FR-25`, `DESIGN.md`).
class HealthSummaryCard extends StatelessWidget {
  /// Creates a [HealthSummaryCard].
  const HealthSummaryCard({super.key, required this.summary});

  /// Aggregated scan summary in the active filter scope.
  final DashboardSummary summary;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final int percent = (summary.healthyRatio * 100).round().clamp(0, 100);
    final bool disableAnimations = MediaQuery.disableAnimationsOf(context);

    final List<PieChartSectionData> sections = <PieChartSectionData>[
      if (summary.healthy > 0)
        PieChartSectionData(
          value: summary.healthy.toDouble(),
          color: AppColors.onPrimary,
          radius: 10,
          showTitle: false,
        ),
      if (summary.sick > 0)
        PieChartSectionData(
          value: summary.sick.toDouble(),
          color: AppColors.tomato,
          radius: 10,
          showTitle: false,
        ),
      if (summary.total == 0)
        PieChartSectionData(
          value: 1,
          color: AppColors.onPrimary.withValues(alpha: 0.16),
          radius: 10,
          showTitle: false,
        ),
    ];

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
        crossAxisAlignment: CrossAxisAlignment.center,
        children: <Widget>[
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  l10n.dashboardHealthTitle,
                  style: AppTextStyles.caption.copyWith(
                    color: AppColors.onPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  l10n.dashboardHealthTotalLabel(summary.total),
                  style: AppTextStyles.h2.copyWith(color: AppColors.onPrimary),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  l10n.dashboardHealthSummary(
                    summary.healthy,
                    summary.sick,
                    summary.total,
                  ),
                  style: AppTextStyles.body.copyWith(
                    color: AppColors.onPrimary,
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                Wrap(
                  spacing: AppSpacing.md,
                  runSpacing: AppSpacing.xs,
                  children: <Widget>[
                    _DonutLegend(
                      color: AppColors.onPrimary,
                      label:
                          '${l10n.dashboardHealthHealthyLabel}: ${summary.healthy}',
                    ),
                    _DonutLegend(
                      color: AppColors.tomato,
                      label:
                          '${l10n.dashboardHealthSickLabel}: ${summary.sick}',
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.lg),
          Semantics(
            label: l10n.dashboardHealthDonutSemantic(percent),
            child: ExcludeSemantics(
              child: SizedBox(
                width: 84,
                height: 84,
                child: Stack(
                  alignment: Alignment.center,
                  children: <Widget>[
                    PieChart(
                      PieChartData(
                        startDegreeOffset: -90,
                        sectionsSpace: summary.healthy > 0 && summary.sick > 0
                            ? 2
                            : 0,
                        centerSpaceRadius: 28,
                        sections: sections,
                        pieTouchData: PieTouchData(enabled: false),
                      ),
                      duration: disableAnimations
                          ? Duration.zero
                          : AppSpacing.transitionDuration,
                    ),
                    Text(
                      '$percent%',
                      style: AppTextStyles.title.copyWith(
                        color: AppColors.onPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DonutLegend extends StatelessWidget {
  const _DonutLegend({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: AppSpacing.xs),
        Text(
          label,
          style: AppTextStyles.caption.copyWith(
            color: AppColors.onPrimary,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}
