import 'package:material_ui/material_ui.dart';

/// Semantic color tokens defined in `docs/DESIGN.md` §3.1.
abstract final class AppColors {
  /// Primary screen background — Light Warm Sand (`#F3EDE2`).
  static const Color background = Color(0xFFF3EDE2);

  /// Surface for cards, bottom sheets, and floating bottom nav (`#FFFFFF`).
  static const Color surface = Color(0xFFFFFFFF);

  /// Muted surface for neutral chips, inputs, and inactive pills — Warm Sand (`#E7DEC9`).
  static const Color surfaceMuted = Color(0xFFE7DEC9);

  /// Brand primary Hot Pink (`#FF3D8B`).
  static const Color primary = Color(0xFFFF3D8B);

  /// Soft Hot Pink container for summary hero cards and badges (`#FFD8E8`).
  static const Color primaryContainer = Color(0xFFFFD8E8);

  /// High-contrast foreground on [primary] — Charcoal (`#1E1E1C`).
  static const Color onPrimary = Color(0xFF1E1E1C);

  /// High-contrast foreground on [primaryContainer] — Charcoal (`#1E1E1C`).
  static const Color onPrimaryContainer = Color(0xFF1E1E1C);

  /// Hot Pink highlight on dark Charcoal Bento cards (`#FF3D8B`).
  static const Color accentOnDark = Color(0xFFFF3D8B);

  /// Primary text and heading color — Charcoal (`#1E1E1C`).
  static const Color ink = Color(0xFF1E1E1C);

  /// Secondary text and caption label color (`#5C584F`).
  static const Color inkMuted = Color(0xFF5C584F);

  /// Faint placeholder and inactive icon color (`#8E887B`).
  static const Color inkFaint = Color(0xFF8E887B);

  /// Subtle section divider color — Sand (`#D8CBB3`).
  static const Color divider = Color(0xFFD8CBB3);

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

  /// Semi-transparent Charcoal scrim for top floating controls over live camera.
  static const Color cameraControlScrim = Color(0xA61E1E1C);

  /// Foreground color on [cameraControlScrim].
  static const Color cameraControlForeground = Color(0xFFFFFFFF);

  /// Deep Charcoal camera backdrop behind viewfinder (`#141412`).
  static const Color cameraBackdrop = Color(0xFF141412);

  /// Subtle card shadow (`rgba(0,0,0,0.04)`).
  static const Color cardShadow = Color(0x0A000000);

  /// Floating navigation bar shadow (`rgba(0,0,0,0.08)`).
  static const Color navShadow = Color(0x14000000);

  /// Charcoal surface for Bento hero cards (`#1E1E1C`).
  static const Color bentoDarkSurface = Color(0xFF1E1E1C);

  /// Elevated Charcoal surface for Bento icon wells and donut tracks (`#2D2D2A`).
  static const Color bentoDarkSurfaceElevated = Color(0xFF2D2D2A);

  /// Subtle rim border on dark Bento cards (`rgba(255,255,255,0.10)`).
  static const Color bentoDarkBorder = Color(0x1AFFFFFF);

  /// High-contrast primary foreground on dark Bento cards (`#FFFFFF`).
  static const Color bentoDarkOnSurface = Color(0xFFFFFFFF);

  /// Muted secondary caption foreground on dark Bento cards — Sand (`#D8CBB3`).
  static const Color bentoDarkOnSurfaceMuted = Color(0xFFD8CBB3);

  /// Subtle translucent vertical pill silhouette on dark Bento cards (`rgba(255,255,255,0.08)`).
  static const Color bentoDarkDecorBar = Color(0x14FFFFFF);

  /// Sand pill bar fill for inactive days in `Trend7dCard` (`#D8CBB3`).
  static const Color barInactive = Color(0xFFD8CBB3);

  /// Subtle full-height vertical sand slot track behind pill bars (`#EDE5D6`).
  static const Color barTrack = Color(0xFFEDE5D6);
}
