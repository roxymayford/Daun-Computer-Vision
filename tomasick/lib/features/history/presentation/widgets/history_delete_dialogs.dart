import 'package:material_ui/material_ui.dart';

import '../../../../app/l10n/app_localizations.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';

/// Asks user confirmation before deleting a single scan record (`FR-18`).
Future<bool> showDeleteSingleScanDialog(
  BuildContext context,
  AppLocalizations l10n,
  String className,
) {
  return _showDestructiveDialog(
    context: context,
    title: l10n.historyDeleteOneDialogTitle,
    body: l10n.historyDeleteOneDialogBody(className),
    cancelLabel: l10n.historyDeleteCancel,
    confirmLabel: l10n.historyDeleteOneConfirm,
  );
}

/// Asks user confirmation before deleting all stored scans (`FR-18`).
Future<bool> showDeleteAllScansDialog(
  BuildContext context,
  AppLocalizations l10n,
  int totalCount,
) {
  return _showDestructiveDialog(
    context: context,
    title: l10n.historyDeleteAllDialogTitle,
    body: l10n.historyDeleteAllDialogBody(totalCount),
    cancelLabel: l10n.historyDeleteCancel,
    confirmLabel: l10n.historyDeleteAllConfirm,
  );
}

Future<bool> _showDestructiveDialog({
  required BuildContext context,
  required String title,
  required String body,
  required String cancelLabel,
  required String confirmLabel,
}) async {
  final bool? confirmed = await showDialog<bool>(
    context: context,
    builder: (BuildContext dialogContext) {
      return AlertDialog(
        backgroundColor: AppColors.charcoal,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSpacing.radiusCard),
          side: BorderSide(color: AppColors.sand.withAlpha(0x47)),
        ),
        title: Text(title, style: AppTextStyles.h2),
        content: Text(
          body,
          style: AppTextStyles.body.copyWith(
            color: AppColors.sand.withAlpha(0xB8),
          ),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            style: TextButton.styleFrom(
              foregroundColor: AppColors.sand,
              minimumSize: const Size(
                AppSpacing.minTouchTarget,
                AppSpacing.minTouchTarget,
              ),
            ),
            child: Text(cancelLabel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.hotPink,
              foregroundColor: AppColors.charcoal,
              minimumSize: const Size(
                AppSpacing.minTouchTarget,
                AppSpacing.minTouchTarget,
              ),
            ),
            child: Text(confirmLabel),
          ),
        ],
      );
    },
  );
  return confirmed ?? false;
}
