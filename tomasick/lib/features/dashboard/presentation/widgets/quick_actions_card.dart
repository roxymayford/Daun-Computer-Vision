import 'package:material_ui/material_ui.dart';

import '../../../../app/l10n/app_localizations.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';

/// Section 8: Quick Action buttons (Scan camera & Gallery picker) (`FR-25`).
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

  /// Disables gallery button while picker/navigation is active.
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
          Row(
            children: <Widget>[
              Expanded(
                child: FilledButton.icon(
                  onPressed: onScan,
                  icon: const Icon(Icons.center_focus_weak_rounded, size: 20),
                  label: Text(l10n.dashboardQuickScanButton),
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: galleryBusy ? null : onPickGallery,
                  icon: const Icon(Icons.photo_library_outlined, size: 20),
                  label: Text(l10n.dashboardQuickGalleryButton),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
