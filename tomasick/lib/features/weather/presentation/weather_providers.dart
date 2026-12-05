import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../dashboard/presentation/dashboard_providers.dart';
import '../data/geolocator_location_service.dart';
import '../data/open_meteo_weather_repository.dart';
import '../domain/device_location_service.dart';
import '../domain/weather_models.dart';
import '../domain/weather_repository.dart';

/// UI state rendered by [WeatherRiskCard] (`FR-31`).
sealed class WeatherUiState {
  /// Base constructor.
  const WeatherUiState();
}

/// Offline with no cache or weather disabled in isolated widget tests ->
/// card renders nothing (`SizedBox.shrink()`).
final class WeatherUiHidden extends WeatherUiState {
  /// Creates a [WeatherUiHidden].
  const WeatherUiHidden();
}

/// Online without a saved weather location -> shows compact setup prompt with
/// equal Auto Detect and Manual City options.
final class WeatherUiPromptSetup extends WeatherUiState {
  /// Creates a [WeatherUiPromptSetup].
  const WeatherUiPromptSetup();
}

/// Forecast loaded (fresh or stale cache fallback).
final class WeatherUiLoaded extends WeatherUiState {
  /// Creates a [WeatherUiLoaded].
  const WeatherUiLoaded(this.snapshot);

  /// Weather risk snapshot.
  final WeatherForecastSnapshot snapshot;
}

/// App-wide [SharedPreferences] instance, overridden in `main.dart`.
/// Defaults to `null` so isolated widget tests stay 100% offline with zero setup.
final sharedPreferencesProvider = Provider<SharedPreferences?>(
  (Ref ref) => null,
);

/// Optional [WeatherRepository]. Returns `null` when [sharedPreferencesProvider]
/// is not initialized (e.g. non-weather widget tests).
final weatherRepositoryProvider = Provider<WeatherRepository?>((Ref ref) {
  final SharedPreferences? prefs = ref.watch(sharedPreferencesProvider);
  if (prefs == null) return null;
  return OpenMeteoWeatherRepository(
    prefs: prefs,
    nowProvider: ref.watch(dashboardNowProvider),
  );
});

/// Coarse device location detector (`ACCESS_COARSE_LOCATION` only).
final deviceLocationServiceProvider = Provider<DeviceLocationService>(
  (Ref ref) => const GeolocatorLocationService(),
);

/// Manages optional weather risk loading and auto/manual location switching.
class WeatherController extends AsyncNotifier<WeatherUiState> {
  @override
  Future<WeatherUiState> build() async {
    final WeatherRepository? repo = ref.watch(weatherRepositoryProvider);
    if (repo == null) {
      return const WeatherUiHidden();
    }
    return _loadInitial(repo);
  }

  Future<WeatherUiState> _loadInitial(WeatherRepository repo) async {
    final WeatherLocation? saved = repo.getSavedLocation();
    if (saved == null) {
      final bool online = await repo.checkOnline();
      return online ? const WeatherUiPromptSetup() : const WeatherUiHidden();
    }

    final WeatherForecastSnapshot? snapshot = await repo.fetchWeather(saved);
    if (snapshot == null) {
      return const WeatherUiHidden();
    }
    return WeatherUiLoaded(snapshot);
  }

  /// Refreshes weather data cleanly (respects TTL unless [forceRefresh] is true).
  Future<void> reload({bool forceRefresh = false}) async {
    final WeatherRepository? repo = ref.read(weatherRepositoryProvider);
    if (repo == null) {
      state = const AsyncData<WeatherUiState>(WeatherUiHidden());
      return;
    }

    final WeatherLocation? saved = repo.getSavedLocation();
    if (saved == null) {
      final bool online = await repo.checkOnline();
      state = AsyncData<WeatherUiState>(
        online ? const WeatherUiPromptSetup() : const WeatherUiHidden(),
      );
      return;
    }

    final WeatherForecastSnapshot? snapshot = await repo.fetchWeather(
      saved,
      forceRefresh: forceRefresh,
    );
    state = AsyncData<WeatherUiState>(
      snapshot == null ? const WeatherUiHidden() : WeatherUiLoaded(snapshot),
    );
  }

  /// Detects coarse GPS/network position, saves `auto` mode, and loads weather.
  Future<DeviceLocationResult> selectAutoLocation({
    required String autoLabel,
  }) async {
    final DeviceLocationService locationService = ref.read(
      deviceLocationServiceProvider,
    );
    final DeviceLocationResult result = await locationService
        .detectCoarseLocation();
    if (!result.isSuccess) {
      return result;
    }

    final WeatherRepository? repo = ref.read(weatherRepositoryProvider);
    if (repo != null) {
      final WeatherLocation location = WeatherLocation(
        mode: WeatherLocationMode.auto,
        latitude: result.latitude!,
        longitude: result.longitude!,
        label: autoLabel,
      );
      await repo.saveLocation(location);
      final WeatherForecastSnapshot? snapshot = await repo.fetchWeather(
        location,
        forceRefresh: true,
      );
      state = AsyncData<WeatherUiState>(
        snapshot == null ? const WeatherUiHidden() : WeatherUiLoaded(snapshot),
      );
    }
    return result;
  }

  /// Saves manual city coordinates from Open-Meteo Geocoding and loads weather.
  Future<void> selectManualPlace(GeocodingPlace place) async {
    final WeatherRepository? repo = ref.read(weatherRepositoryProvider);
    if (repo == null) return;

    final WeatherLocation location = WeatherLocation(
      mode: WeatherLocationMode.manual,
      latitude: place.latitude,
      longitude: place.longitude,
      label: place.name,
    );
    await repo.saveLocation(location);
    final WeatherForecastSnapshot? snapshot = await repo.fetchWeather(
      location,
      forceRefresh: true,
    );
    state = AsyncData<WeatherUiState>(
      snapshot == null ? const WeatherUiHidden() : WeatherUiLoaded(snapshot),
    );
  }
}

/// Optional weather risk controller watched by `WeatherRiskCard` on `SCR-12`.
final weatherControllerProvider =
    AsyncNotifierProvider<WeatherController, WeatherUiState>(
      WeatherController.new,
    );
