import 'package:material_ui/material_ui.dart';

import '../../../app/l10n/app_localizations.dart';
import '../../../core/detection/class_ids.dart';
import '../../../core/detection/localized_class_name.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';

/// Placeholder for `SCR-09` Ensiklopedia until M2 connects `diseases.json`.
class EncyclopediaPlaceholderScreen extends StatelessWidget {
  /// Creates the M1 Ensiklopedia placeholder screen.
  const EncyclopediaPlaceholderScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final double bottomClearance =
        MediaQuery.paddingOf(context).bottom +
        AppSpacing.navHeight +
        AppSpacing.navFabRaise +
        AppSpacing.xxl;

    return SafeArea(
      bottom: false,
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          AppSpacing.screenPadding,
          AppSpacing.xl,
          AppSpacing.screenPadding,
          bottomClearance,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(l10n.encyclopediaPlaceholderTitle, style: AppTextStyles.h1),
            const SizedBox(height: AppSpacing.sm),
            Text(
              l10n.encyclopediaPlaceholderBody,
              style: AppTextStyles.body.copyWith(color: AppColors.inkMuted),
            ),
            const SizedBox(height: AppSpacing.xl),
            Text(l10n.encyclopediaClassesHeader, style: AppTextStyles.title),
            const SizedBox(height: AppSpacing.md),
            for (final String classId in canonicalClassIds) ...<Widget>[
              Container(
                width: double.infinity,
                margin: const EdgeInsets.only(bottom: AppSpacing.cardGap),
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.lg,
                  vertical: AppSpacing.lg,
                ),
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
                child: Row(
                  children: <Widget>[
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: isHealthyClass(classId)
                            ? AppColors.primaryContainer
                            : AppColors.tomatoContainer,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.eco_rounded,
                        size: 20,
                        color: isHealthyClass(classId)
                            ? AppColors.onPrimary
                            : AppColors.onTomatoContainer,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Text(
                        localizedClassName(l10n, classId),
                        style: AppTextStyles.title,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
