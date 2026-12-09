import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/l10n/app_localizations.dart';
import '../../../../core/errors/failure.dart';
import '../../../../core/errors/result.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../domain/device_location_service.dart';
import '../../domain/weather_models.dart';
import '../../domain/weather_repository.dart';
import '../weather_providers.dart';

/// Opens the modal sheet offering equal Auto Detect and Manual City options
/// (`FR-31`, `NFR-02`).
Future<void> showWeatherLocationSheet(
  BuildContext context, {
  bool focusManualSearch = false,
}) {
  return showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: AppColors.charcoal,
    shape: RoundedRectangleBorder(
      borderRadius: const BorderRadius.vertical(
        top: Radius.circular(AppSpacing.radiusSheetTop),
      ),
      side: BorderSide(color: AppColors.sand.withAlpha(0x47)),
    ),
    builder: (BuildContext sheetContext) =>
        WeatherLocationSheet(focusManualSearch: focusManualSearch),
  );
}

/// Modal sheet letting users choose or switch anytime between automatic
/// coarse location detection and manual city search (`FR-31`).
class WeatherLocationSheet extends ConsumerStatefulWidget {
  /// Creates a [WeatherLocationSheet].
  const WeatherLocationSheet({super.key, this.focusManualSearch = false});

  /// Optionally autofocuses the city search field when opened from "Pilih kota".
  final bool focusManualSearch;

  @override
  ConsumerState<WeatherLocationSheet> createState() =>
      _WeatherLocationSheetState();
}

class _WeatherLocationSheetState extends ConsumerState<WeatherLocationSheet> {
  final TextEditingController _searchController = TextEditingController();

  bool _autoBusy = false;
  DeviceLocationError? _autoError;

  bool _searchBusy = false;
  bool _hasSearched = false;
  String? _searchError;
  List<GeocodingPlace> _results = const <GeocodingPlace>[];

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _detectAuto(AppLocalizations l10n) async {
    if (_autoBusy) return;
    setState(() {
      _autoBusy = true;
      _autoError = null;
    });

    final DeviceLocationResult res = await ref
        .read(weatherControllerProvider.notifier)
        .selectAutoLocation(autoLabel: l10n.weatherAutoLocationLabel);
    if (!mounted) return;

    if (res.isSuccess) {
      Navigator.of(context).pop();
      return;
    }

    setState(() {
      _autoBusy = false;
      _autoError = res.error ?? DeviceLocationError.unavailable;
    });
  }

  Future<void> _runCitySearch() async {
    if (_searchBusy) return;
    final WeatherRepository? repo = ref.read(weatherRepositoryProvider);
    if (repo == null) return;

    final String query = _searchController.text.trim();
    if (query.isEmpty) return;

    setState(() {
      _searchBusy = true;
      _searchError = null;
    });

    final Result<List<GeocodingPlace>, Failure> res = await repo.searchCities(
      query,
    );
    if (!mounted) return;

    res.when(
      success: (List<GeocodingPlace> places) {
        setState(() {
          _searchBusy = false;
          _hasSearched = true;
          _results = places;
        });
      },
      failure: (Failure failure) {
        setState(() {
          _searchBusy = false;
          _hasSearched = true;
          _searchError = failure.message;
          _results = const <GeocodingPlace>[];
        });
      },
    );
  }

