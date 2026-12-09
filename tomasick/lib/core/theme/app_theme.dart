import 'package:material_ui/material_ui.dart';

import 'app_colors.dart';
import 'app_spacing.dart';
import 'app_text_styles.dart';

/// Material 3 dark Charcoal theme built strictly from the 3-color palette
/// (`charcoal`, `sand`, `hotPink`) in `docs/DESIGN.md`.
abstract final class AppTheme {
  /// Default theme for tomasick (`AppTheme.light` retained as the single app theme).
  static ThemeData get light {
    final Color sandMuted = AppColors.sand.withAlpha(0xB8);
    final Color sandSurface = AppColors.sand.withAlpha(0x1F);
    final Color sandBorder = AppColors.sand.withAlpha(0x38);
    final Color sandOutline = AppColors.sand.withAlpha(0x47);

    final ColorScheme colorScheme = ColorScheme(
      brightness: Brightness.dark,
      primary: AppColors.hotPink,
      onPrimary: AppColors.charcoal,
      primaryContainer: AppColors.sand,
      onPrimaryContainer: AppColors.charcoal,
      secondary: AppColors.sand,
      onSecondary: AppColors.charcoal,
      error: AppColors.hotPink,
      onError: AppColors.charcoal,
      errorContainer: AppColors.hotPink,
      onErrorContainer: AppColors.charcoal,
      surface: AppColors.charcoal,
      onSurface: AppColors.sand,
      surfaceContainerHighest: sandSurface,
      onSurfaceVariant: sandMuted,
      outline: sandBorder,
    );

    return ThemeData(
      useMaterial3: true,
      fontFamily: AppTextStyles.fontFamily,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: AppColors.charcoal,
      dividerColor: sandBorder,
      textTheme: TextTheme(
        displaySmall: AppTextStyles.display,
        headlineLarge: AppTextStyles.h1,
        headlineMedium: AppTextStyles.h2,
        titleMedium: AppTextStyles.title,
        bodyMedium: AppTextStyles.body,
        bodySmall: AppTextStyles.caption,
        labelMedium: AppTextStyles.caption,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.charcoal,
        foregroundColor: AppColors.sand,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
      ),
      cardTheme: CardThemeData(
        color: AppColors.charcoal,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSpacing.radiusCard),
          side: BorderSide(color: sandBorder),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: AppColors.charcoal,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSpacing.radiusCard),
          side: BorderSide(color: sandOutline),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: sandSurface,
        labelStyle: AppTextStyles.caption.copyWith(color: AppColors.sand),
        side: BorderSide(color: sandBorder),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.hotPink,
          foregroundColor: AppColors.charcoal,
          minimumSize: const Size(
            AppSpacing.minTouchTarget,
            AppSpacing.primaryButtonHeight,
          ),
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xxl),
          textStyle: AppTextStyles.title.copyWith(color: AppColors.charcoal),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          backgroundColor: AppColors.charcoal,
          foregroundColor: AppColors.sand,
          side: BorderSide(color: sandOutline),
          minimumSize: const Size(
            AppSpacing.minTouchTarget,
            AppSpacing.primaryButtonHeight,
          ),
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xxl),
          textStyle: AppTextStyles.title,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
          ),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: AppColors.sand,
        contentTextStyle: AppTextStyles.body.copyWith(
          color: AppColors.charcoal,
        ),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSpacing.radiusSmallCard),
        ),
      ),
    );
  }
}
