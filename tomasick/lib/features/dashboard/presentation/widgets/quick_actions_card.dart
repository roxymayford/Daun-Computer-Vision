import 'package:material_ui/material_ui.dart';

import '../../../../app/l10n/app_localizations.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/overlapping_card_motion.dart';

/// Section 8: Quick Action Bento tiles (Scan camera & Gallery picker) (`FR-25`).
class QuickActionsCard extends StatelessWidget {
  /// Creates a [QuickActionsCard].
  const QuickActionsCard({
    super.key,
    required this.onScan,
    required this.onPickGallery,
    this.galleryBusy = false,
  });

  /// Switches to the live camera tab (`NavBranch.scan`).
  final VoidCallback onScan;

  /// Opens gallery picker and still-photo analysis (`SCR-04`).
  final VoidCallback onPickGallery;

  /// Disables gallery tile while picker/navigation is active.
  final bool galleryBusy;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);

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
          Text(l10n.dashboardQuickActionsTitle, style: AppTextStyles.title),
          const SizedBox(height: AppSpacing.md),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Expanded(
                  child: _BentoActionTile(
                    label: l10n.dashboardQuickScanButton,
                    icon: Icons.center_focus_weak_rounded,
                    backgroundColor: AppColors.primary,
                    foregroundColor: AppColors.onPrimary,
                    iconWellColor: AppColors.primaryContainer,
                    iconColor: AppColors.onPrimaryContainer,
                    badgeBackground: AppColors.onPrimary,
                    badgeForeground: AppColors.primary,
                    onTap: onScan,
                  ),
                ),
                const SizedBox(width: AppSpacing.cardGap),
                Expanded(
                  child: _BentoActionTile(
                    label: l10n.dashboardQuickGalleryButton,
                    icon: Icons.photo_library_outlined,
                    backgroundColor: galleryBusy
                        ? AppColors.surfaceMuted
                        : AppColors.bentoDarkSurface,
                    foregroundColor: galleryBusy
                        ? AppColors.inkMuted
                        : AppColors.bentoDarkOnSurface,
                    iconWellColor: galleryBusy
                        ? AppColors.divider
                        : AppColors.bentoDarkSurfaceElevated,
                    iconColor: galleryBusy
                        ? AppColors.inkMuted
                        : AppColors.accentOnDark,
                    badgeBackground: galleryBusy
                        ? AppColors.divider
                        : AppColors.bentoDarkSurfaceElevated,
                    badgeForeground: galleryBusy
                        ? AppColors.inkMuted
                        : AppColors.bentoDarkOnSurface,
                    onTap: galleryBusy ? null : onPickGallery,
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

class _BentoActionTile extends StatelessWidget {
  const _BentoActionTile({
    required this.label,
    required this.icon,
    required this.backgroundColor,
    required this.foregroundColor,
    required this.iconWellColor,
    required this.iconColor,
    required this.badgeBackground,
    required this.badgeForeground,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final Color backgroundColor;
  final Color foregroundColor;
  final Color iconWellColor;
  final Color iconColor;
  final Color badgeBackground;
  final Color badgeForeground;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      enabled: onTap != null,
      label: label,
      child: Container(
        decoration: BoxDecoration(
          color: backgroundColor,
          borderRadius: BorderRadius.circular(AppSpacing.radiusCard),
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
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: <Widget>[
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: <Widget>[
                        Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            color: iconWellColor,
                            shape: BoxShape.circle,
                          ),
                          alignment: Alignment.center,
                          child: Icon(icon, size: 18, color: iconColor),
                        ),
                        BentoActionBadge(
                          backgroundColor: badgeBackground,
                          iconColor: badgeForeground,
                          size: 28,
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Text(
                      label,
                      style: AppTextStyles.title.copyWith(
                        color: foregroundColor,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
