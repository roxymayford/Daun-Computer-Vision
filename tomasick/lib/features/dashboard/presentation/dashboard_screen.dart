import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/l10n/app_localizations.dart';
import '../../../app/nav_branch.dart';
import '../../../app/router.dart';
import '../../../core/detection/class_ids.dart';
import '../../../core/errors/failure.dart';
import '../../../core/errors/result.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/overlapping_card_motion.dart';
import '../../disease_info/domain/disease_info.dart';
import '../../history/data/drift_scan_repository.dart';
import '../../history/domain/scan_record.dart';
import '../../history/presentation/history_providers.dart';
import '../../locations/domain/location_tag.dart';
import '../../locations/presentation/location_providers.dart';
import '../../reminders/presentation/reminder_providers.dart';
import '../../result/domain/result_exit.dart';
import '../../scan/presentation/gallery_scan_launcher.dart';
import '../../weather/presentation/widgets/weather_risk_card.dart';
import '../domain/daily_tip.dart';
import '../domain/dashboard_summary.dart';
import 'dashboard_providers.dart';
import 'widgets/daily_tip_card.dart';
import 'widgets/dashboard_bento_kpi_row.dart';
import 'widgets/dashboard_empty_state.dart';
import 'widgets/dashboard_loading_skeleton.dart';
import 'widgets/health_summary_card.dart';
import 'widgets/latest_scan_card.dart';
import 'widgets/location_filter_strip.dart';
import 'widgets/needs_attention_section.dart';
import 'widgets/quick_actions_card.dart';
import 'widgets/top_diseases_card.dart';
import 'widgets/trend_7d_card.dart';

/// `SCR-12`: Dashboard (Beranda) entry tab (`FR-01`, `FR-25..31`).
class DashboardScreen extends ConsumerStatefulWidget {
  /// Creates a [DashboardScreen].
  const DashboardScreen({super.key, this.highlightScanId});

  /// Optional scan ID to scroll to and highlight (from follow-up reminder).
  final int? highlightScanId;

  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen> {
  final GlobalKey _highlightedItemKey = GlobalKey();
  int? _lastScrolledHighlightId;
  bool _galleryBusy = false;

  void _showSnack(String message) {
    final ScaffoldMessengerState? messenger = ScaffoldMessenger.maybeOf(
      context,
    );
    messenger
      ?..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _handleMarkHandled(
    AppLocalizations l10n,
    ScanRecord scan,
  ) async {
    final Result<void, Failure> res = await ref
        .read(scanRepositoryProvider)
        .markHandled(scan.id);
    if (!mounted) return;

    res.when(
      success: (_) {
        unawaited(ref.read(reminderRepositoryProvider).cancelForScan(scan.id));
        final ScaffoldMessengerState? messenger = ScaffoldMessenger.maybeOf(
          context,
        );
        messenger
          ?..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text(l10n.dashboardMarkedHandledSnack),
              action: SnackBarAction(
                label: l10n.dashboardUndoButton,
                onPressed: () {
                  ref.read(scanRepositoryProvider).unmarkHandled(scan.id);
                },
              ),
            ),
          );
      },
      failure: (_) => _showSnack(l10n.dashboardHandledActionError),
    );
  }

  Future<void> _handlePickGallery() async {
    if (_galleryBusy) return;
    setState(() => _galleryBusy = true);
    try {
      final GalleryScanLaunchResult res = await launchGalleryScan(
        context: context,
        ref: ref,
        onErrorMessage: _showSnack,
      );
      if (res.pushed && res.exit == ResultExit.retake && mounted) {
        goToNavBranch(context, ref, NavBranch.scan);
      }
    } finally {
      if (mounted) {
        setState(() => _galleryBusy = false);
      }
    }
  }

