import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/l10n/app_localizations.dart';
import '../../../../app/router.dart';
import '../../../../core/detection/class_ids.dart';
import '../../../../core/detection/localized_class_name.dart';
import '../../../../core/errors/failure.dart';
import '../../../../core/errors/result.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../locations/domain/location_tag.dart';
import '../../locations/presentation/location_providers.dart';
import '../../reminders/presentation/reminder_providers.dart';
import '../data/drift_scan_repository.dart';
import '../domain/history_formatters.dart';
import '../domain/scan_record.dart';
import 'history_providers.dart';
import 'widgets/history_delete_dialogs.dart';
import 'widgets/history_empty_state.dart';
import 'widgets/history_entry_card.dart';
import 'widgets/history_summary_hero_card.dart';

/// `SCR-06`: Local scan history tab (`FR-17`, `FR-18`, `TC-18`, `DESIGN.md` §5).
class HistoryScreen extends ConsumerWidget {
  /// Creates a [HistoryScreen].
  const HistoryScreen({super.key, required this.onGoToScan});

  /// Switches back to the Scan tab (`SCR-02`).
  final VoidCallback onGoToScan;

  void _showSnack(BuildContext context, String message) {
    final ScaffoldMessengerState? messenger = ScaffoldMessenger.maybeOf(
      context,
    );
    if (messenger == null) return;
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _confirmDeleteAll(
    BuildContext context,
    WidgetRef ref,
    AppLocalizations l10n,
    int totalCount,
  ) async {
    final bool confirmed = await showDeleteAllScansDialog(
      context,
      l10n,
      totalCount,
    );
    if (!confirmed || !context.mounted) return;

    final Result<void, Failure> res = await ref
        .read(scanRepositoryProvider)
        .deleteAllScans();
    if (!context.mounted) return;

    res.when(
      success: (_) {
        unawaited(ref.read(reminderRepositoryProvider).cancelAll());
        ref.read(historyFilterProvider.notifier).clear();
        _showSnack(context, l10n.historyDeletedAllSnack);
      },
      failure: (_) => _showSnack(context, l10n.historyDeleteFailedSnack),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final AsyncValue<List<ScanRecord>> allAsync = ref.watch(
      allHistoryScansProvider,
    );
    final AsyncValue<List<ScanRecord>> filteredAsync = ref.watch(
      filteredHistoryScansProvider,
    );
    final HistoryStats stats = ref.watch(historyStatsProvider);
    final HistoryFilter activeFilter = ref.watch(historyFilterProvider);

    final double bottomClearance =
        MediaQuery.paddingOf(context).bottom +
        AppSpacing.navHeight +
        AppSpacing.navFabRaise +
        AppSpacing.xxl;

    final List<ScanRecord> allScans =
        allAsync.asData?.value ?? const <ScanRecord>[];

    return SafeArea(
      bottom: false,
      child: CustomScrollView(
        slivers: <Widget>[
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.screenPadding,
              AppSpacing.xl,
              AppSpacing.screenPadding,
              AppSpacing.lg,
            ),
            sliver: SliverToBoxAdapter(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: <Widget>[
                  Expanded(
                    child: Text(
                      l10n.historyTitle,
                      style: AppTextStyles.h1,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  _HeaderCircleButton(
                    icon: Icons.ios_share_rounded,
                    tooltip: l10n.historyExportSemantic,
                    onTap: () => context.push(AppRoutes.historyExport),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  _HeaderCircleButton(
                    icon: Icons.delete_outline_rounded,
                    tooltip: l10n.historyDeleteAllSemantic,
                    iconColor: allScans.isEmpty
                        ? AppColors.inkFaint
                        : AppColors.tomato,
                    onTap: allScans.isEmpty
                        ? null
                        : () => _confirmDeleteAll(
                            context,
                            ref,
                            l10n,
                            allScans.length,
                          ),
                  ),
                ],
              ),
            ),
          ),
          allAsync.when(
            loading: () => const SliverFillRemaining(
              hasScrollBody: false,
              child: Center(
                child: CircularProgressIndicator(color: AppColors.primary),
              ),
            ),
            error: (_, _) => SliverPadding(
              padding: EdgeInsets.fromLTRB(
                AppSpacing.screenPadding,
                0,
                AppSpacing.screenPadding,
                bottomClearance,
              ),
              sliver: SliverToBoxAdapter(
                child: _HistoryErrorCard(
                  message: l10n.historyLoadError,
                  retryLabel: l10n.scanRetryButton,
                  onRetry: () => ref.invalidate(allHistoryScansProvider),
                ),
              ),
            ),
            data: (List<ScanRecord> scans) {
              if (scans.isEmpty) {
                return SliverPadding(
                  padding: EdgeInsets.fromLTRB(
                    AppSpacing.screenPadding,
                    0,
                    AppSpacing.screenPadding,
                    bottomClearance,
                  ),
                  sliver: SliverToBoxAdapter(
                    child: HistoryEmptyState(onGoToScan: onGoToScan),
                  ),
                );
              }

              final List<ScanRecord> filteredScans =
                  filteredAsync.asData?.value ?? scans;
              final bool needsLocations =
                  activeFilter.locationId != null ||
                  scans.any((ScanRecord s) => s.locationId != null);
              final Map<int, LocationTag> locationMap = needsLocations
                  ? ref.watch(locationMapProvider)
                  : const <int, LocationTag>{};
              final String? activeLocationLabel =
                  activeFilter.unassignedLocationOnly
                  ? l10n.locationFilterNone
                  : (activeFilter.locationId == null
                        ? null
                        : locationMap[activeFilter.locationId]?.name);

              return SliverMainAxisGroup(
                slivers: <Widget>[
                  SliverPadding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.screenPadding,
                    ),
                    sliver: SliverToBoxAdapter(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: <Widget>[
                          HistorySummaryHeroCard(stats: stats, l10n: l10n),
                          const SizedBox(height: AppSpacing.cardGap),
                          Row(
                            children: <Widget>[
                              Expanded(
                                child: _StatCard(
                                  icon: Icons.fact_check_outlined,
                                  iconBg: AppColors.primaryContainer,
                                  iconFg: AppColors.onPrimary,
                                  label: l10n.historyStatTotalLabel,
                                  value: stats.totalScans.toString(),
                                ),
                              ),
                              const SizedBox(width: AppSpacing.cardGap),
                              Expanded(
                                child: _StatCard(
                                  icon: Icons.health_and_safety_outlined,
                                  iconBg: stats.needsAttentionCount > 0
                                      ? AppColors.tomatoContainer
                                      : AppColors.surfaceMuted,
                                  iconFg: stats.needsAttentionCount > 0
                                      ? AppColors.onTomatoContainer
                                      : AppColors.inkMuted,
                                  label: l10n.historyStatAttentionLabel,
                                  value: stats.needsAttentionCount.toString(),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: AppSpacing.md),
                          Row(
                            children: <Widget>[
                              const Icon(
                                Icons.sd_storage_outlined,
                                size: 18,
                                color: AppColors.inkMuted,
                              ),
                              const SizedBox(width: AppSpacing.sm),
                              Expanded(
                                child: Text(
                                  l10n.historyStorageLabel(
                                    formatStorageBytes(stats.totalBytes),
                                  ),
                                  style: AppTextStyles.caption,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: AppSpacing.md),
                        ],
                      ),
                    ),
                  ),
                  SliverToBoxAdapter(
                    child: _FilterStrip(
                      activeFilter: activeFilter,
                      activeLocationLabel: activeLocationLabel,
                      l10n: l10n,
                      onSelectAll: () =>
                          ref.read(historyFilterProvider.notifier).clear(),
                      onToggleNeedsAttention: () => ref
                          .read(historyFilterProvider.notifier)
                          .toggleNeedsAttention(),
                      onClearLocationFilter: () => ref
                          .read(historyFilterProvider.notifier)
                          .setLocationFilter(
                            locationId: null,
                            unassignedOnly: false,
                          ),
                      onSelectClass: (String classId) {
                        final String? next = activeFilter.classId == classId
                            ? null
                            : classId;
                        ref
                            .read(historyFilterProvider.notifier)
                            .setClassFilter(next);
                      },
                    ),
                  ),
                  const SliverToBoxAdapter(
                    child: SizedBox(height: AppSpacing.lg),
                  ),
                  if (filteredScans.isEmpty && activeFilter.hasActiveFilter)
                    SliverPadding(
                      padding: EdgeInsets.fromLTRB(
                        AppSpacing.screenPadding,
                        0,
                        AppSpacing.screenPadding,
                        bottomClearance,
                      ),
                      sliver: SliverToBoxAdapter(
                        child: _FilteredEmptyCard(
                          title: _filteredEmptyTitle(l10n, activeFilter),
                          l10n: l10n,
                          onShowAll: () =>
                              ref.read(historyFilterProvider.notifier).clear(),
                        ),
                      ),
                    )
                  else
                    SliverPadding(
                      padding: EdgeInsets.fromLTRB(
                        AppSpacing.screenPadding,
                        0,
                        AppSpacing.screenPadding,
                        bottomClearance,
                      ),
                      sliver: SliverList.builder(
                        itemCount: filteredScans.length,
                        itemBuilder: (BuildContext context, int index) {
                          final ScanRecord scan = filteredScans[index];
                          final String? locName = scan.locationId == null
                              ? null
                              : locationMap[scan.locationId]?.name;
                          return Padding(
                            padding: EdgeInsets.only(
                              bottom: index == filteredScans.length - 1
                                  ? 0
                                  : AppSpacing.cardGap,
                            ),
                            child: HistoryEntryCard(
                              key: ValueKey<int>(scan.id),
                              scan: scan,
                              locationName: locName,
                              l10n: l10n,
                              onTap: () => context.push(
                                AppRoutes.historyDetail(scan.id),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  String _filteredEmptyTitle(
    AppLocalizations l10n,
    HistoryFilter activeFilter,
  ) {
    if (activeFilter.classId != null) {
      return l10n.historyFilterEmptyTitle(
        localizedClassName(l10n, activeFilter.classId!),
      );
    }
    if (activeFilter.needsAttentionOnly &&
        activeFilter.locationId == null &&
        !activeFilter.unassignedLocationOnly) {
      return l10n.historyFilterEmptyAttentionTitle;
    }
    return l10n.historyFilterEmptyLocationTitle;
  }
}

class _HeaderCircleButton extends StatelessWidget {
  const _HeaderCircleButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
    this.iconColor = AppColors.ink,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onTap;
  final Color iconColor;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      enabled: onTap != null,
      label: tooltip,
      child: Container(
        decoration: const BoxDecoration(
          shape: BoxShape.circle,
          boxShadow: <BoxShadow>[
            BoxShadow(
              color: AppColors.cardShadow,
              blurRadius: 8,
              offset: Offset(0, 2),
            ),
          ],
        ),
        child: Material(
          color: AppColors.surface,
          shape: const CircleBorder(),
          child: InkWell(
            onTap: onTap,
            customBorder: const CircleBorder(),
            child: SizedBox(
              width: AppSpacing.minTouchTarget,
              height: AppSpacing.minTouchTarget,
              child: Tooltip(
                message: tooltip,
                child: Icon(icon, size: 22, color: iconColor),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.icon,
    required this.iconBg,
    required this.iconFg,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final Color iconBg;
  final Color iconFg;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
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
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(color: iconBg, shape: BoxShape.circle),
            child: Icon(icon, size: 18, color: iconFg),
          ),
          const SizedBox(height: AppSpacing.md),
          Text(value, style: AppTextStyles.numberL),
          const SizedBox(height: AppSpacing.xs),
          Text(label, style: AppTextStyles.caption),
        ],
      ),
    );
  }
}

class _FilterStrip extends StatelessWidget {
  const _FilterStrip({
    required this.activeFilter,
    required this.activeLocationLabel,
    required this.l10n,
    required this.onSelectAll,
    required this.onToggleNeedsAttention,
    required this.onClearLocationFilter,
    required this.onSelectClass,
  });

  final HistoryFilter activeFilter;
  final String? activeLocationLabel;
  final AppLocalizations l10n;
  final VoidCallback onSelectAll;
  final VoidCallback onToggleNeedsAttention;
  final VoidCallback onClearLocationFilter;
  final ValueChanged<String> onSelectClass;

  @override
  Widget build(BuildContext context) {
    final List<Widget> chips = <Widget>[
      _FilterPill(
        label: l10n.historyFilterAll,
        selected: !activeFilter.hasActiveFilter,
        onTap: onSelectAll,
      ),
      _FilterPill(
        label: l10n.historyFilterNeedsAttention,
        selected: activeFilter.needsAttentionOnly,
        onTap: onToggleNeedsAttention,
      ),
      if (activeLocationLabel != null)
        _FilterPill(
          label: activeLocationLabel!,
          selected: true,
          trailingIcon: Icons.close_rounded,
          onTap: onClearLocationFilter,
        ),
      for (final String classId in canonicalClassIds)
        _FilterPill(
          label: localizedClassName(l10n, classId),
          selected: activeFilter.classId == classId,
          onTap: () => onSelectClass(classId),
        ),
    ];

    return SizedBox(
      height: AppSpacing.minTouchTarget,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.screenPadding,
        ),
        itemCount: chips.length,
        separatorBuilder: (_, _) => const SizedBox(width: AppSpacing.sm),
        itemBuilder: (_, int index) => chips[index],
      ),
    );
  }
}

class _FilterPill extends StatelessWidget {
  const _FilterPill({
    required this.label,
    required this.selected,
    required this.onTap,
    this.trailingIcon,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final IconData? trailingIcon;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: Material(
        color: selected ? AppColors.primary : AppColors.surface,
        borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: AppSpacing.minTouchTarget,
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.lg,
                vertical: AppSpacing.md,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Text(
                    label,
                    style: AppTextStyles.caption.copyWith(
                      color: selected ? AppColors.onPrimary : AppColors.ink,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    ),
                  ),
                  if (trailingIcon != null) ...<Widget>[
                    const SizedBox(width: AppSpacing.xs),
                    Icon(
                      trailingIcon,
                      size: 16,
                      color: selected ? AppColors.onPrimary : AppColors.ink,
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _FilteredEmptyCard extends StatelessWidget {
  const _FilteredEmptyCard({
    required this.title,
    required this.l10n,
    required this.onShowAll,
  });

  final String title;
  final AppLocalizations l10n;
  final VoidCallback onShowAll;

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
          Text(title, textAlign: TextAlign.center, style: AppTextStyles.title),
          const SizedBox(height: AppSpacing.xs),
          Text(
            l10n.historyFilterEmptyBody,
            textAlign: TextAlign.center,
            style: AppTextStyles.body.copyWith(color: AppColors.inkMuted),
          ),
          const SizedBox(height: AppSpacing.lg),
          OutlinedButton(
            onPressed: onShowAll,
            child: Text(l10n.historyFilterShowAllButton),
          ),
        ],
      ),
    );
  }
}

class _HistoryErrorCard extends StatelessWidget {
  const _HistoryErrorCard({
    required this.message,
    required this.retryLabel,
    required this.onRetry,
  });

  final String message;
  final String retryLabel;
  final VoidCallback onRetry;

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
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(message, textAlign: TextAlign.center, style: AppTextStyles.body),
          const SizedBox(height: AppSpacing.lg),
          FilledButton(onPressed: onRetry, child: Text(retryLabel)),
        ],
      ),
    );
  }
}
