import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';

/// Shared Bento surface card styled strictly with `DESIGN.md` Charcoal/Sand tokens.
class AdaptiveSurfaceCard extends StatelessWidget {
  /// Creates an [AdaptiveSurfaceCard].
  const AdaptiveSurfaceCard({
    super.key,
    required this.child,
    this.highlighted = false,
    this.padding = const EdgeInsets.all(AppSpacing.xl),
  });

  /// Card interior content.
  final Widget child;

  /// Uses a 2 px Hot Pink accent border when `true`.
  final bool highlighted;

  /// Internal padding.
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: highlighted
            ? AppColors.hotPink.withAlpha(0x1F)
            : AppColors.charcoal,
        borderRadius: BorderRadius.circular(AppSpacing.radiusCard),
        border: Border.all(
          color: highlighted
              ? AppColors.hotPink
              : AppColors.sand.withAlpha(0x38),
          width: highlighted ? 2 : 1,
        ),
      ),
      child: child,
    );
  }
}

/// Pill badge using verified WCAG contrast pairs (`charcoal` over `sand`/`hotPink`,
/// or `sand` over muted translucent `sand`).
class AdaptiveStatusBadge extends StatelessWidget {
  /// Creates an [AdaptiveStatusBadge].
  const AdaptiveStatusBadge({
    super.key,
    required this.label,
    required this.backgroundColor,
    required this.foregroundColor,
    this.icon,
  });

  /// Short label text.
  final String label;

  /// Pill fill color.
  final Color backgroundColor;

  /// Foreground text and icon color.
  final Color foregroundColor;

  /// Optional leading icon.
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          if (icon != null) ...<Widget>[
            Icon(icon, size: 15, color: foregroundColor),
            const SizedBox(width: AppSpacing.xs),
          ],
          Text(
            label,
            style: AppTextStyles.caption.copyWith(
              color: foregroundColor,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

/// Informational or progress banner styled with `sand.withAlpha(0x2E)`.
class AdaptiveBannerCard extends StatelessWidget {
  /// Creates an [AdaptiveBannerCard].
  const AdaptiveBannerCard({
    super.key,
    required this.icon,
    required this.message,
    this.progressValue,
    this.showProgress = false,
  });

  /// Leading icon.
  final IconData icon;

  /// Descriptive message.
  final String message;

  /// Optional determinate progress value.
  final double? progressValue;

  /// Whether to show an active Hot Pink progress bar beneath [message].
  final bool showProgress;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.sand.withAlpha(0x2E),
        borderRadius: BorderRadius.circular(AppSpacing.radiusSmallCard),
        border: Border.all(color: AppColors.sand.withAlpha(0x38)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Icon(icon, size: 20, color: AppColors.sand),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Text(
                  message,
                  style: AppTextStyles.body.copyWith(color: AppColors.sand),
                ),
              ),
            ],
          ),
          if (showProgress) ...<Widget>[
            const SizedBox(height: AppSpacing.md),
            LinearProgressIndicator(
              value: progressValue,
              color: AppColors.hotPink,
              backgroundColor: AppColors.sand.withAlpha(0x1F),
            ),
          ],
        ],
      ),
    );
  }
}
