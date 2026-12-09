import 'dart:io';

import 'package:material_ui/material_ui.dart';

import '../../../../app/l10n/app_localizations.dart';
import '../../../../core/detection/localized_class_name.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/overlapping_card_motion.dart';
import '../../../history/domain/history_formatters.dart';
import '../../../history/domain/scan_record.dart';

/// Section 3: High-severity unhandled scans needing follow-up (`FR-25`, `FR-26`).
class NeedsAttentionSection extends StatelessWidget {
  /// Creates a [NeedsAttentionSection].
  const NeedsAttentionSection({
    super.key,
    required this.items,
    required this.highlightScanId,
    required this.highlightedItemKey,
    required this.onSeeAll,
    required this.onOpenDetail,
    required this.onMarkHandled,
    required this.onRescan,
  });

  /// All unhandled high-severity scans (displays up to top 3).
  final List<ScanRecord> items;

  /// Optional scan ID to visually highlight (e.g. from reminder notification).
  final int? highlightScanId;

  /// Key attached to the highlighted item card for scroll-into-view.
  final GlobalKey highlightedItemKey;

  /// Opens `SCR-06` pre-filtered to `needsAttentionOnly`.
  final VoidCallback onSeeAll;

  /// Opens `SCR-06a` detail view for the tapped scan.
  final ValueChanged<ScanRecord> onOpenDetail;

  /// Marks the tapped scan as handled.
  final ValueChanged<ScanRecord> onMarkHandled;

  /// Navigates to live scan (`NavBranch.scan`).
  final VoidCallback onRescan;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final List<ScanRecord> visible = items.take(3).toList(growable: false);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Row(
          children: <Widget>[
            Expanded(
              child: Text(
                l10n.dashboardAttentionTitle,
                style: AppTextStyles.title,
              ),
            ),
            if (items.isNotEmpty)
              TextButton(
                onPressed: onSeeAll,
                style: TextButton.styleFrom(
                  minimumSize: const Size(AppSpacing.minTouchTarget, 36),
                ),
                child: Text(l10n.dashboardAttentionSeeAll),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.xs),
        if (visible.isEmpty)
          OverlappingDeckCard(index: 0, child: _EmptyAttentionCard(l10n: l10n))
        else
          for (int i = 0; i < visible.length; i++) ...<Widget>[
            OverlappingDeckCard(
              index: i,
              child: _AttentionItemCard(
                key: visible[i].id == highlightScanId
                    ? highlightedItemKey
                    : ValueKey<int>(visible[i].id),
                scan: visible[i],
                highlighted: visible[i].id == highlightScanId,
                l10n: l10n,
                onTap: () => onOpenDetail(visible[i]),
                onMarkHandled: () => onMarkHandled(visible[i]),
                onRescan: onRescan,
              ),
            ),
            if (i + 1 < visible.length)
              const SizedBox(height: AppSpacing.cardGap),
          ],
      ],
    );
  }
}

class _EmptyAttentionCard extends StatelessWidget {
  const _EmptyAttentionCard({required this.l10n});

  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.sand,
        borderRadius: BorderRadius.circular(AppSpacing.radiusCard),
      ),
      child: Row(
        children: <Widget>[
          const Icon(
            Icons.check_circle_outline_rounded,
            color: AppColors.charcoal,
            size: 24,
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  l10n.dashboardAttentionEmptyTitle,
                  style: AppTextStyles.title.copyWith(
                    color: AppColors.charcoal,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  l10n.dashboardAttentionEmptyBody,
                  style: AppTextStyles.caption.copyWith(
                    color: AppColors.charcoal,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _AttentionItemCard extends StatelessWidget {
  const _AttentionItemCard({
    super.key,
    required this.scan,
    required this.highlighted,
    required this.l10n,
    required this.onTap,
    required this.onMarkHandled,
    required this.onRescan,
  });

  final ScanRecord scan;
  final bool highlighted;
  final AppLocalizations l10n;
  final VoidCallback onTap;
  final VoidCallback onMarkHandled;
  final VoidCallback onRescan;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: highlighted
            ? AppColors.hotPink.withAlpha(0x1F)
            : AppColors.charcoal,
        borderRadius: BorderRadius.circular(AppSpacing.radiusCard),
        border: Border.all(
          color: highlighted
              ? AppColors.hotPink
              : AppColors.sand.withAlpha(0x38),
          width: highlighted ? 2 : 1,
        ),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: AppColors.charcoal.withAlpha(0x66),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(AppSpacing.radiusCard),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppSpacing.radiusCard),
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    ClipRRect(
                      borderRadius: BorderRadius.circular(
                        AppSpacing.radiusSmallCard,
                      ),
                      child: Container(
                        width: 48,
                        height: 48,
                        color: AppColors.sand.withAlpha(0x1F),
                        child: Image.file(
                          File(scan.resolvedThumbPath),
                          width: 48,
                          height: 48,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => const Center(
                            child: Icon(
                              Icons.warning_amber_rounded,
                              color: AppColors.hotPink,
                              size: 22,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            localizedClassName(l10n, scan.primaryClassId),
                            style: AppTextStyles.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            formatIndonesianDateTime(scan.createdAt),
                            style: AppTextStyles.caption,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: FilledButton.tonal(
                        onPressed: onMarkHandled,
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.sand,
                          foregroundColor: AppColors.charcoal,
                          minimumSize: const Size(
                            AppSpacing.minTouchTarget,
                            44,
                          ),
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.md,
                          ),
                        ),
                        child: Text(l10n.dashboardMarkHandledButton),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: OutlinedButton(
                        onPressed: onRescan,
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(
                            AppSpacing.minTouchTarget,
                            44,
                          ),
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.md,
                          ),
                        ),
                        child: Text(l10n.dashboardRescanButton),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
