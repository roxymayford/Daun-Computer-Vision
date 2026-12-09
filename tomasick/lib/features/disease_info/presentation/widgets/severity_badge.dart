import 'package:material_ui/material_ui.dart';

import '../../../../app/l10n/app_localizations.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../domain/disease_info.dart';

/// Semantic colors, icon, and label resolved for a [DiseaseSeverity].
class SeverityStyle {
  /// Creates a [SeverityStyle].
  const SeverityStyle({
    required this.background,
    required this.foreground,
    required this.icon,
    required this.label,
  });

  /// Container fill color.
  final Color background;

  /// High-contrast foreground color.
  final Color foreground;

  /// Semantic rounded icon paired with color.
  final IconData icon;

  /// Localized Indonesian severity label.
  final String label;
}

/// Resolves semantic styling for [severity] using `DESIGN.md` tokens.
SeverityStyle severityStyleFor(
  AppLocalizations l10n,
  DiseaseSeverity severity,
) {
  return switch (severity) {
    DiseaseSeverity.none => SeverityStyle(
      background: AppColors.healthyContainer,
      foreground: AppColors.onHealthyContainer,
      icon: Icons.check_circle_outline_rounded,
      label: l10n.diseaseSeverityNone,
    ),
    DiseaseSeverity.low => SeverityStyle(
      background: AppColors.amberContainer,
      foreground: AppColors.onAmber,
      icon: Icons.info_outline_rounded,
      label: l10n.diseaseSeverityLow,
    ),
    DiseaseSeverity.medium => SeverityStyle(
      background: AppColors.amberContainer,
      foreground: AppColors.onAmber,
      icon: Icons.warning_amber_rounded,
      label: l10n.diseaseSeverityMedium,
    ),
    DiseaseSeverity.high => SeverityStyle(
      background: AppColors.tomatoContainer,
      foreground: AppColors.onTomatoContainer,
      icon: Icons.priority_high_rounded,
      label: l10n.diseaseSeverityHigh,
    ),
  };
}

/// Pill chip showing both icon and localized severity label (`DESIGN.md` §3.1).
class SeverityBadge extends StatelessWidget {
  /// Creates a [SeverityBadge].
  const SeverityBadge({
    super.key,
    required this.severity,
    this.compact = false,
  });

  /// Condition severity tier.
  final DiseaseSeverity severity;

  /// When `true`, omits the `"Tingkat risiko: "` prefix for dense list cards.
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final SeverityStyle style = severityStyleFor(l10n, severity);
    final String text = compact || severity == DiseaseSeverity.none
        ? style.label
        : l10n.diseaseSeverityLabel(style.label);

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? AppSpacing.sm : AppSpacing.md,
        vertical: compact ? AppSpacing.xs : AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: style.background,
        borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(style.icon, size: 16, color: style.foreground),
          const SizedBox(width: AppSpacing.xs),
          Flexible(
            child: Text(
              text,
              style: AppTextStyles.caption.copyWith(
                color: style.foreground,
                fontWeight: FontWeight.w600,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}
