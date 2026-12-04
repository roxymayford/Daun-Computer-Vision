import 'package:material_ui/material_ui.dart';

/// Semantic color tokens defined in `docs/DESIGN.md` §3.1.
abstract final class AppColors {
  /// Primary screen background (`#F3F3F1`).
  static const Color background = Color(0xFFF3F3F1);

  /// Surface for cards, bottom sheets, and floating bottom nav (`#FFFFFF`).
  static const Color surface = Color(0xFFFFFFFF);

  /// Muted surface for neutral chips, inputs, and inactive pills (`#F6F6F4`).
  static const Color surfaceMuted = Color(0xFFF6F6F4);

  /// Primary lime accent (`#8CC63F`).
  static const Color primary = Color(0xFF8CC63F);

  /// Soft lime container for summary hero cards and badges (`#C9F08F`).
  static const Color primaryContainer = Color(0xFFC9F08F);

  /// High-contrast foreground on [primary] and [primaryContainer] (`#12210A`).
  static const Color onPrimary = Color(0xFF12210A);

  /// Primary text and heading color (`#121212`).
  static const Color ink = Color(0xFF121212);

  /// Secondary text and caption label color (`#6B6F68`).
  static const Color inkMuted = Color(0xFF6B6F68);

  /// Faint placeholder and inactive icon color (`#A3A7A0`).
  static const Color inkFaint = Color(0xFFA3A7A0);

  /// Subtle section divider color (`#ECECE8`).
  static const Color divider = Color(0xFFECECE8);

  /// Semantic tomato red for diseases, warnings, and destructive actions (`#D93B26`).
  static const Color tomato = Color(0xFFD93B26);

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

  /// Semi-transparent dark scrim for top floating controls over live camera.
  static const Color cameraControlScrim = Color(0xA6121212);

  /// Foreground color on [cameraControlScrim].
  static const Color cameraControlForeground = Color(0xFFFFFFFF);

  /// Dark camera backdrop behind viewfinder.
  static const Color cameraBackdrop = Color(0xFF0E110C);

  /// Subtle card shadow (`rgba(0,0,0,0.04)`).
  static const Color cardShadow = Color(0x0A000000);

  /// Floating navigation bar shadow (`rgba(0,0,0,0.08)`).
  static const Color navShadow = Color(0x14000000);
}
