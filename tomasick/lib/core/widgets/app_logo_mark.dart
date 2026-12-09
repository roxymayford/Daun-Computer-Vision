import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';

/// App logo mark rendered from the launcher icon asset (`assets/icon/icon_1024.png`).
class AppLogoMark extends StatelessWidget {
  /// Creates an [AppLogoMark].
  const AppLogoMark({
    super.key,
    this.size = 56,
    this.borderRadius = AppSpacing.radiusSmallCard,
    this.showBorder = true,
    this.semanticLabel,
  });

  /// Asset path for the raster app icon.
  static const String assetPath = 'assets/icon/icon_1024.png';

  /// Bounding width and height in logical pixels.
  final double size;

  /// Corner radius for the logo frame.
  final double borderRadius;

  /// Whether to draw a subtle sand border frame.
  final bool showBorder;

  /// Optional semantic label; when null, the image is treated as decorative.
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final BorderRadius radius = BorderRadius.circular(borderRadius);
    final Widget image = Image.asset(
      assetPath,
      width: size,
      height: size,
      fit: BoxFit.cover,
      filterQuality: FilterQuality.medium,
      semanticLabel: semanticLabel,
    );

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: radius,
        border: showBorder
            ? Border.all(color: AppColors.sand.withAlpha(0x38))
            : null,
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: semanticLabel == null ? ExcludeSemantics(child: image) : image,
      ),
    );
  }
}
