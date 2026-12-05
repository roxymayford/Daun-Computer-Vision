import 'dart:io';

import 'package:material_ui/material_ui.dart';

import '../../../../app/l10n/app_localizations.dart';
import '../../../../core/detection/class_ids.dart';
import '../../../../core/detection/confidence_tier.dart';
import '../../../../core/detection/localized_class_name.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/overlapping_card_motion.dart';
import '../../domain/history_formatters.dart';
import '../../domain/scan_record.dart';

/// Bento list card representing one persisted tomato leaf scan
/// (`DESIGN.md` §4, `FR-17`).
class HistoryEntryCard extends StatelessWidget {
  /// Creates a [HistoryEntryCard].
  const HistoryEntryCard({
    super.key,
    required this.scan,
    required this.l10n,
    required this.onTap,
    this.locationName,
  });

  /// Persisted scan metadata.
  final ScanRecord scan;

  /// Localized strings.
  final AppLocalizations l10n;

  /// Opens `SCR-06a` detail view.
  final VoidCallback onTap;

  /// Optional location tag name assigned to [scan].
  final String? locationName;

  @override
  Widget build(BuildContext context) {
    final _EntryStatusVisual status = _statusFor(scan, l10n);
    final int percent = (scan.primaryScore * 100).round().clamp(0, 100);
    final String className = localizedClassName(l10n, scan.primaryClassId);
    final String timestamp = formatIndonesianDateTime(scan.createdAt);

    return Container(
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
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(AppSpacing.radiusCard),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppSpacing.radiusCard),
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: AppSpacing.minTouchTarget,
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.lg,
                vertical: AppSpacing.sm + 2,
              ),
              child: Row(
                children: <Widget>[
                  _ScanThumbnail(path: scan.resolvedThumbPath, status: status),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          className,
                          style: AppTextStyles.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Wrap(
                          spacing: AppSpacing.xs,
                          runSpacing: AppSpacing.xs,
                          children: <Widget>[
                            _CompactBadge(
                              background: status.background,
                              foreground: status.foreground,
                              icon: status.icon,
                              label: status.label,
                            ),
                            if (scan.isCorrected)
                              _CompactBadge(
                                background: AppColors.surfaceMuted,
                                foreground: AppColors.ink,
                                icon: Icons.edit_note_rounded,
                                label: l10n.historyCorrectedBadge,
                              ),
                            if (locationName != null &&
                                locationName!.isNotEmpty)
                              _CompactBadge(
                                background: AppColors.surfaceMuted,
                                foreground: AppColors.inkMuted,
                                icon: Icons.place_outlined,
                                label: locationName!,
                              ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          '$percent% · $timestamp',
                          style: AppTextStyles.caption,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  const BentoActionBadge(
                    backgroundColor: AppColors.surfaceMuted,
                    iconColor: AppColors.ink,
                    size: 28,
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

class _ScanThumbnail extends StatelessWidget {
  const _ScanThumbnail({required this.path, required this.status});

  final String path;
  final _EntryStatusVisual status;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 60,
      height: 60,
      child: Stack(
        fit: StackFit.expand,
        children: <Widget>[
          ClipRRect(
            borderRadius: BorderRadius.circular(AppSpacing.radiusSmallCard),
            child: Container(
              color: AppColors.surfaceMuted,
              child: Image.file(
                File(path),
                width: 60,
                height: 60,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => const Center(
                  child: Icon(
                    Icons.eco_rounded,
                    color: AppColors.inkMuted,
                    size: 26,
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            right: AppSpacing.xs,
            bottom: AppSpacing.xs,
            child: Container(
              width: 18,
              height: 18,
              decoration: BoxDecoration(
                color: status.background,
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.surface, width: 1.5),
              ),
              alignment: Alignment.center,
              child: Icon(status.icon, size: 11, color: status.foreground),
            ),
          ),
        ],
      ),
    );
  }
}

class _CompactBadge extends StatelessWidget {
  const _CompactBadge({
    required this.background,
    required this.foreground,
    required this.icon,
    required this.label,
  });

  final Color background;
  final Color foreground;
  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(icon, size: 14, color: foreground),
          const SizedBox(width: AppSpacing.xs),
          Text(
            label,
            style: AppTextStyles.caption.copyWith(
              color: foreground,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _EntryStatusVisual {
  const _EntryStatusVisual({
    required this.background,
    required this.foreground,
    required this.icon,
    required this.label,
  });

  final Color background;
  final Color foreground;
  final IconData icon;
  final String label;
}

_EntryStatusVisual _statusFor(ScanRecord scan, AppLocalizations l10n) {
  if (scan.tier == ConfidenceTier.uncertain) {
    return _EntryStatusVisual(
      background: AppColors.amberContainer,
      foreground: AppColors.onAmber,
      icon: Icons.help_outline_rounded,
      label: l10n.historyStatusUncertain,
    );
  }
  if (isHealthyClass(scan.primaryClassId)) {
    return _EntryStatusVisual(
      background: AppColors.primaryContainer,
      foreground: AppColors.onPrimary,
      icon: Icons.check_circle_outline_rounded,
      label: l10n.historyStatusHealthy,
    );
  }
  return _EntryStatusVisual(
    background: AppColors.tomatoContainer,
    foreground: AppColors.onTomatoContainer,
    icon: Icons.warning_amber_rounded,
    label: l10n.historyStatusDisease,
  );
}
