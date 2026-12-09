import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/l10n/app_localizations.dart';
import '../../../../core/detection/localized_class_name.dart';
import '../../../../core/errors/failure.dart';
import '../../../../core/errors/result.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../disease_info/domain/disease_info.dart';
import '../../../disease_info/presentation/disease_providers.dart';

/// Displays weather-related diseases as circular icons with an inline
/// expandable description panel (`SCR-12`, `FR-31`).
class WeatherDiseaseIconRow extends ConsumerStatefulWidget {
  /// Creates a [WeatherDiseaseIconRow].
  const WeatherDiseaseIconRow({
    super.key,
    required this.relatedClassIds,
    this.onOpenDisease,
  });

  /// Canonical class IDs associated with the current weather risk level.
  final List<String> relatedClassIds;

  /// Navigates to `SCR-05` Disease Detail when the detail CTA is tapped.
  final ValueChanged<String>? onOpenDisease;

  @override
  ConsumerState<WeatherDiseaseIconRow> createState() =>
      _WeatherDiseaseIconRowState();
}

class _WeatherDiseaseIconRowState extends ConsumerState<WeatherDiseaseIconRow> {
  static const int _maxCollapsedIcons = 3;

  bool _expandedAll = false;
  String? _selectedClassId;

  @override
  void didUpdateWidget(covariant WeatherDiseaseIconRow oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_selectedClassId != null &&
        !widget.relatedClassIds.contains(_selectedClassId)) {
      _selectedClassId = null;
    }
    if (widget.relatedClassIds.length <= _maxCollapsedIcons && _expandedAll) {
      _expandedAll = false;
    }
  }

  void _toggleClass(String classId) {
    setState(() {
      _selectedClassId = _selectedClassId == classId ? null : classId;
    });
  }

  @override
  Widget build(BuildContext context) {
    final List<String> ids = widget.relatedClassIds;
    if (ids.isEmpty) {
      return const SizedBox.shrink();
    }

    final AppLocalizations l10n = AppLocalizations.of(context);
    final bool disableAnimations = MediaQuery.disableAnimationsOf(context);
    final Duration animDuration = disableAnimations
        ? Duration.zero
        : AppSpacing.transitionDuration;

    // Preload disease entries so tapping an icon renders its details right away.
    final AsyncValue<Result<List<DiseaseInfo>, Failure>> diseasesAsync = ref
        .watch(diseaseListProvider);

    final bool hasOverflow = ids.length > _maxCollapsedIcons;
    final bool showMoreButton = hasOverflow && !_expandedAll;
    final List<String> visibleIds = showMoreButton
        ? ids.take(_maxCollapsedIcons).toList(growable: false)
        : ids;

    final DiseaseInfo? selectedInfo = _findSelectedInfo(
      diseasesAsync,
      _selectedClassId,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        AnimatedSize(
          duration: animDuration,
          curve: Curves.easeOutCubic,
          alignment: Alignment.topLeft,
          child: Wrap(
            spacing: AppSpacing.md,
            runSpacing: AppSpacing.sm,
            children: <Widget>[
              for (final String classId in visibleIds)
                _DiseaseIconTile(
                  tileKey: Key('weather-disease-icon-$classId'),
                  visual: _visualForClass(classId),
                  shortLabel: _shortDiseaseLabel(l10n, classId),
                  semanticLabel: localizedClassName(l10n, classId),
                  selected: _selectedClassId == classId,
                  onTap: () => _toggleClass(classId),
                ),
              if (showMoreButton)
                _DiseaseMoreTile(
                  tileKey: const Key('weather-disease-more'),
                  label: l10n.weatherDiseaseMoreLabel,
                  semanticLabel: l10n.weatherDiseaseMoreSemantic,
                  onTap: () => setState(() => _expandedAll = true),
                ),
            ],
          ),
        ),
        AnimatedSize(
          duration: animDuration,
          curve: Curves.easeOutCubic,
          alignment: Alignment.topCenter,
          child: _selectedClassId == null
              ? const SizedBox.shrink()
              : Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.md),
                  child: _DiseaseDescriptionPanel(
                    classId: _selectedClassId!,
                    l10n: l10n,
                    diseaseInfo: selectedInfo,
                    isLoading: diseasesAsync.isLoading,
                    onOpenDetail: widget.onOpenDisease == null
                        ? null
                        : () => widget.onOpenDisease!(_selectedClassId!),
                  ),
                ),
        ),
      ],
    );
  }

  DiseaseInfo? _findSelectedInfo(
    AsyncValue<Result<List<DiseaseInfo>, Failure>> diseasesAsync,
    String? classId,
  ) {
    if (classId == null) return null;
    final Result<List<DiseaseInfo>, Failure>? result =
        diseasesAsync.asData?.value;
    if (result is! Success<List<DiseaseInfo>, Failure>) return null;
    for (final DiseaseInfo entry in result.value) {
      if (entry.classId == classId) {
        return entry;
      }
    }
    return null;
  }
}

