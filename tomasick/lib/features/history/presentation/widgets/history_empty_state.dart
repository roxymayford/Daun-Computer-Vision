import 'package:material_ui/material_ui.dart';

import '../../../../app/l10n/app_localizations.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/tomato_leaf_illustration.dart';

/// Empty state card for `SCR-06` featuring a tomato-leaf illustration (`DESIGN.md` §2.3, §5).
class HistoryEmptyState extends StatelessWidget {
  /// Creates a [HistoryEmptyState].
  const HistoryEmptyState({super.key, required this.onGoToScan});

  /// Navigates to the Scan tab (`SCR-02`).
  final VoidCallback onGoToScan;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.xxl),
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
        children: <Widget>[
          const TomatoLeafIllustration(),
          const SizedBox(height: AppSpacing.lg),
          Text(
            l10n.historyEmptyTitle,
            textAlign: TextAlign.center,
            style: AppTextStyles.h2,
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            l10n.historyEmptyBody,
            textAlign: TextAlign.center,
            style: AppTextStyles.body.copyWith(color: AppColors.inkMuted),
          ),
          const SizedBox(height: AppSpacing.xl),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: onGoToScan,
              icon: const Icon(Icons.center_focus_weak_rounded),
              label: Text(l10n.historyGoToScanButton),
            ),
          ),
        ],
      ),
    );
  }
}
