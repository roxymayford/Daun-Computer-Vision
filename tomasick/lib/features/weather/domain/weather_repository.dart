import '../../../core/errors/failure.dart';
import '../../../core/errors/result.dart';
import 'weather_models.dart';

/// Persistence + Open-Meteo network facade for optional weather risk (`FR-31`).
abstract interface class WeatherRepository {
  /// Returns saved [WeatherLocation] from local preferences, or `null`.
  WeatherLocation? getSavedLocation();

  /// Persists the active auto or manual [location] with rounded coordinates.
  Future<void> saveLocation(WeatherLocation location);

  /// Clears saved weather location and cached forecast.
  Future<void> clearLocation();

  /// Returns fresh cached forecast if younger than `WeatherThresholds.cacheTtl`,
  /// otherwise fetches from Open-Meteo with silent stale-cache or `null` fallback.
  Future<WeatherForecastSnapshot?> fetchWeather(
    WeatherLocation location, {
    bool forceRefresh = false,
  });

  /// Searches cities/districts by name via Open-Meteo Geocoding API.
  Future<Result<List<GeocodingPlace>, Failure>> searchCities(String query);

  /// Lightweight reachability check used only to decide whether to show the
  /// setup card when no location is configured (`true` = online, `false` = offline).
  Future<bool> checkOnline();
}