class _DiseaseIconTile extends StatelessWidget {
  const _DiseaseIconTile({
    required this.tileKey,
    required this.visual,
    required this.shortLabel,
    required this.semanticLabel,
    required this.selected,
    required this.onTap,
  });

  final Key tileKey;
  final _DiseaseVisual visual;
  final String shortLabel;
  final String semanticLabel;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: semanticLabel,
      child: InkWell(
        key: tileKey,
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppSpacing.radiusSmallCard),
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minWidth: AppSpacing.minTouchTarget,
            minHeight: AppSpacing.minTouchTarget,
          ),
          child: SizedBox(
            width: 72,
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.xs,
                vertical: AppSpacing.xs,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Container(
                    width: AppSpacing.minTouchTarget,
                    height: AppSpacing.minTouchTarget,
                    decoration: BoxDecoration(
                      color: visual.background,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: selected
                            ? AppColors.hotPink
                            : Colors.transparent,
                        width: 2.5,
                      ),
                    ),
                    alignment: Alignment.center,
                    child: Icon(
                      visual.icon,
                      size: 22,
                      color: visual.foreground,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    shortLabel,
                    style: AppTextStyles.caption.copyWith(
                      color: selected
                          ? AppColors.sand
                          : AppColors.sand.withAlpha(0xB8),
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    ),
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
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

class _DiseaseMoreTile extends StatelessWidget {
  const _DiseaseMoreTile({
    required this.tileKey,
    required this.label,
    required this.semanticLabel,
    required this.onTap,
  });

  final Key tileKey;
  final String label;
  final String semanticLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: semanticLabel,
      child: InkWell(
        key: tileKey,
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppSpacing.radiusSmallCard),
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minWidth: AppSpacing.minTouchTarget,
            minHeight: AppSpacing.minTouchTarget,
          ),
          child: SizedBox(
            width: 72,
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.xs,
                vertical: AppSpacing.xs,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Container(
                    width: AppSpacing.minTouchTarget,
                    height: AppSpacing.minTouchTarget,
                    decoration: BoxDecoration(
                      color: AppColors.sand.withAlpha(0x1F),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: AppColors.sand.withAlpha(0x38),
                        width: 1.5,
                      ),
                    ),
                    alignment: Alignment.center,
                    child: const Icon(
                      Icons.more_horiz_rounded,
                      size: 22,
                      color: AppColors.sand,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    label,
                    style: AppTextStyles.caption.copyWith(
                      color: AppColors.sand.withAlpha(0xB8),
                    ),
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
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

class _DiseaseDescriptionPanel extends StatelessWidget {
  const _DiseaseDescriptionPanel({
    required this.classId,
    required this.l10n,
    required this.diseaseInfo,
    required this.isLoading,
    required this.onOpenDetail,
  });

  final String classId;
  final AppLocalizations l10n;
  final DiseaseInfo? diseaseInfo;
  final bool isLoading;
  final VoidCallback? onOpenDetail;

  @override
  Widget build(BuildContext context) {
    final String fullName = localizedClassName(l10n, classId);
    final DiseaseInfo? info = diseaseInfo;

    return Container(
      key: Key('weather-disease-panel-$classId'),
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.sand.withAlpha(0x1F),
        borderRadius: BorderRadius.circular(AppSpacing.radiusSmallCard),
        border: Border.all(color: AppColors.sand.withAlpha(0x38)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            fullName,
            style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w700),
          ),
          if (info != null) ...<Widget>[
            const SizedBox(height: AppSpacing.xs),
            Text(info.cause, style: AppTextStyles.body),
            if (info.symptoms.isNotEmpty) ...<Widget>[
              const SizedBox(height: AppSpacing.sm),
              Text(
                l10n.weatherDiseaseSymptomsLabel,
                style: AppTextStyles.caption.copyWith(
                  color: AppColors.sand.withAlpha(0xB8),
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              for (final String symptom in info.symptoms.take(2))
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Padding(
                        padding: const EdgeInsets.only(top: 7),
                        child: Container(
                          width: 5,
                          height: 5,
                          decoration: BoxDecoration(
                            color: AppColors.sand.withAlpha(0xB8),
                            shape: BoxShape.circle,
                          ),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Text(
                          symptom,
                          style: AppTextStyles.caption.copyWith(
                            color: AppColors.sand,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ] else if (isLoading) ...<Widget>[
            const SizedBox(height: AppSpacing.sm),
            const SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: AppColors.hotPink,
              ),
            ),
          ],
          if (onOpenDetail != null) ...<Widget>[
            const SizedBox(height: AppSpacing.sm),
            TextButton.icon(
              onPressed: onOpenDetail,
              iconAlignment: IconAlignment.end,
              style: TextButton.styleFrom(
                backgroundColor: AppColors.sand,
                foregroundColor: AppColors.charcoal,
                minimumSize: const Size(
                  AppSpacing.minTouchTarget,
                  AppSpacing.minTouchTarget,
                ),
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: AppSpacing.xs,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
                ),
              ),
              icon: const Icon(Icons.arrow_forward_rounded, size: 16),
              label: Text(
                l10n.weatherDiseaseSeeDetail,
                style: AppTextStyles.caption.copyWith(
                  color: AppColors.charcoal,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _DiseaseVisual {
  const _DiseaseVisual({
    required this.icon,
    required this.background,
    required this.foreground,
  });

  final IconData icon;
  final Color background;
  final Color foreground;
}

_DiseaseVisual _visualForClass(String classId) {
  return switch (classId) {
    'late_blight' => const _DiseaseVisual(
      icon: Icons.water_drop_rounded,
      background: AppColors.hotPink,
      foreground: AppColors.charcoal,
    ),
    'early_blight' => _DiseaseVisual(
      icon: Icons.adjust_rounded,
      background: AppColors.sand.withAlpha(0x2E),
      foreground: AppColors.sand,
    ),
    'septoria_spot' => _DiseaseVisual(
      icon: Icons.grain_rounded,
      background: AppColors.sand.withAlpha(0x2E),
      foreground: AppColors.sand,
    ),
    'bacterial_spot' => _DiseaseVisual(
      icon: Icons.coronavirus_rounded,
      background: AppColors.sand.withAlpha(0x2E),
      foreground: AppColors.sand,
    ),
    'leaf_mold' => _DiseaseVisual(
      icon: Icons.cloud_rounded,
      background: AppColors.sand.withAlpha(0x2E),
      foreground: AppColors.sand,
    ),
    'mosaic_virus' => const _DiseaseVisual(
      icon: Icons.grid_view_rounded,
      background: AppColors.hotPink,
      foreground: AppColors.charcoal,
    ),
    'yellow_leaf_curl' => const _DiseaseVisual(
      icon: Icons.cyclone_rounded,
      background: AppColors.hotPink,
      foreground: AppColors.charcoal,
    ),
    'spotted_spider_mites' => _DiseaseVisual(
      icon: Icons.pest_control_rounded,
      background: AppColors.sand.withAlpha(0x2E),
      foreground: AppColors.sand,
    ),
    'target_spot' => _DiseaseVisual(
      icon: Icons.track_changes_rounded,
      background: AppColors.sand.withAlpha(0x2E),
      foreground: AppColors.sand,
    ),
    _ => const _DiseaseVisual(
      icon: Icons.eco_rounded,
      background: AppColors.sand,
      foreground: AppColors.charcoal,
    ),
  };
}

String _shortDiseaseLabel(AppLocalizations l10n, String classId) {
  final String full = localizedClassName(l10n, classId);
  final int parenIdx = full.indexOf(' (');
  if (parenIdx > 0) {
    return full.substring(0, parenIdx).trim();
  }
  return full;
}
