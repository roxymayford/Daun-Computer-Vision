/// Heuristic thresholds for 3-day tomato weather disease risk (`FR-31`).
///
/// Note: Thresholds remain subject to agronomist validation in `T7.6`
/// (`DISEASE-KNOWLEDGE.md`).
abstract final class WeatherThresholds {
  /// Daily average relative humidity (%) threshold for high risk.
  static const double highHumidity = 85;

  /// Minimum consecutive rainy days needed alongside high humidity for high risk.
  static const int highRainStreakDays = 2;

  /// Daily average relative humidity (%) threshold for medium risk.
  static const double mediumHumidity = 75;

  /// Daily precipitation sum (mm) required to classify a day as rainy.
  static const double rainDayMm = 1.0;

  /// Validity window for cached Open-Meteo forecast payloads.
  static const Duration cacheTtl = Duration(hours: 2);

  /// Network request timeout for optional Open-Meteo requests.
  static const Duration requestTimeout = Duration(seconds: 4);
}
