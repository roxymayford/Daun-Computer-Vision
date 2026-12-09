import 'package:material_ui/material_ui.dart';

import '../../../../app/l10n/app_localizations.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/overlapping_card_motion.dart';
import '../../domain/dashboard_summary.dart';

/// 2-column Bento KPI row showing healthy vs needs-attention counts (`SCR-12`).
class DashboardBentoKpiRow extends StatelessWidget {
  /// Creates a [DashboardBentoKpiRow].
  const DashboardBentoKpiRow({
    super.key,
    required this.summary,
    required this.onOpenHealthy,
    required this.onOpenNeedsAttention,
  });

  /// Active dashboard summary metrics.
  final DashboardSummary summary;

  /// Opens `SCR-06` History filtered to healthy scans.
  final VoidCallback onOpenHealthy;

  /// Opens `SCR-06` History filtered to high-severity unhandled scans.
  final VoidCallback onOpenNeedsAttention;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final int attentionCount = summary.needsAttention.length;
    final bool hasAttention = attentionCount > 0;

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Expanded(
            child: _BentoKpiTile(
              backgroundColor: AppColors.sand,
              foregroundColor: AppColors.charcoal,
              subtitleColor: AppColors.charcoal,
              badgeBackground: AppColors.charcoal,
              badgeForeground: AppColors.sand,
              title: l10n.dashboardHealthHealthyLabel,
              countText: '${summary.healthy}',
              subtitle: l10n.dashboardBentoHealthySubtitle,
              onTap: onOpenHealthy,
            ),
          ),
          const SizedBox(width: AppSpacing.cardGap),
          Expanded(
            child: _BentoKpiTile(
              backgroundColor: AppColors.charcoal,
              foregroundColor: AppColors.sand,
              subtitleColor: AppColors.sand.withAlpha(0xB8),
              badgeBackground: hasAttention
                  ? AppColors.hotPink
                  : AppColors.sand.withAlpha(0x1F),
              badgeForeground: hasAttention
                  ? AppColors.charcoal
                  : AppColors.sand,
              title: l10n.dashboardAttentionTitle,
              countText: '$attentionCount',
              subtitle: l10n.dashboardBentoAttentionSubtitle,
              onTap: onOpenNeedsAttention,
            ),
          ),
        ],
      ),
    );
  }
}

class _BentoKpiTile extends StatelessWidget {
  const _BentoKpiTile({
    required this.backgroundColor,
    required this.foregroundColor,
    required this.subtitleColor,
    required this.badgeBackground,
    required this.badgeForeground,
    required this.title,
    required this.countText,
    required this.subtitle,
    required this.onTap,
  });

  final Color backgroundColor;
  final Color foregroundColor;
  final Color subtitleColor;
  final Color badgeBackground;
  final Color badgeForeground;
  final String title;
  final String countText;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(AppSpacing.radiusCard),
        border: backgroundColor == AppColors.charcoal
            ? Border.all(color: AppColors.sand.withAlpha(0x38))
            : null,
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: AppColors.charcoal.withAlpha(0x66),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(AppSpacing.radiusCard),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppSpacing.radiusCard),
          child: Semantics(
            button: true,
            label: '$title $countText $subtitle',
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                minHeight: AppSpacing.minTouchTarget,
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.lg,
                  vertical: AppSpacing.sm,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: Text(
                            title,
                            style: AppTextStyles.caption.copyWith(
                              color: foregroundColor,
                              fontWeight: FontWeight.w700,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        BentoActionBadge(
                          backgroundColor: badgeBackground,
                          iconColor: badgeForeground,
                          size: 24,
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: <Widget>[
                        Text(
                          countText,
                          style: AppTextStyles.h2.copyWith(
                            color: foregroundColor,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: Text(
                            subtitle,
                            style: AppTextStyles.caption.copyWith(
                              color: subtitleColor,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
