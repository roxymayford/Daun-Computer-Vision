import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/l10n/app_localizations.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../history/domain/history_formatters.dart';
import '../../domain/daily_trend.dart';

enum _TrendMode { all, healthy, sick }

/// Section 4: Modern 7-day pill bar chart with floating active indicator (`FR-27`).
class Trend7dCard extends StatefulWidget {
  /// Creates a [Trend7dCard].
  const Trend7dCard({super.key, required this.trend7d});

  /// Chronological list of 7 daily buckets in device local timezone.
  final List<DailyTrend> trend7d;

  @override
  State<Trend7dCard> createState() => _Trend7dCardState();
}

class _Trend7dCardState extends State<Trend7dCard> {
  late int _selectedIndex;
  _TrendMode _mode = _TrendMode.all;

  @override
  void initState() {
    super.initState();
    _selectedIndex = _defaultSelectedIndex(widget.trend7d, _mode);
  }

  @override
  void didUpdateWidget(covariant Trend7dCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.trend7d.isEmpty) {
      _selectedIndex = 0;
    } else if (_selectedIndex >= widget.trend7d.length) {
      _selectedIndex = widget.trend7d.length - 1;
    }
  }

  int _defaultSelectedIndex(List<DailyTrend> items, _TrendMode mode) {
    if (items.isEmpty) return 0;
    int bestIndex = items.length - 1;
    int bestValue = -1;
    for (int i = 0; i < items.length; i++) {
      final int value = _valueFor(items[i], mode);
      if (value > 0 && value >= bestValue) {
        bestValue = value;
        bestIndex = i;
      }
    }
    return bestIndex;
  }

  int _valueFor(DailyTrend day, _TrendMode mode) {
    return switch (mode) {
      _TrendMode.all => day.healthyCount + day.sickCount,
      _TrendMode.healthy => day.healthyCount,
      _TrendMode.sick => day.sickCount,
    };
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final bool disableAnimations = MediaQuery.disableAnimationsOf(context);
    final List<DailyTrend> trend = widget.trend7d;

    int totalHealthy = 0;
    int totalSick = 0;
    int modeTotal = 0;
    int maxVal = 0;
    for (final DailyTrend day in trend) {
      totalHealthy += day.healthyCount;
      totalSick += day.sickCount;
      final int v = _valueFor(day, _mode);
      modeTotal += v;
      maxVal = math.max(maxVal, v);
    }

    final int safeSelectedIndex = trend.isEmpty
        ? 0
        : _selectedIndex.clamp(0, trend.length - 1);
    final double maxY = math
        .max(4, maxVal + math.max(2, (maxVal * 0.35).ceil()))
        .toDouble();
    final double yInterval = math.max(1, (maxY / 3).ceil()).toDouble();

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
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(l10n.dashboardTrendTitle, style: AppTextStyles.title),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      l10n.dashboardTrendSubtitle,
                      style: AppTextStyles.caption,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Text(
                '$modeTotal',
                key: const Key('trend-mode-total'),
                style: AppTextStyles.h1,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.xs,
            children: <Widget>[
              _ModeFilterChip(
                label: l10n.dashboardTrendFilterAll,
                selected: _mode == _TrendMode.all,
                selectedColor: AppColors.ink,
                selectedForeground: AppColors.surface,
                disableAnimations: disableAnimations,
                onTap: () => setState(() {
                  _mode = _TrendMode.all;
                }),
              ),
              _ModeFilterChip(
                label: l10n.dashboardHealthHealthyLabel,
                selected: _mode == _TrendMode.healthy,
                selectedColor: AppColors.healthy,
                selectedForeground: AppColors.onHealthy,
                disableAnimations: disableAnimations,
                onTap: () => setState(() {
                  _mode = _TrendMode.healthy;
                }),
              ),
              _ModeFilterChip(
                label: l10n.dashboardHealthSickLabel,
                selected: _mode == _TrendMode.sick,
                selectedColor: AppColors.tomatoContainer,
                selectedForeground: AppColors.onTomatoContainer,
                disableAnimations: disableAnimations,
                onTap: () => setState(() {
                  _mode = _TrendMode.sick;
                }),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Semantics(
            label: l10n.dashboardTrendSemantic(totalHealthy, totalSick),
            child: ExcludeSemantics(
              child: SizedBox(
                height: 186,
                child: BarChart(
                  BarChartData(
                    minY: 0,
                    maxY: maxY,
                    alignment: BarChartAlignment.spaceAround,
                    borderData: FlBorderData(show: false),
                    gridData: FlGridData(
                      show: true,
                      drawVerticalLine: false,
                      horizontalInterval: yInterval,
                      getDrawingHorizontalLine: (_) => const FlLine(
                        color: AppColors.divider,
                        strokeWidth: 1,
                        dashArray: <int>[4, 4],
                      ),
                    ),
                    barTouchData: BarTouchData(
                      enabled: true,
                      handleBuiltInTouches: false,
                      allowTouchBarBackDraw: true,
                      touchCallback:
                          (FlTouchEvent event, BarTouchResponse? response) {
                            if (event is! FlTapUpEvent) return;
                            final int? touched =
                                response?.spot?.touchedBarGroupIndex;
                            if (touched != null &&
                                touched >= 0 &&
                                touched < trend.length &&
                                touched != _selectedIndex) {
                              setState(() => _selectedIndex = touched);
                            }
                          },
                      touchTooltipData: BarTouchTooltipData(
                        getTooltipColor: (_) => switch (_mode) {
                          _TrendMode.sick => AppColors.tomatoContainer,
                          _TrendMode.healthy => AppColors.healthyContainer,
                          _TrendMode.all => AppColors.primaryContainer,
                        },
                        tooltipBorderRadius: BorderRadius.circular(
                          AppSpacing.radiusPill,
                        ),
                        tooltipPadding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.md,
                          vertical: AppSpacing.xs,
                        ),
                        tooltipMargin: AppSpacing.sm,
                        fitInsideHorizontally: true,
                        fitInsideVertically: true,
                        getTooltipItem:
                            (
                              BarChartGroupData group,
                              int groupIndex,
                              BarChartRodData rod,
                              int rodIndex,
                            ) {
                              final int count = rod.toY.round();
                              final Color fg = switch (_mode) {
                                _TrendMode.sick => AppColors.onTomatoContainer,
                                _TrendMode.healthy =>
                                  AppColors.onHealthyContainer,
                                _TrendMode.all => AppColors.onPrimaryContainer,
                              };
                              return BarTooltipItem(
                                l10n.dashboardTrendTooltipCount(count),
                                AppTextStyles.caption.copyWith(
                                  color: fg,
                                  fontWeight: FontWeight.w700,
                                ),
                              );
                            },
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
                          reservedSize: 28,
                          getTitlesWidget: (double value, TitleMeta meta) {
                            final int index = value.toInt();
                            if (index < 0 || index >= trend.length) {
                              return const SizedBox.shrink();
                            }
                            final bool isSelected = index == safeSelectedIndex;
                            return SideTitleWidget(
                              meta: meta,
                              space: 8,
                              child: Text(
                                formatIndonesianShortWeekday(
                                  trend[index].localDate,
                                ),
                                style: AppTextStyles.caption.copyWith(
                                  color: isSelected
                                      ? AppColors.ink
                                      : AppColors.inkMuted,
                                  fontWeight: isSelected
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                    barGroups: <BarChartGroupData>[
                      for (int i = 0; i < trend.length; i++)
                        _buildGroup(
                          index: i,
                          day: trend[i],
                          maxY: maxY,
                          isSelected: i == safeSelectedIndex,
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
          if (trend.isNotEmpty) ...<Widget>[
            const SizedBox(height: AppSpacing.md),
            _DayBreakdownPill(
              l10n: l10n,
              day: trend[safeSelectedIndex],
              mode: _mode,
            ),
          ],
        ],
      ),
    );
  }

  BarChartGroupData _buildGroup({
    required int index,
    required DailyTrend day,
    required double maxY,
    required bool isSelected,
  }) {
    final int value = _valueFor(day, _mode);
    final double toY = value.toDouble();

    Color barColor;
    List<BarChartRodStackItem> stackItems = const <BarChartRodStackItem>[];

    if (!isSelected) {
      barColor = AppColors.barInactive;
    } else if (_mode == _TrendMode.healthy) {
      barColor = AppColors.healthy;
    } else if (_mode == _TrendMode.sick) {
      barColor = AppColors.tomato;
    } else {
      if (day.healthyCount > 0 && day.sickCount > 0) {
        barColor = AppColors.healthy;
        stackItems = <BarChartRodStackItem>[
          BarChartRodStackItem(
            0,
            day.healthyCount.toDouble(),
            AppColors.healthy,
          ),
          BarChartRodStackItem(
            day.healthyCount.toDouble(),
            toY,
            AppColors.tomato,
          ),
        ];
      } else if (day.sickCount > 0) {
        barColor = AppColors.tomato;
      } else {
        barColor = AppColors.healthy;
      }
    }

    return BarChartGroupData(
      x: index,
      showingTooltipIndicators: isSelected ? const <int>[0] : const <int>[],
      barRods: <BarChartRodData>[
        BarChartRodData(
          toY: toY,
          width: 24,
          color: barColor,
          rodStackItems: stackItems,
          borderRadius: BorderRadius.circular(AppSpacing.md),
          backDrawRodData: BackgroundBarChartRodData(
            show: true,
            fromY: 0,
            toY: maxY,
            color: AppColors.barTrack,
          ),
        ),
      ],
    );
  }
}

class _ModeFilterChip extends StatelessWidget {
  const _ModeFilterChip({
    required this.label,
    required this.selected,
    required this.selectedColor,
    required this.selectedForeground,
    required this.disableAnimations,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final Color selectedColor;
  final Color selectedForeground;
  final bool disableAnimations;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
          child: SizedBox(
            height: AppSpacing.minTouchTarget,
            child: Center(
              widthFactor: 1,
              child: AnimatedContainer(
                duration: disableAnimations
                    ? Duration.zero
                    : AppSpacing.transitionDuration,
                curve: Curves.easeOut,
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: AppSpacing.xs + 2,
                ),
                decoration: BoxDecoration(
                  color: selected ? selectedColor : AppColors.surfaceMuted,
                  borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
                ),
                child: Text(
                  label,
                  style: AppTextStyles.caption.copyWith(
                    color: selected ? selectedForeground : AppColors.inkMuted,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _DayBreakdownPill extends StatelessWidget {
  const _DayBreakdownPill({
    required this.l10n,
    required this.day,
    required this.mode,
  });

  final AppLocalizations l10n;
  final DailyTrend day;
  final _TrendMode mode;

  @override
  Widget build(BuildContext context) {
    final String dayLabel = formatIndonesianShortWeekday(day.localDate);
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: AppColors.surfaceMuted,
        borderRadius: BorderRadius.circular(AppSpacing.radiusSmallCard),
      ),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Text(
              l10n.dashboardTrendDayBreakdown(
                dayLabel,
                day.healthyCount,
                day.sickCount,
              ),
              style: AppTextStyles.caption.copyWith(
                color: AppColors.ink,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          if (mode != _TrendMode.sick) ...<Widget>[
            const _LegendDot(color: AppColors.healthy),
            const SizedBox(width: AppSpacing.xs),
            Text(
              l10n.dashboardHealthHealthyLabel,
              style: AppTextStyles.caption,
            ),
          ],
          if (mode == _TrendMode.all) const SizedBox(width: AppSpacing.sm),
          if (mode != _TrendMode.healthy) ...<Widget>[
            const _LegendDot(color: AppColors.tomato),
            const SizedBox(width: AppSpacing.xs),
            Text(l10n.dashboardHealthSickLabel, style: AppTextStyles.caption),
          ],
        ],
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 8,
      height: 8,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    );
  }
}
