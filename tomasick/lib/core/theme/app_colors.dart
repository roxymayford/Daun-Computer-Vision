import 'package:material_ui/material_ui.dart';

/// Semantic color tokens defined in `docs/DESIGN.md` §3.1.
abstract final class AppColors {
  /// Primary screen background — Warm Sand (`#F5EFE6`).
  static const Color background = Color(0xFFF5EFE6);

  /// Surface for cards, bottom sheets, and floating bottom nav (`#FFFFFF`).
  static const Color surface = Color(0xFFFFFFFF);

  /// Muted surface for neutral chips, inputs, and inactive pills — Soft Sand (`#ECE4D7`).
  static const Color surfaceMuted = Color(0xFFECE4D7);

  /// Brand primary Deep Navy (`#162A45`).
  static const Color primary = Color(0xFF162A45);

  /// Soft Blush Pink container for summary hero cards and badges (`#F8D8E3`).
  static const Color primaryContainer = Color(0xFFF8D8E3);

  /// High-contrast foreground on [primary] (`#FFFFFF`).
  static const Color onPrimary = Color(0xFFFFFFFF);

  /// High-contrast foreground on [primaryContainer] — Deep Navy (`#162A45`).
  static const Color onPrimaryContainer = Color(0xFF162A45);

  /// Peony Pink highlight on dark Midnight Navy Bento cards (`#F09BB8`).
  static const Color accentOnDark = Color(0xFFF09BB8);

  /// Primary text and heading color — Deep Midnight Navy (`#132238`).
  static const Color ink = Color(0xFF132238);

  /// Secondary text and caption label color (`#5A6577`).
  static const Color inkMuted = Color(0xFF5A6577);

  /// Faint placeholder and inactive icon color (`#8F98A8`).
  static const Color inkFaint = Color(0xFF8F98A8);

  /// Subtle section divider color (`#E4DDD2`).
  static const Color divider = Color(0xFFE4DDD2);

  /// Semantic Sage Emerald for healthy leaves and safe status (`#2E8555`).
  static const Color healthy = Color(0xFF2E8555);

  /// Bright Sage Mint for healthy indicators on dark Bento cards (`#4CC38A`).
  static const Color healthyOnDark = Color(0xFF4CC38A);

  /// Soft Sage container for healthy badges and empty-attention banners (`#DCF3E6`).
  static const Color healthyContainer = Color(0xFFDCF3E6);

  /// High-contrast foreground on [healthy] (`#FFFFFF`).
  static const Color onHealthy = Color(0xFFFFFFFF);

  /// High-contrast foreground on [healthyContainer] — Deep Sage (`#144329`).
  static const Color onHealthyContainer = Color(0xFF144329);

  /// Semantic tomato red for diseases, warnings, and destructive actions (`#D93B26`).
  static const Color tomato = Color(0xFFD93B26);

  /// Bright Coral-Red for disease indicators on dark Bento cards (`#FF6B5B`).
  static const Color tomatoOnDark = Color(0xFFFF6B5B);

  /// Soft tomato red container (`#FFE1DA`).
  static const Color tomatoContainer = Color(0xFFFFE1DA);

  /// High-contrast foreground on [tomato] (`#FFFFFF`).
  static const Color onTomato = Color(0xFFFFFFFF);

  /// High-contrast foreground on [tomatoContainer] (`#5A1107`).
  static const Color onTomatoContainer = Color(0xFF5A1107);

  /// Semantic amber for uncertain detection tier (`#F2A93B`).
  static const Color amber = Color(0xFFF2A93B);

  /// Soft amber container for uncertain banners and chips (`#FFF0D3`).
  static const Color amberContainer = Color(0xFFFFF0D3);

  /// High-contrast foreground on [amber] and [amberContainer] (`#281800`).
  static const Color onAmber = Color(0xFF281800);

  /// Semi-transparent dark navy scrim for top floating controls over live camera.
  static const Color cameraControlScrim = Color(0xA6132238);

  /// Foreground color on [cameraControlScrim].
  static const Color cameraControlForeground = Color(0xFFFFFFFF);

  /// Dark navy camera backdrop behind viewfinder (`#0C1524`).
  static const Color cameraBackdrop = Color(0xFF0C1524);

  /// Subtle card shadow (`rgba(0,0,0,0.04)`).
  static const Color cardShadow = Color(0x0A000000);

  /// Floating navigation bar shadow (`rgba(0,0,0,0.08)`).
  static const Color navShadow = Color(0x14000000);

  /// Deep Midnight Navy surface for Bento hero cards (`#132238`).
  static const Color bentoDarkSurface = Color(0xFF132238);

  /// Elevated dark navy surface for Bento icon wells and donut tracks (`#1E3250`).
  static const Color bentoDarkSurfaceElevated = Color(0xFF1E3250);

  /// Subtle rim border on dark Bento cards (`rgba(255,255,255,0.10)`).
  static const Color bentoDarkBorder = Color(0x1AFFFFFF);

  /// High-contrast primary foreground on dark Bento cards (`#FFFFFF`).
  static const Color bentoDarkOnSurface = Color(0xFFFFFFFF);

  /// Muted secondary caption foreground on dark Bento cards (`#A8B8CE`).
  static const Color bentoDarkOnSurfaceMuted = Color(0xFFA8B8CE);

  /// Subtle translucent vertical pill silhouette on dark Bento cards (`rgba(255,255,255,0.08)`).
  static const Color bentoDarkDecorBar = Color(0x14FFFFFF);

  /// Soft neutral sand pill bar fill for inactive days in `Trend7dCard` (`#E3DCCF`).
  static const Color barInactive = Color(0xFFE3DCCF);

  /// Subtle full-height vertical sand slot track behind pill bars (`#EFE9DF`).
  static const Color barTrack = Color(0xFFEFE9DF);
}
