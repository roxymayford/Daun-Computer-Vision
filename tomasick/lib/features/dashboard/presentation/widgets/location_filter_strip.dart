import 'package:material_ui/material_ui.dart';

import '../../../../app/l10n/app_localizations.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../locations/domain/location_tag.dart';
import '../dashboard_providers.dart';

/// Horizontal plant/bed location filter strip on `SCR-12` (`FR-29`).
///
/// Rendered only when at least one location exists in local storage.
class LocationFilterStrip extends StatelessWidget {
  /// Creates a [LocationFilterStrip].
  const LocationFilterStrip({
    super.key,
    required this.locations,
    required this.activeFilter,
    required this.onSelectFilter,
  });

  /// Saved locations sorted alphabetically.
  final List<LocationTag> locations;

  /// Currently selected filter.
  final DashboardLocationFilter activeFilter;

  /// Callback when a location chip is tapped.
  final ValueChanged<DashboardLocationFilter> onSelectFilter;

  @override
  Widget build(BuildContext context) {
    if (locations.isEmpty) {
      return const SizedBox.shrink();
    }

    final AppLocalizations l10n = AppLocalizations.of(context);
    final List<({String label, DashboardLocationFilter filter})> items =
        <({String label, DashboardLocationFilter filter})>[
          (
            label: l10n.locationFilterAll,
            filter: const DashboardLocationFilter.all(),
          ),
          for (final LocationTag loc in locations)
            (label: loc.name, filter: DashboardLocationFilter.assigned(loc.id)),
          (
            label: l10n.locationFilterNone,
            filter: const DashboardLocationFilter.unassigned(),
          ),
        ];

    return SizedBox(
      height: AppSpacing.minTouchTarget,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.screenPadding,
        ),
        itemCount: items.length,
        separatorBuilder: (_, _) => const SizedBox(width: AppSpacing.sm),
        itemBuilder: (BuildContext context, int index) {
          final ({String label, DashboardLocationFilter filter}) item =
              items[index];
          final bool selected = item.filter == activeFilter;

          return Semantics(
            button: true,
            selected: selected,
            label: item.label,
            child: Material(
              color: selected ? AppColors.hotPink : AppColors.charcoal,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
                side: selected
                    ? BorderSide.none
                    : BorderSide(color: AppColors.sand.withAlpha(0x38)),
              ),
              child: InkWell(
                onTap: () => onSelectFilter(item.filter),
                borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    minHeight: AppSpacing.minTouchTarget,
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.lg,
                      vertical: AppSpacing.md,
                    ),
                    child: Center(
                      child: Text(
                        item.label,
                        style: AppTextStyles.caption.copyWith(
                          color: selected ? AppColors.charcoal : AppColors.sand,
                          fontWeight: selected
                              ? FontWeight.w700
                              : FontWeight.w500,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