  void _maybeScrollToHighlight(DashboardSummary summary) {
    final int? targetId = widget.highlightScanId;
    if (targetId == null || _lastScrolledHighlightId == targetId) return;
    final bool visible = summary.needsAttention
        .take(3)
        .any((ScanRecord s) => s.id == targetId);
    if (!visible) return;

    _lastScrolledHighlightId = targetId;
    final bool disableAnimations = MediaQuery.disableAnimationsOf(context);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final BuildContext? targetContext = _highlightedItemKey.currentContext;
      if (targetContext != null && mounted) {
        Scrollable.ensureVisible(
          targetContext,
          duration: disableAnimations
              ? Duration.zero
              : AppSpacing.transitionDuration,
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final AsyncValue<List<ScanRecord>> allScansAsync = ref.watch(
      allHistoryScansProvider,
    );
    final AsyncValue<DashboardSummary> summaryAsync = ref.watch(
      dashboardSummaryProvider,
    );
    final AsyncValue<List<LocationTag>> locationsAsync = ref.watch(
      locationsListProvider,
    );
    final DashboardLocationFilter locationFilter = ref.watch(
      dashboardLocationFilterProvider,
    );
    final Map<String, DiseaseInfo> diseaseInfoMap = ref.watch(
      diseaseInfoMapProvider,
    );
    final DailyTip? dailyTip = ref.watch(dailyTipProvider).asData?.value;

    final List<LocationTag> locations =
        locationsAsync.asData?.value ?? const <LocationTag>[];
    if (locationFilter.scope == DashboardLocationScope.assigned &&
        locationsAsync.hasValue &&
        !locations.any(
          (LocationTag loc) => loc.id == locationFilter.locationId,
        )) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          ref.read(dashboardLocationFilterProvider.notifier).reset();
        }
      });
    }

    final double bottomClearance =
        MediaQuery.paddingOf(context).bottom +
        AppSpacing.navHeight +
        AppSpacing.navFabRaise +
        AppSpacing.xxl;

    return ColoredBox(
      color: AppColors.charcoal,
      child: SafeArea(
        bottom: false,
        child: CustomScrollView(
          scrollCacheExtent: const ScrollCacheExtent.pixels(360),
          slivers: <Widget>[
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.screenPadding,
                AppSpacing.sm,
                AppSpacing.screenPadding,
                AppSpacing.xs,
              ),
              sliver: SliverToBoxAdapter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(l10n.dashboardTitle, style: AppTextStyles.h1),
                    Text(
                      l10n.dashboardSubtitle,
                      style: AppTextStyles.body.copyWith(
                        color: AppColors.sand.withAlpha(0xB8),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (locations.isNotEmpty)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                  child: LocationFilterStrip(
                    locations: locations,
                    activeFilter: locationFilter,
                    onSelectFilter: (DashboardLocationFilter next) => ref
                        .read(dashboardLocationFilterProvider.notifier)
                        .setFilter(next),
                  ),
                ),
              ),
            SliverPadding(
              padding: EdgeInsets.fromLTRB(
                AppSpacing.screenPadding,
                0,
                AppSpacing.screenPadding,
                bottomClearance,
              ),
              sliver: SliverList.list(
                children: _buildBodySections(
                  context: context,
                  l10n: l10n,
                  allScansAsync: allScansAsync,
                  summaryAsync: summaryAsync,
                  diseaseInfoMap: diseaseInfoMap,
                  dailyTip: dailyTip,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _buildBodySections({
    required BuildContext context,
    required AppLocalizations l10n,
    required AsyncValue<List<ScanRecord>> allScansAsync,
    required AsyncValue<DashboardSummary> summaryAsync,
    required Map<String, DiseaseInfo> diseaseInfoMap,
    required DailyTip? dailyTip,
  }) {
    final List<Widget> tail = <Widget>[
      OverlappingDeckCard(
        index: 6,
        child: WeatherRiskCard(
          onOpenDisease: (String classId) =>
              context.push(AppRoutes.diseaseDetail(classId)),
        ),
      ),
      if (dailyTip != null) ...<Widget>[
        OverlappingDeckCard(index: 7, child: DailyTipCard(tip: dailyTip)),
        const SizedBox(height: AppSpacing.cardGap),
      ],
      OverlappingDeckCard(
        index: 8,
        child: QuickActionsCard(
          onScan: () => goToNavBranch(context, ref, NavBranch.scan),
          onPickGallery: _handlePickGallery,
          galleryBusy: _galleryBusy,
        ),
      ),
    ];

    if (allScansAsync.isLoading && !allScansAsync.hasValue) {
      return <Widget>[
        const DashboardLoadingSkeleton(),
        const SizedBox(height: AppSpacing.cardGap),
        ...tail,
      ];
    }

    if (allScansAsync.hasError && !allScansAsync.hasValue) {
      return <Widget>[
        OverlappingDeckCard(
          index: 0,
          child: DashboardEmptyState(
            onGoToScan: () => goToNavBranch(context, ref, NavBranch.scan),
          ),
        ),
        const SizedBox(height: AppSpacing.cardGap),
        ...tail,
      ];
    }

    final List<ScanRecord> allScans =
        allScansAsync.asData?.value ?? const <ScanRecord>[];
    if (allScans.isEmpty) {
      return <Widget>[
        OverlappingDeckCard(
          index: 0,
          child: DashboardEmptyState(
            onGoToScan: () => goToNavBranch(context, ref, NavBranch.scan),
          ),
        ),
        const SizedBox(height: AppSpacing.cardGap),
        ...tail,
      ];
    }

    final DashboardSummary summary =
        summaryAsync.asData?.value ?? const DashboardSummary.empty();
    if (summary.total == 0) {
      return <Widget>[
        OverlappingDeckCard(
          index: 0,
          child: DashboardLocationEmptyCard(
            onShowAll: () =>
                ref.read(dashboardLocationFilterProvider.notifier).reset(),
          ),
        ),
        const SizedBox(height: AppSpacing.cardGap),
        ...tail,
      ];
    }

    _maybeScrollToHighlight(summary);
    final ScanRecord? latest = summary.latest;

    return <Widget>[
      OverlappingDeckCard(index: 0, child: HealthSummaryCard(summary: summary)),
      const SizedBox(height: AppSpacing.sm),
      OverlappingDeckCard(
        index: 1,
        child: DashboardBentoKpiRow(
          summary: summary,
          onOpenHealthy: () {
            ref.read(historyFilterProvider.notifier).clear();
            ref
                .read(historyFilterProvider.notifier)
                .setClassFilter(healthyClassId);
            goToNavBranch(context, ref, NavBranch.history);
          },
          onOpenNeedsAttention: () {
            ref
                .read(historyFilterProvider.notifier)
                .setNeedsAttentionOnly(true, resetOthers: true);
            goToNavBranch(context, ref, NavBranch.history);
          },
        ),
      ),
      const SizedBox(height: AppSpacing.sm),
      if (latest != null) ...<Widget>[
        OverlappingDeckCard(
          index: 2,
          child: LatestScanCard(
            scan: latest,
            diseaseInfo: diseaseInfoMap[latest.primaryClassId],
            onOpenDetail: () =>
                context.push(AppRoutes.historyDetail(latest.id)),
            onOpenDiseaseInfo: () =>
                context.push(AppRoutes.diseaseDetail(latest.primaryClassId)),
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
      ],
      NeedsAttentionSection(
        items: summary.needsAttention,
        highlightScanId: widget.highlightScanId,
        highlightedItemKey: _highlightedItemKey,
        onSeeAll: () {
          ref
              .read(historyFilterProvider.notifier)
              .setNeedsAttentionOnly(true, resetOthers: true);
          goToNavBranch(context, ref, NavBranch.history);
        },
        onOpenDetail: (ScanRecord scan) =>
            context.push(AppRoutes.historyDetail(scan.id)),
        onMarkHandled: (ScanRecord scan) => _handleMarkHandled(l10n, scan),
        onRescan: () => goToNavBranch(context, ref, NavBranch.scan),
      ),
      const SizedBox(height: AppSpacing.cardGap),
      OverlappingDeckCard(
        index: 4,
        child: Trend7dCard(trend7d: summary.trend7d),
      ),
      if (summary.topDiseases.isNotEmpty) ...<Widget>[
        const SizedBox(height: AppSpacing.cardGap),
        OverlappingDeckCard(
          index: 5,
          child: TopDiseasesCard(
            diseases: summary.topDiseases,
            onOpenDisease: (String classId) =>
                context.push(AppRoutes.diseaseDetail(classId)),
          ),
        ),
      ],
      const SizedBox(height: AppSpacing.cardGap),
      ...tail,
    ];
  }
}
