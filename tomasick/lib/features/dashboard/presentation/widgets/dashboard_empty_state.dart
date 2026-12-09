import 'package:material_ui/material_ui.dart';

import '../../../../app/l10n/app_localizations.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/tomato_leaf_illustration.dart';

/// New-user empty state for `SCR-12` when zero scans exist (`FR-25`).
class DashboardEmptyState extends StatelessWidget {
  /// Creates a [DashboardEmptyState].
  const DashboardEmptyState({super.key, required this.onGoToScan});

  /// Switches to live camera (`NavBranch.scan`).
  final VoidCallback onGoToScan;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.xxl),
      decoration: BoxDecoration(
        color: AppColors.charcoal,
        borderRadius: BorderRadius.circular(AppSpacing.radiusCard),
        border: Border.all(color: AppColors.sand.withAlpha(0x38)),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: AppColors.charcoal.withAlpha(0x66),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          const TomatoLeafIllustration(),
          const SizedBox(height: AppSpacing.lg),
          Text(
            l10n.dashboardEmptyTitle,
            textAlign: TextAlign.center,
            style: AppTextStyles.h2,
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            l10n.dashboardEmptyBody,
            textAlign: TextAlign.center,
            style: AppTextStyles.body.copyWith(
              color: AppColors.sand.withAlpha(0xB8),
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: onGoToScan,
              icon: const Icon(Icons.center_focus_weak_rounded),
              label: Text(l10n.dashboardEmptyScanButton),
            ),
          ),
        ],
      ),
    );
  }
}

/// Empty state card when an active location filter matches zero scans (`FR-29`).
class DashboardLocationEmptyCard extends StatelessWidget {
  /// Creates a [DashboardLocationEmptyCard].
  const DashboardLocationEmptyCard({super.key, required this.onShowAll});

  /// Resets the location filter back to `Semua`.
  final VoidCallback onShowAll;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);

    return Container(
      padding: const EdgeInsets.all(AppSpacing.xl),
      decoration: BoxDecoration(
        color: AppColors.charcoal,
        borderRadius: BorderRadius.circular(AppSpacing.radiusCard),
        border: Border.all(color: AppColors.sand.withAlpha(0x38)),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: AppColors.charcoal.withAlpha(0x66),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(
            l10n.dashboardLocationEmptyTitle,
            textAlign: TextAlign.center,
            style: AppTextStyles.title,
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            l10n.dashboardLocationEmptyBody,
            textAlign: TextAlign.center,
            style: AppTextStyles.body.copyWith(
              color: AppColors.sand.withAlpha(0xB8),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          OutlinedButton(
            onPressed: onShowAll,
            child: Text(l10n.dashboardShowAllLocations),
          ),
        ],
      ),
    );
  }
}
