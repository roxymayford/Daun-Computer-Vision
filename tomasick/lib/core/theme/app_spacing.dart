/// Spacing, radius, sizing, and motion constants defined in `docs/DESIGN.md` §3.3–3.4.
abstract final class AppSpacing {
  /// 4 dp spacing unit.
  static const double xs = 4;

  /// 8 dp spacing unit.
  static const double sm = 8;

  /// 12 dp spacing unit (inter-card gap).
  static const double md = 12;

  /// 16 dp spacing unit.
  static const double lg = 16;

  /// 20 dp spacing unit (horizontal screen padding).
  static const double xl = 20;

  /// 24 dp spacing unit.
  static const double xxl = 24;

  /// 32 dp spacing unit.
  static const double xxxl = 32;

  /// Horizontal screen padding (`20 dp`).
  static const double screenPadding = 20;

  /// Gap between cards (`12 dp`).
  static const double cardGap = 12;

  /// Main card corner radius (`24 dp`).
  static const double radiusCard = 24;

  /// Small card and input corner radius (`16 dp`).
  static const double radiusSmallCard = 16;

  /// Bottom sheet top corner radius (`28 dp`).
  static const double radiusSheetTop = 28;

  /// Bounding box corner radius (`8 dp`).
  static const double radiusBox = 8;

  /// Pill shape radius (`999 dp`).
  static const double radiusPill = 999;

  /// Primary action button height (`56 dp`).
  static const double primaryButtonHeight = 56;

  /// Floating bottom navigation bar height (`64 dp`).
  static const double navHeight = 64;

  /// Center Scan FAB diameter (`64 dp`).
  static const double navFabSize = 64;

  /// Upward offset of the center Scan FAB above the bottom nav bar (`16 dp`).
  static const double navFabRaise = 16;

  /// Minimum interactive touch target (`48 dp`).
  static const double minTouchTarget = 48;

  /// Stroke width for primary / top-3 detection boxes (`3 px`).
  static const double boxStrokeMajor = 3.0;

  /// Stroke width for secondary detection boxes (`1.5 px`).
  static const double boxStrokeMinor = 1.5;

  /// Stroke width for the camera guide frame (`2 px`).
  static const double guideFrameStroke = 2.0;

  /// Standard UI transition duration (`240 ms`).
  static const Duration transitionDuration = Duration(milliseconds: 240);

  /// Live detection box update limit (`120 ms`).
  static const Duration boxTransitionDuration = Duration(milliseconds: 120);
}
