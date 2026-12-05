/// Coarse disease risk level derived from 3-day Open-Meteo forecasts (`FR-31`).
enum WeatherRiskLevel {
  /// Favorable dry/moderate conditions (`rendah`).
  low,

  /// Elevated humidity or rainy day (`sedang`).
  medium,

  /// Prolonged high humidity paired with consecutive rainy days (`tinggi`).
  high,
}

/// How the user selected the active weather location (`FR-31`, `NFR-02`).
enum WeatherLocationMode {
  /// Automatic coarse GPS/network location (`ACCESS_COARSE_LOCATION`).
  auto,

  /// User-selected city from Open-Meteo Geocoding search.
  manual,
}

/// Structured reason tag mapped to localized Indonesian explanations on the UI.
enum WeatherRiskReason {
  /// Daily avg RH > 85% with >= 2 consecutive rainy days.
  highHumidityRainStreak,

  /// Both RH > 75% and >= 1 rainy day.
  mediumHumidityAndRain,

  /// Daily avg RH > 75%.
  mediumHumidity,

  /// At least 1 rainy day (>= 1.0 mm).
  mediumRain,

  /// Neither humid nor rainy streak.
  lowNormal,
}

/// Rounds [value] to 2 decimal places (~1 km precision) before sending or saving.
double roundWeatherCoordinate(double value) =>
    ((value * 100).round() / 100).toDouble();

/// Active saved weather coordinates and display label.
class WeatherLocation {
  /// Creates a [WeatherLocation] with coordinates rounded to 2 decimal places.
  WeatherLocation({
    required this.mode,
    required double latitude,
    required double longitude,
    required this.label,
  }) : latitude = roundWeatherCoordinate(latitude),
       longitude = roundWeatherCoordinate(longitude);

  /// Auto-detect or manual city selection mode.
  final WeatherLocationMode mode;

  /// Rounded latitude (~1 km precision).
  final double latitude;

  /// Rounded longitude (~1 km precision).
  final double longitude;

  /// Human-readable location name or localized "Lokasi saat ini".
  final String label;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is WeatherLocation &&
        other.mode == mode &&
        other.latitude == latitude &&
        other.longitude == longitude &&
        other.label == label;
  }

  @override
  int get hashCode => Object.hash(mode, latitude, longitude, label);
}

/// Daily weather metrics aggregated from Open-Meteo hourly arrays.
class DailyWeatherBucket {
  /// Creates a [DailyWeatherBucket].
  const DailyWeatherBucket({
    required this.isoDate,
    required this.avgHumidity,
    required this.totalPrecipitationMm,
    required this.avgTemperatureC,
  });

  /// `YYYY-MM-DD` date string in the forecast timezone.
  final String isoDate;

  /// Mean hourly relative humidity (%) for [isoDate].
  final double avgHumidity;

  /// Total hourly precipitation (mm) for [isoDate].
  final double totalPrecipitationMm;

  /// Mean hourly air temperature (°C) for [isoDate].
  final double avgTemperatureC;

  Map<String, Object?> toJson() => <String, Object?>{
    'date': isoDate,
    'avgHumidity': avgHumidity,
    'totalPrecipitationMm': totalPrecipitationMm,
    'avgTemperatureC': avgTemperatureC,
  };

  factory DailyWeatherBucket.fromJson(Map<String, Object?> json) {
    return DailyWeatherBucket(
      isoDate: (json['date'] as String?) ?? '',
      avgHumidity: (json['avgHumidity'] as num?)?.toDouble() ?? 0.0,
      totalPrecipitationMm:
          (json['totalPrecipitationMm'] as num?)?.toDouble() ?? 0.0,
      avgTemperatureC: (json['avgTemperatureC'] as num?)?.toDouble() ?? 0.0,
    );
  }
}

/// Result produced by `WeatherRiskEvaluator` from 3-day daily buckets (`FR-31`).
class WeatherRisk {
  /// Creates a [WeatherRisk].
  const WeatherRisk({
    required this.level,
    required this.reason,
    required this.relatedClassIds,
    required this.maxDailyAvgHumidity,
    required this.rainyDaysCount,
    required this.maxConsecutiveRainDays,
  });

  /// Assessed disease risk level.
  final WeatherRiskLevel level;

  /// Structured reason enum for localized UI explanation.
  final WeatherRiskReason reason;

  /// Canonical disease IDs elevated under these conditions.
  final List<String> relatedClassIds;

  /// Highest daily average humidity across the forecast window.
  final double maxDailyAvgHumidity;

  /// Total days reaching `WeatherThresholds.rainDayMm`.
  final int rainyDaysCount;

  /// Longest streak of consecutive rainy days in the forecast window.
  final int maxConsecutiveRainDays;
}

/// Forecast + evaluated risk rendered inside `WeatherRiskCard` (`FR-31`).
class WeatherForecastSnapshot {
  /// Creates a [WeatherForecastSnapshot].
  const WeatherForecastSnapshot({
    required this.location,
    required this.buckets,
    required this.risk,
    required this.fetchedAt,
    required this.isStale,
  });

  /// Location corresponding to this forecast.
  final WeatherLocation location;

  /// Up to 3 daily summary buckets.
  final List<DailyWeatherBucket> buckets;

  /// Heuristic disease risk derived from [buckets].
  final WeatherRisk risk;

  /// UTC timestamp when Open-Meteo returned this data.
  final DateTime fetchedAt;

  /// `true` when falling back to expired cache after a failed network refresh.
  final bool isStale;
}

/// Search candidate returned by the Open-Meteo Geocoding API.
class GeocodingPlace {
  /// Creates a [GeocodingPlace] with coordinates rounded to 2 decimal places.
  GeocodingPlace({
    required this.name,
    this.admin1,
    this.country,
    required double latitude,
    required double longitude,
  }) : latitude = roundWeatherCoordinate(latitude),
       longitude = roundWeatherCoordinate(longitude);

  /// City or district name.
  final String name;

  /// Province/state name when provided by Geocoding API.
  final String? admin1;

  /// Country name when provided by Geocoding API.
  final String? country;

  /// Rounded latitude.
  final double latitude;

  /// Rounded longitude.
  final double longitude;

  /// Short display subtitle combining region and country.
  String get regionLabel {
    final List<String> parts = <String>[
      if (admin1 != null && admin1!.trim().isNotEmpty) admin1!.trim(),
      if (country != null && country!.trim().isNotEmpty) country!.trim(),
    ];
    return parts.join(', ');
  }
}