  Future<void> _pickManualPlace(GeocodingPlace place) async {
    await ref.read(weatherControllerProvider.notifier).selectManualPlace(place);
    if (mounted) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final double bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.only(bottom: bottomInset),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.screenPadding,
            AppSpacing.md,
            AppSpacing.screenPadding,
            AppSpacing.xxl,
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
                    borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              Text(l10n.weatherSheetTitle, style: AppTextStyles.title),
              const SizedBox(height: AppSpacing.xs),
              Text(
                l10n.weatherSheetSubtitle,
                style: AppTextStyles.body.copyWith(
                  color: AppColors.sand.withAlpha(0xB8),
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              _AutoDetectSection(
                l10n: l10n,
                busy: _autoBusy,
                error: _autoError,
                onDetect: () => _detectAuto(l10n),
                onOpenAppSettings: () =>
                    ref.read(deviceLocationServiceProvider).openAppSettings(),
                onOpenLocationSettings: () => ref
                    .read(deviceLocationServiceProvider)
                    .openLocationSettings(),
              ),
              const SizedBox(height: AppSpacing.lg),
              Text(
                l10n.weatherManualSectionTitle,
                style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: AppSpacing.sm),
              Row(
                children: <Widget>[
                  Expanded(
                    child: TextField(
                      controller: _searchController,
                      autofocus: widget.focusManualSearch,
                      textInputAction: TextInputAction.search,
                      onSubmitted: (_) => _runCitySearch(),
                      decoration: InputDecoration(
                        hintText: l10n.weatherManualSearchHint,
                        prefixIcon: const Icon(Icons.search_rounded),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(
                            AppSpacing.radiusSmallCard,
                          ),
                        ),
                        isDense: true,
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  FilledButton(
                    onPressed: _searchBusy ? null : _runCitySearch,
                    child: Text(l10n.weatherManualSearchButton),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              if (_searchBusy)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: AppSpacing.md),
                  child: Center(
                    child: CircularProgressIndicator(color: AppColors.hotPink),
                  ),
                )
              else if (_searchError != null)
                Text(
                  _searchError!,
                  style: AppTextStyles.caption.copyWith(
                    color: AppColors.hotPink,
                  ),
                )
              else if (_hasSearched && _results.isEmpty)
                Text(
                  l10n.weatherManualEmptyResults,
                  style: AppTextStyles.caption,
                )
              else
                for (final GeocodingPlace place in _results) ...<Widget>[
                  ListTile(
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.sm,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(
                        AppSpacing.radiusSmallCard,
                      ),
                    ),
                    leading: const Icon(
                      Icons.location_city_rounded,
                      color: AppColors.hotPink,
                    ),
                    title: Text(place.name, style: AppTextStyles.body),
                    subtitle: place.regionLabel.isEmpty
                        ? null
                        : Text(place.regionLabel, style: AppTextStyles.caption),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => _pickManualPlace(place),
                  ),
                ],
            ],
          ),
        ),
      ),
    );
  }
}

class _AutoDetectSection extends StatelessWidget {
  const _AutoDetectSection({
    required this.l10n,
    required this.busy,
    required this.error,
    required this.onDetect,
    required this.onOpenAppSettings,
    required this.onOpenLocationSettings,
  });

  final AppLocalizations l10n;
  final bool busy;
  final DeviceLocationError? error;
  final VoidCallback onDetect;
  final VoidCallback onOpenAppSettings;
  final VoidCallback onOpenLocationSettings;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.sand.withAlpha(0x1F),
        borderRadius: BorderRadius.circular(AppSpacing.radiusSmallCard),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              const Icon(
                Icons.my_location_rounded,
                size: 20,
                color: AppColors.hotPink,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  l10n.weatherAutoSectionTitle,
                  style: AppTextStyles.body.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(l10n.weatherAutoSectionBody, style: AppTextStyles.caption),
          const SizedBox(height: AppSpacing.md),
          FilledButton.tonalIcon(
            onPressed: busy ? null : onDetect,
            icon: busy
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.my_location_rounded, size: 18),
            label: Text(l10n.weatherAutoNowButton),
          ),
          if (error != null) ...<Widget>[
            const SizedBox(height: AppSpacing.sm),
            Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    _errorLabel(l10n, error!),
                    style: AppTextStyles.caption.copyWith(
                      color: AppColors.hotPink,
                    ),
                  ),
                ),
                if (error == DeviceLocationError.permissionDeniedForever)
                  TextButton(
                    onPressed: onOpenAppSettings,
                    child: Text(l10n.weatherOpenAppSettings),
                  )
                else if (error == DeviceLocationError.serviceDisabled)
                  TextButton(
                    onPressed: onOpenLocationSettings,
                    child: Text(l10n.weatherOpenLocationSettings),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  static String _errorLabel(AppLocalizations l10n, DeviceLocationError error) {
    return switch (error) {
      DeviceLocationError.permissionDenied => l10n.weatherPermissionDenied,
      DeviceLocationError.permissionDeniedForever =>
        l10n.weatherPermissionPermanent,
      DeviceLocationError.serviceDisabled => l10n.weatherServiceDisabled,
      DeviceLocationError.unavailable => l10n.weatherLocationUnavailable,
    };
  }
}
