import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/l10n/app_localizations.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/overlapping_card_motion.dart';
import '../../domain/dashboard_summary.dart';

enum _DonutSliceKind { healthy, sick, empty }

/// Section 1: Botanical dark Bento hero card with interactive `fl_chart` donut
/// (`FR-25`, `DESIGN.md`).
class HealthSummaryCard extends StatefulWidget {
  /// Creates a [HealthSummaryCard].
  const HealthSummaryCard({super.key, required this.summary});

  /// Aggregated scan summary in the active filter scope.
  final DashboardSummary summary;

  @override
  State<HealthSummaryCard> createState() => _HealthSummaryCardState();
}

class _HealthSummaryCardState extends State<HealthSummaryCard> {
  _DonutSliceKind? _selectedSlice;

  void _toggleSlice(_DonutSliceKind kind) {
    setState(() {
      _selectedSlice = _selectedSlice == kind ? null : kind;
    });
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final DashboardSummary summary = widget.summary;
    final bool disableAnimations = MediaQuery.disableAnimationsOf(context);

    final int healthyPercent = (summary.healthyRatio * 100).round().clamp(
      0,
      100,
    );
    final int sickPercent = summary.total == 0
        ? 0
        : (100 - healthyPercent).clamp(0, 100);

    final bool showSickFocus = _selectedSlice == _DonutSliceKind.sick;
    final int centerPercent = showSickFocus ? sickPercent : healthyPercent;
    final String centerLabel = showSickFocus
        ? l10n.dashboardHealthDonutCenterSick
        : l10n.dashboardHealthDonutCenterHealthy;

    final List<_DonutSliceKind> sliceKinds = <_DonutSliceKind>[];
    final List<PieChartSectionData> sections = <PieChartSectionData>[];
    if (summary.healthy > 0) {
      sliceKinds.add(_DonutSliceKind.healthy);
      sections.add(
        PieChartSectionData(
          value: summary.healthy.toDouble(),
          color: AppColors.healthyOnDark,
          radius: _selectedSlice == _DonutSliceKind.healthy ? 17 : 14,
          showTitle: false,
        ),
      );
    }
    if (summary.sick > 0) {
      sliceKinds.add(_DonutSliceKind.sick);
      sections.add(
        PieChartSectionData(
          value: summary.sick.toDouble(),
          color: AppColors.tomatoOnDark,
          radius: _selectedSlice == _DonutSliceKind.sick ? 17 : 14,
          showTitle: false,
        ),
      );
    }
    if (summary.total == 0) {
      sliceKinds.add(_DonutSliceKind.empty);
      sections.add(
        PieChartSectionData(
          value: 1,
          color: AppColors.bentoDarkSurfaceElevated,
          radius: 14,
          showTitle: false,
        ),
      );
    }

    final bool allGood = summary.sick == 0;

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
              right: AppSpacing.lg,
              bottom: 0,
              child: BentoHeroDecorBars(),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.xl,
                vertical: AppSpacing.md,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: Text(
                          l10n.dashboardHealthTitle,
                          style: AppTextStyles.title.copyWith(
                            color: AppColors.bentoDarkOnSurface,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.md,
                          vertical: AppSpacing.xs,
                        ),
                        decoration: BoxDecoration(
                          color: allGood
                              ? AppColors.healthyContainer
                              : AppColors.tomatoContainer,
                          borderRadius: BorderRadius.circular(
                            AppSpacing.radiusPill,
                          ),
                        ),
                        child: Text(
                          allGood
                              ? l10n.dashboardHealthStatusGood
                              : l10n.dashboardHealthStatusWatch,
                          style: AppTextStyles.caption.copyWith(
                            color: allGood
                                ? AppColors.onHealthyContainer
                                : AppColors.onTomatoContainer,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: <Widget>[
                      Semantics(
                        label: l10n.dashboardHealthDonutSemantic(
                          healthyPercent,
                        ),
                        child: ExcludeSemantics(
                          child: SizedBox(
                            width: 100,
                            height: 100,
                            child: Stack(
                              alignment: Alignment.center,
                              children: <Widget>[
                                const CustomPaint(
                                  size: Size.square(100),
                                  painter: _DonutTrackPainter(),
                                ),
                                PieChart(
                                  PieChartData(
                                    startDegreeOffset: -90,
                                    sectionsSpace:
                                        summary.healthy > 0 && summary.sick > 0
                                        ? 4
                                        : 0,
                                    centerSpaceRadius: 31,
                                    sections: sections,
                                    pieTouchData: PieTouchData(
                                      enabled: true,
                                      touchCallback:
                                          (
                                            FlTouchEvent event,
                                            PieTouchResponse? response,
                                          ) {
                                            if (event is! FlTapUpEvent) return;
                                            final int? index = response
                                                ?.touchedSection
                                                ?.touchedSectionIndex;
                                            if (index == null ||
                                                index < 0 ||
                                                index >= sliceKinds.length) {
                                              if (_selectedSlice != null) {
                                                setState(
                                                  () => _selectedSlice = null,
                                                );
                                              }
                                              return;
                                            }
                                            final _DonutSliceKind tapped =
                                                sliceKinds[index];
                                            if (tapped ==
                                                _DonutSliceKind.empty) {
                                              return;
                                            }
                                            _toggleSlice(tapped);
                                          },
                                    ),
                                  ),
                                  duration: disableAnimations
                                      ? Duration.zero
                                      : AppSpacing.transitionDuration,
                                ),
                                SizedBox(
                                  width: 56,
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: <Widget>[
                                      FittedBox(
                                        fit: BoxFit.scaleDown,
                                        child: Text(
                                          '$centerPercent%',
                                          style: AppTextStyles.h2.copyWith(
                                            color: AppColors.bentoDarkOnSurface,
                                          ),
                                        ),
                                      ),
                                      FittedBox(
                                        fit: BoxFit.scaleDown,
                                        child: Text(
                                          centerLabel,
                                          style: AppTextStyles.caption.copyWith(
                                            color: AppColors
                                                .bentoDarkOnSurfaceMuted,
                                          ),
                                          maxLines: 1,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: <Widget>[
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 2),
                              child: Row(
                                children: <Widget>[
                                  const _DarkIconWell(
                                    icon: Icons.document_scanner_rounded,
                                    iconColor: AppColors.accentOnDark,
                                  ),
                                  const SizedBox(width: AppSpacing.sm),
                                  Expanded(
                                    child: Text(
                                      l10n.dashboardHealthTotalLabel(
                                        summary.total,
                                      ),
                                      style: AppTextStyles.title.copyWith(
                                        color: AppColors.bentoDarkOnSurface,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            _BreakdownActionRow(
                              icon: Icons.eco_rounded,
                              iconColor: AppColors.healthyOnDark,
                              countText: '${summary.healthy}',
                              label: l10n.dashboardHealthHealthyLabel,
                              selected:
                                  _selectedSlice == _DonutSliceKind.healthy,
                              onTap: () =>
                                  _toggleSlice(_DonutSliceKind.healthy),
                            ),
                            _BreakdownActionRow(
                              icon: Icons.warning_amber_rounded,
                              iconColor: AppColors.tomatoOnDark,
                              countText: '${summary.sick}',
                              label: l10n.dashboardHealthSickLabel,
                              selected: _selectedSlice == _DonutSliceKind.sick,
                              onTap: () => _toggleSlice(_DonutSliceKind.sick),
                            ),
                          ],
                        ),
                      ),
                    ],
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

class _DonutTrackPainter extends CustomPainter {
  const _DonutTrackPainter();

  @override
  void paint(Canvas canvas, Size size) {
    const double strokeWidth = 14;
    final Offset center = Offset(size.width / 2, size.height / 2);
    const double ringRadius = 31 + strokeWidth / 2;
    final Paint paint = Paint()
      ..color = AppColors.bentoDarkSurfaceElevated
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;
    canvas.drawCircle(center, ringRadius, paint);
  }

  @override
  bool shouldRepaint(covariant _DonutTrackPainter oldDelegate) => false;
}

class _DarkIconWell extends StatelessWidget {
  const _DarkIconWell({required this.icon, required this.iconColor});

  final IconData icon;
  final Color iconColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 28,
      height: 28,
      decoration: const BoxDecoration(
        color: AppColors.bentoDarkSurfaceElevated,
        shape: BoxShape.circle,
      ),
      alignment: Alignment.center,
      child: Icon(icon, size: 15, color: iconColor),
    );
  }
}

class _BreakdownActionRow extends StatelessWidget {
  const _BreakdownActionRow({
    required this.icon,
    required this.iconColor,
    required this.countText,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final Color iconColor;
  final String countText;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: '$label: $countText',
      child: Material(
        color: selected
            ? AppColors.bentoDarkSurfaceElevated
            : Colors.transparent,
        borderRadius: BorderRadius.circular(AppSpacing.radiusSmallCard),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppSpacing.radiusSmallCard),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 38),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.xs,
                vertical: 2,
              ),
              child: Row(
                children: <Widget>[
                  _DarkIconWell(icon: icon, iconColor: iconColor),
                  const SizedBox(width: AppSpacing.sm),
                  Text(
                    countText,
                    style: AppTextStyles.title.copyWith(
                      color: AppColors.bentoDarkOnSurface,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Expanded(
                    child: Text(
                      label,
                      style: AppTextStyles.caption.copyWith(
                        color: AppColors.bentoDarkOnSurfaceMuted,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
