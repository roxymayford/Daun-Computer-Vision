import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/l10n/app_localizations.dart';
import '../../../core/errors/failure.dart';
import '../../../core/errors/result.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';
import '../data/drift_location_repository.dart';
import '../domain/location_repository.dart';
import '../domain/location_tag.dart';
import 'location_providers.dart';

/// Explicit choice returned by [showLocationPickerSheet].
///
/// Distinguish choosing "Tanpa lokasi" (`locationId == null`) from dismissing
/// the sheet (`Future<LocationSelectionResult?>` resolves to `null`).
class LocationSelectionResult {
  /// Creates a [LocationSelectionResult].
  const LocationSelectionResult(this.locationId, {this.locationName});

  /// Selected location ID, or `null` for unassigned ("Tanpa lokasi").
  final int? locationId;

  /// Display name of [locationId], or `null` when unassigned.
  final String? locationName;
}

/// Opens a modal bottom sheet to assign, create, rename, or delete plant
/// location tags (`FR-29`, `TC-36`).
Future<LocationSelectionResult?> showLocationPickerSheet(
  BuildContext context, {
  required int? selectedLocationId,
}) {
  return showModalBottomSheet<LocationSelectionResult>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (BuildContext sheetContext) {
      return LocationPickerSheet(selectedLocationId: selectedLocationId);
    },
  );
}

/// Modal bottom sheet listing plant/bed locations with inline creation and
/// management actions (`FR-29`).
class LocationPickerSheet extends ConsumerStatefulWidget {
  /// Creates a [LocationPickerSheet].
  const LocationPickerSheet({super.key, required this.selectedLocationId});

  /// Currently assigned location ID (`null` when unassigned).
  final int? selectedLocationId;

  @override
  ConsumerState<LocationPickerSheet> createState() =>
      _LocationPickerSheetState();
}

class _LocationPickerSheetState extends ConsumerState<LocationPickerSheet> {
  final TextEditingController _createController = TextEditingController();
  bool _isBusy = false;
  String? _validationError;

  @override
  void dispose() {
    _createController.dispose();
    super.dispose();
  }

  String? _validateInput(AppLocalizations l10n, String raw) {
    final String trimmed = raw.trim();
    if (trimmed.isEmpty) {
      return l10n.locationEmptyValidation;
    }
    if (trimmed.length > maxLocationNameLength) {
      return l10n.locationTooLongValidation;
    }
    return null;
  }

  Future<void> _createLocation(AppLocalizations l10n) async {
    if (_isBusy) return;
    final String? error = _validateInput(l10n, _createController.text);
    if (error != null) {
      setState(() => _validationError = error);
      return;
    }

    setState(() {
      _isBusy = true;
      _validationError = null;
    });

    final Result<LocationTag, Failure> res = await ref
        .read(locationRepositoryProvider)
        .createLocation(_createController.text);

    if (!mounted) return;
    res.when(
      success: (LocationTag created) {
        Navigator.of(
          context,
        ).pop(LocationSelectionResult(created.id, locationName: created.name));
      },
      failure: (Failure failure) {
        setState(() {
          _isBusy = false;
          _validationError = failure.message;
        });
      },
    );
  }

