import 'package:material_ui/material_ui.dart';

/// Strict 3-color design token palette defined in `docs/DESIGN.md` §3.1:
/// [charcoal] (`#1E1E1C`), [sand] (`#D8CBB3`), and [hotPink] (`#FF3D8B`).
abstract final class AppColors {
  /// Primary Charcoal canvas and high-contrast foreground (`#1E1E1C`).
  static const Color charcoal = Color(0xFF1E1E1C);

  /// Warm Sand text, card surface accents, and healthy status (`#D8CBB3`).
  static const Color sand = Color(0xFFD8CBB3);

  /// Hot Pink primary actions, active states, and warning/disease accent (`#FF3D8B`).
  static const Color hotPink = Color(0xFFFF3D8B);
}
