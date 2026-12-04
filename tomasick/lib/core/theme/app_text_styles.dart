import 'package:material_ui/material_ui.dart';

import 'app_colors.dart';

/// Typography scale defined in `docs/DESIGN.md` §3.2 using bundled `PlusJakartaSans`.
abstract final class AppTextStyles {
  /// Bundled offline font family.
  static const String fontFamily = 'PlusJakartaSans';

  /// 36 / 40 ExtraBold (`-0.5` letter spacing) for onboarding headlines.
  static const TextStyle display = TextStyle(
    fontFamily: fontFamily,
    fontSize: 36,
    height: 40 / 36,
    fontWeight: FontWeight.w800,
    fontVariations: <FontVariation>[FontVariation('wght', 800)],
    letterSpacing: -0.5,
    color: AppColors.ink,
  );

  /// 28 / 34 Bold for main screen titles.
  static const TextStyle h1 = TextStyle(
    fontFamily: fontFamily,
    fontSize: 28,
    height: 34 / 28,
    fontWeight: FontWeight.w700,
    fontVariations: <FontVariation>[FontVariation('wght', 700)],
    color: AppColors.ink,
  );

  /// 22 / 28 Bold for hero summary card titles.
  static const TextStyle h2 = TextStyle(
    fontFamily: fontFamily,
    fontSize: 22,
    height: 28 / 22,
    fontWeight: FontWeight.w700,
    fontVariations: <FontVariation>[FontVariation('wght', 700)],
    color: AppColors.ink,
  );

  /// 18 / 24 SemiBold for card titles, section subheadings, and sheet titles.
  static const TextStyle title = TextStyle(
    fontFamily: fontFamily,
    fontSize: 18,
    height: 24 / 18,
    fontWeight: FontWeight.w600,
    fontVariations: <FontVariation>[FontVariation('wght', 600)],
    color: AppColors.ink,
  );

  /// 15 / 22 Regular for readable body copy.
  static const TextStyle body = TextStyle(
    fontFamily: fontFamily,
    fontSize: 15,
    height: 22 / 15,
    fontWeight: FontWeight.w400,
    fontVariations: <FontVariation>[FontVariation('wght', 400)],
    color: AppColors.ink,
  );

  /// 12 / 16 Medium for status chips, tab labels, and metadata.
  static const TextStyle caption = TextStyle(
    fontFamily: fontFamily,
    fontSize: 12,
    height: 16 / 12,
    fontWeight: FontWeight.w500,
    fontVariations: <FontVariation>[FontVariation('wght', 500)],
    color: AppColors.inkMuted,
  );

  /// 32 / 36 Bold for large statistic figures.
  static const TextStyle numberL = TextStyle(
    fontFamily: fontFamily,
    fontSize: 32,
    height: 36 / 32,
    fontWeight: FontWeight.w700,
    fontVariations: <FontVariation>[FontVariation('wght', 700)],
    color: AppColors.ink,
  );
}
