import 'dart:io';

import 'package:material_ui/material_ui.dart';

import '../../../../app/l10n/app_localizations.dart';
import '../../../../core/detection/class_ids.dart';
import '../../../../core/detection/confidence_tier.dart';
import '../../../../core/detection/localized_class_name.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/overlapping_card_motion.dart';
import '../../../disease_info/domain/disease_info.dart';
import '../../../disease_info/presentation/widgets/severity_badge.dart';
import '../../../history/domain/history_formatters.dart';
import '../../../history/domain/scan_record.dart';

/// Section 2: Latest scan Bento card on `SCR-12` Beranda (`FR-25`).
class LatestScanCard extends StatelessWidget {
  /// Creates a [LatestScanCard].
  const LatestScanCard({
    super.key,
    required this.scan,
    required this.diseaseInfo,
    required this.onOpenDetail,
    required this.onOpenDiseaseInfo,
  });

  /// Latest scan record.
  final ScanRecord scan;

  /// Optional metadata from `diseases.json` for `scan.primaryClassId`.
  final DiseaseInfo? diseaseInfo;

  /// Opens `SCR-06a` detail view for [scan].
  final VoidCallback onOpenDetail;

  /// Opens `SCR-05` Info Penyakit for `scan.primaryClassId`.
  final VoidCallback onOpenDiseaseInfo;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final String nameId =
        diseaseInfo?.nameId ?? localizedClassName(l10n, scan.primaryClassId);
    final String? nameCommon = diseaseInfo?.nameCommon;
    final bool isUncertain = scan.tier != ConfidenceTier.confident;
    final bool isHealthy = isHealthyClass(scan.primaryClassId);

    return Container(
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
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(AppSpacing.radiusCard),
        child: InkWell(
          onTap: onOpenDetail,
          borderRadius: BorderRadius.circular(AppSpacing.radiusCard),
          child: Semantics(
            button: true,
            label: l10n.dashboardLatestOpenSemantic,
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: Text(
                          l10n.dashboardLatestTitle,
                          style: AppTextStyles.caption.copyWith(
                            color: AppColors.sand.withAlpha(0xB8),
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      OutlinedButton(
                        onPressed: onOpenDiseaseInfo,
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(
                            AppSpacing.minTouchTarget,
                            34,
                          ),
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.md,
                            vertical: AppSpacing.xs,
                          ),
                          textStyle: AppTextStyles.caption.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        child: Text(
                          isHealthy
                              ? l10n.dashboardLatestCareButton
                              : l10n.dashboardLatestTreatButton,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: <Widget>[
                      _LatestThumbnail(path: scan.resolvedThumbPath),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              nameId,
                              style: AppTextStyles.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            if (nameCommon != null &&
                                nameCommon.isNotEmpty) ...<Widget>[
                              const SizedBox(height: 1),
                              Text(
                                nameCommon,
                                style: AppTextStyles.caption,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                            const SizedBox(height: AppSpacing.xs),
                            Wrap(
                              spacing: AppSpacing.sm,
                              runSpacing: AppSpacing.xs,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: <Widget>[
                                if (isUncertain)
                                  _UncertainBadge(
                                    label: l10n.historyStatusUncertain,
                                  )
                                else if (diseaseInfo != null)
                                  SeverityBadge(
                                    severity: diseaseInfo!.severity,
                                    compact: true,
                                  ),
                                Text(
                                  formatIndonesianDateTime(scan.createdAt),
                                  style: AppTextStyles.caption,
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      BentoActionBadge(
                        backgroundColor: AppColors.sand.withAlpha(0x1F),
                        iconColor: AppColors.sand,
                        size: 28,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _LatestThumbnail extends StatelessWidget {
  const _LatestThumbnail({required this.path});

  final String path;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppSpacing.radiusSmallCard),
      child: Container(
        width: 56,
        height: 56,
        color: AppColors.sand.withAlpha(0x1F),
        child: Image.file(
          File(path),
          width: 56,
          height: 56,
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => Center(
            child: Icon(
              Icons.eco_rounded,
              color: AppColors.sand.withAlpha(0xB8),
              size: 26,
            ),
          ),
        ),
      ),
    );
  }
}

class _UncertainBadge extends StatelessWidget {
  const _UncertainBadge({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: AppColors.sand.withAlpha(0x2E),
        borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          const Icon(
            Icons.help_outline_rounded,
            size: 16,
            color: AppColors.sand,
          ),
          const SizedBox(width: AppSpacing.xs),
          Text(
            label,
            style: AppTextStyles.caption.copyWith(
              color: AppColors.sand,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