  Future<void> _renameLocation(
    AppLocalizations l10n,
    LocationTag location,
  ) async {
    final TextEditingController controller = TextEditingController(
      text: location.name,
    );
    String? dialogError;

    final String? nextName = await showDialog<String>(
      context: context,
      builder: (BuildContext dialogContext) {
        return StatefulBuilder(
          builder: (BuildContext ctx, StateSetter setDialogState) {
            return AlertDialog(
              title: Text(l10n.locationRenameTitle),
              content: TextField(
                controller: controller,
                autofocus: true,
                maxLength: maxLocationNameLength,
                decoration: InputDecoration(
                  hintText: l10n.locationCreateHint,
                  errorText: dialogError,
                ),
                onSubmitted: (_) {
                  final String? err = _validateInput(l10n, controller.text);
                  if (err != null) {
                    setDialogState(() => dialogError = err);
                    return;
                  }
                  Navigator.of(dialogContext).pop(controller.text.trim());
                },
              ),
              actions: <Widget>[
                TextButton(
                  onPressed: () => Navigator.of(dialogContext).pop(),
                  child: Text(l10n.historyDeleteCancel),
                ),
                FilledButton(
                  onPressed: () {
                    final String? err = _validateInput(l10n, controller.text);
                    if (err != null) {
                      setDialogState(() => dialogError = err);
                      return;
                    }
                    Navigator.of(dialogContext).pop(controller.text.trim());
                  },
                  child: Text(l10n.locationRenameConfirm),
                ),
              ],
            );
          },
        );
      },
    );
    controller.dispose();

    if (nextName == null || !mounted) return;
    setState(() {
      _isBusy = true;
      _validationError = null;
    });

    final Result<void, Failure> res = await ref
        .read(locationRepositoryProvider)
        .renameLocation(location.id, nextName);
    if (!mounted) return;
    setState(() {
      _isBusy = false;
      res.when(
        success: (_) => _validationError = null,
        failure: (Failure failure) => _validationError = failure.message,
      );
    });
  }

