import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../../app/l10n/app_localizations.dart';
import '../../../../core/detection/localized_class_name.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../domain/dashboard_summary.dart';

/// Section 5: Top 3 most frequent diseases (`FR-25`).
class TopDiseasesCard extends StatelessWidget {
  /// Creates a [TopDiseasesCard].
  const TopDiseasesCard({
    super.key,
    required this.diseases,
    required this.onOpenDisease,
  });

  /// Ranked disease counts (empty list hides this section).
  final List<DiseaseCount> diseases;

  /// Opens `SCR-05` for the tapped `classId`.
  final ValueChanged<String> onOpenDisease;

  @override
  Widget build(BuildContext context) {
    if (diseases.isEmpty) {
      return const SizedBox.shrink();
    }

    final AppLocalizations l10n = AppLocalizations.of(context);
    int maxCount = 1;
    for (final DiseaseCount item in diseases) {
      maxCount = math.max(maxCount, item.count);
    }

    return Container(
      padding: const EdgeInsets.all(AppSpacing.xl),
      decoration: BoxDecoration(
        color: AppColors.charcoal,
        borderRadius: BorderRadius.circular(AppSpacing.radiusCard),
        border: Border.all(color: AppColors.sand.withAlpha(0x38)),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: AppColors.charcoal.withAlpha(0x66),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(l10n.dashboardTopDiseasesTitle, style: AppTextStyles.title),
          const SizedBox(height: AppSpacing.md),
          for (int i = 0; i < diseases.length; i++) ...<Widget>[
            _TopDiseaseRow(
              rank: i + 1,
              item: diseases[i],
              fraction: (diseases[i].count / maxCount).clamp(0.08, 1.0),
              l10n: l10n,
              onTap: () => onOpenDisease(diseases[i].classId),
            ),
            if (i + 1 < diseases.length)
              Divider(height: 1, color: AppColors.sand.withAlpha(0x38)),
          ],
        ],
      ),
    );
  }
}

class _TopDiseaseRow extends StatelessWidget {
  const _TopDiseaseRow({
    required this.rank,
    required this.item,
    required this.fraction,
    required this.l10n,
    required this.onTap,
  });

  final int rank;
  final DiseaseCount item;
  final double fraction;
  final AppLocalizations l10n;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final String name = localizedClassName(l10n, item.classId);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppSpacing.radiusSmallCard),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: AppSpacing.minTouchTarget),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
          child: Row(
            children: <Widget>[
              Container(
                width: 28,
                height: 28,
                decoration: const BoxDecoration(
                  color: AppColors.hotPink,
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: Text(
                  '$rank',
                  style: AppTextStyles.caption.copyWith(
                    color: AppColors.charcoal,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    Text(
                      name,
                      style: AppTextStyles.body.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(
                        AppSpacing.radiusPill,
                      ),
                      child: Container(
                        height: 6,
                        color: AppColors.sand.withAlpha(0x1F),
                        alignment: Alignment.centerLeft,
                        child: FractionallySizedBox(
                          widthFactor: fraction,
                          child: Container(
                            decoration: BoxDecoration(
                              color: AppColors.hotPink,
                              borderRadius: BorderRadius.circular(
                                AppSpacing.radiusPill,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.sm,
                  vertical: AppSpacing.xs,
                ),
                decoration: BoxDecoration(
                  color: AppColors.sand.withAlpha(0x1F),
                  borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
                ),
                child: Text(
                  l10n.dashboardTopDiseasesCount(item.count),
                  style: AppTextStyles.caption.copyWith(
                    color: AppColors.sand,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              Icon(
                Icons.chevron_right_rounded,
                color: AppColors.sand.withAlpha(0xB8),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
