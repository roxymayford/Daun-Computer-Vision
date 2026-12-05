import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/l10n/app_localizations.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../history/domain/history_formatters.dart';
import '../../domain/daily_trend.dart';

/// Section 4: 7-day healthy vs needs-attention bar chart (`FR-27`).
class Trend7dCard extends StatelessWidget {
  /// Creates a [Trend7dCard].
  const Trend7dCard({super.key, required this.trend7d});

  /// Chronological list of 7 daily buckets in device local timezone.
  final List<DailyTrend> trend7d;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final bool disableAnimations = MediaQuery.disableAnimationsOf(context);

    int maxCount = 0;
    int totalHealthy = 0;
    int totalSick = 0;
    for (final DailyTrend day in trend7d) {
      totalHealthy += day.healthyCount;
      totalSick += day.sickCount;
      maxCount = math.max(maxCount, math.max(day.healthyCount, day.sickCount));
    }
    final double maxY = math.max(4, maxCount + 1).toDouble();
    final double yInterval = math.max(1, (maxY / 2).ceil()).toDouble();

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
          Text(l10n.dashboardTrendTitle, style: AppTextStyles.title),
          const SizedBox(height: AppSpacing.xs),
          Text(l10n.dashboardTrendSubtitle, style: AppTextStyles.caption),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: <Widget>[
              _TrendLegend(
                color: AppColors.primary,
                label: l10n.dashboardHealthHealthyLabel,
              ),
              const SizedBox(width: AppSpacing.lg),
              _TrendLegend(
                color: AppColors.tomato,
                label: l10n.dashboardHealthSickLabel,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          Semantics(
            label: l10n.dashboardTrendSemantic(totalHealthy, totalSick),
            child: ExcludeSemantics(
              child: SizedBox(
                height: 156,
                child: BarChart(
                  BarChartData(
                    minY: 0,
                    maxY: maxY,
                    alignment: BarChartAlignment.spaceAround,
                    barTouchData: BarTouchData(enabled: false),
                    borderData: FlBorderData(show: false),
                    gridData: FlGridData(
                      show: true,
                      drawVerticalLine: false,
                      horizontalInterval: yInterval,
                      getDrawingHorizontalLine: (_) => const FlLine(
                        color: AppColors.divider,
                        strokeWidth: 1,
                      ),
                    ),
                    titlesData: FlTitlesData(
                      topTitles: const AxisTitles(
                        sideTitles: SideTitles(showTitles: false),
                      ),
                      rightTitles: const AxisTitles(
                        sideTitles: SideTitles(showTitles: false),
                      ),
                      leftTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          reservedSize: 28,
                          interval: yInterval,
                          getTitlesWidget: (double value, TitleMeta meta) {
                            if (value % 1 != 0) {
                              return const SizedBox.shrink();
                            }
                            return SideTitleWidget(
                              meta: meta,
                              space: 6,
                              child: Text(
                                value.toInt().toString(),
                                style: AppTextStyles.caption,
                              ),
                            );
                          },
                        ),
                      ),
                      bottomTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          reservedSize: 26,
                          getTitlesWidget: (double value, TitleMeta meta) {
                            final int index = value.toInt();
                            if (index < 0 || index >= trend7d.length) {
                              return const SizedBox.shrink();
                            }
                            return SideTitleWidget(
                              meta: meta,
                              space: 6,
                              child: Text(
                                formatIndonesianShortWeekday(
                                  trend7d[index].localDate,
                                ),
                                style: AppTextStyles.caption,
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                    barGroups: <BarChartGroupData>[
                      for (int i = 0; i < trend7d.length; i++)
                        BarChartGroupData(
                          x: i,
                          barsSpace: 4,
                          barRods: <BarChartRodData>[
                            BarChartRodData(
                              toY: trend7d[i].healthyCount.toDouble(),
                              color: AppColors.primary,
                              width: 8,
                              borderRadius: const BorderRadius.vertical(
                                top: Radius.circular(4),
                              ),
                            ),
                            BarChartRodData(
                              toY: trend7d[i].sickCount.toDouble(),
                              color: AppColors.tomato,
                              width: 8,
                              borderRadius: const BorderRadius.vertical(
                                top: Radius.circular(4),
                              ),
                            ),
                          ],
                        ),
                    ],
                  ),
                  duration: disableAnimations
                      ? Duration.zero
                      : AppSpacing.transitionDuration,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TrendLegend extends StatelessWidget {
  const _TrendLegend({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(3),
          ),
        ),
        const SizedBox(width: AppSpacing.xs),
        Text(label, style: AppTextStyles.caption),
      ],
    );
  }
}