  Future<void> _deleteLocation(
    AppLocalizations l10n,
    LocationTag location,
  ) async {
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          title: Text(l10n.locationDeleteTitle),
          content: Text(l10n.locationDeleteBody(location.name)),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text(l10n.historyDeleteCancel),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.hotPink,
                foregroundColor: AppColors.charcoal,
              ),
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: Text(l10n.locationDeleteConfirm),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !mounted) return;
    setState(() {
      _isBusy = true;
      _validationError = null;
    });

    final Result<void, Failure> res = await ref
        .read(locationRepositoryProvider)
        .deleteLocation(location.id);
    if (!mounted) return;
    setState(() {
      _isBusy = false;
      res.when(
        success: (_) => _validationError = null,
        failure: (Failure failure) => _validationError = failure.message,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final AsyncValue<List<LocationTag>> locationsAsync = ref.watch(
      locationsListProvider,
    );
    final double bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final double maxHeight = MediaQuery.sizeOf(context).height * 0.85;

    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: maxHeight),
      child: Container(
        width: double.infinity,
        decoration: BoxDecoration(
          color: AppColors.charcoal,
          borderRadius: const BorderRadius.vertical(
            top: Radius.circular(AppSpacing.radiusSheetTop),
          ),
          border: Border.all(color: AppColors.sand.withAlpha(0x47)),
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              AppSpacing.screenPadding,
              AppSpacing.md,
              AppSpacing.screenPadding,
              AppSpacing.lg + bottomInset,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Center(
                  child: Container(
                    width: AppSpacing.xxxl + AppSpacing.sm,
                    height: AppSpacing.xs,
                    decoration: BoxDecoration(
                      color: AppColors.sand.withAlpha(0x38),
                      borderRadius: BorderRadius.circular(
                        AppSpacing.radiusPill,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: Text(
                        l10n.locationSheetTitle,
                        style: AppTextStyles.h2,
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      tooltip: l10n.locationCloseSemantic,
                      style: IconButton.styleFrom(
                        backgroundColor: AppColors.sand.withAlpha(0x1F),
                        foregroundColor: AppColors.sand,
                        minimumSize: const Size(
                          AppSpacing.minTouchTarget,
                          AppSpacing.minTouchTarget,
                        ),
                      ),
                      icon: const Icon(Icons.close_rounded, size: 22),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  l10n.locationSheetSubtitle,
                  style: AppTextStyles.body.copyWith(
                    color: AppColors.sand.withAlpha(0xB8),
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Expanded(
                      child: TextField(
                        controller: _createController,
                        enabled: !_isBusy,
                        maxLength: maxLocationNameLength,
                        textInputAction: TextInputAction.done,
                        onSubmitted: (_) => _createLocation(l10n),
                        onChanged: (_) {
                          if (_validationError != null) {
                            setState(() => _validationError = null);
                          }
                        },
                        decoration: InputDecoration(
                          labelText: l10n.locationCreateLabel,
                          hintText: l10n.locationCreateHint,
                          errorText: _validationError,
                          counterText: '',
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    SizedBox(
                      height: AppSpacing.primaryButtonHeight,
                      child: FilledButton(
                        onPressed: _isBusy ? null : () => _createLocation(l10n),
                        child: Text(l10n.locationCreateButton),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                Flexible(
                  child: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        _LocationOptionTile(
                          label: l10n.locationFilterNone,
                          icon: Icons.location_off_outlined,
                          selected: widget.selectedLocationId == null,
                          onTap: () =>
                              Navigator.of(context)
                                  .pop(const LocationSelectionResult(null)),
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        ...locationsAsync.when(
                          loading: () => const <Widget>[
                            Padding(
                              padding: EdgeInsets.symmetric(
                                vertical: AppSpacing.md,
                              ),
                              child: Center(
                                child: CircularProgressIndicator(
                                  color: AppColors.hotPink,
                                ),
                              ),
                            ),
                          ],
                          error: (_, _) => const <Widget>[],
                          data: (List<LocationTag> locations) => locations
                              .map(
                                (LocationTag loc) => Padding(
                                  padding: const EdgeInsets.only(
                                    bottom: AppSpacing.sm,
                                  ),
                                  child: _LocationOptionTile(
                                    label: loc.name,
                                    icon: Icons.place_outlined,
                                    selected:
                                        widget.selectedLocationId == loc.id,
                                    onTap: () => Navigator.of(context).pop(
                                      LocationSelectionResult(
                                        loc.id,
                                        locationName: loc.name,
                                      ),
                                    ),
                                    trailing: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: <Widget>[
                                        IconButton(
                                          onPressed: _isBusy
                                              ? null
                                              : () =>
                                                    _renameLocation(l10n, loc),
                                          tooltip: l10n.locationRenameTooltip,
                                          icon: Icon(
                                            Icons.edit_outlined,
                                            size: 20,
                                            color: AppColors.sand.withAlpha(
                                              0xB8,
                                            ),
                                          ),
                                          constraints: const BoxConstraints(
                                            minWidth: AppSpacing.minTouchTarget,
                                            minHeight:
                                                AppSpacing.minTouchTarget,
                                          ),
                                        ),
                                        IconButton(
                                          onPressed: _isBusy
                                              ? null
                                              : () =>
                                                    _deleteLocation(l10n, loc),
                                          tooltip: l10n.locationDeleteTooltip,
                                          icon: const Icon(
                                            Icons.delete_outline_rounded,
                                            size: 20,
                                            color: AppColors.hotPink,
                                          ),
                                          constraints: const BoxConstraints(
                                            minWidth: AppSpacing.minTouchTarget,
                                            minHeight:
                                                AppSpacing.minTouchTarget,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              )
                              .toList(growable: false),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _LocationOptionTile extends StatelessWidget {
  const _LocationOptionTile({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
    this.trailing,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppColors.sand : AppColors.sand.withAlpha(0x1F),
      borderRadius: BorderRadius.circular(AppSpacing.radiusSmallCard),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppSpacing.radiusSmallCard),
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minHeight: AppSpacing.minTouchTarget,
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.xs,
            ),
            child: Row(
              children: <Widget>[
                Icon(
                  selected ? Icons.check_circle_rounded : icon,
                  size: 20,
                  color: selected
                      ? AppColors.charcoal
                      : AppColors.sand.withAlpha(0xB8),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Text(
                    label,
                    style: AppTextStyles.body.copyWith(
                      color: selected ? AppColors.charcoal : AppColors.sand,
                      fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                    ),
                  ),
                ),
                ?trailing,
              ],
            ),
          ),
        ),
      ),
    );
  }
}
