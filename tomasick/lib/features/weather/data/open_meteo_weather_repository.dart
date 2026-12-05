import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/errors/failure.dart';
import '../../../core/errors/result.dart';
import '../../../core/logging/app_logger.dart';
import '../domain/weather_models.dart';
import '../domain/weather_repository.dart';
import '../domain/weather_risk_evaluator.dart';
import '../domain/weather_thresholds.dart';

/// [WeatherRepository] backed by Open-Meteo APIs and `SharedPreferences` cache
/// (`FR-31`, `NFR-01`, `TC-39`).
class OpenMeteoWeatherRepository implements WeatherRepository {
  /// Creates an [OpenMeteoWeatherRepository].
  OpenMeteoWeatherRepository({
    required this._prefs,
    http.Client? client,
    DateTime Function()? nowProvider,
  }) : _client = client ?? http.Client(),
       _nowProvider = nowProvider ?? (() => DateTime.now().toUtc());

  static const String _keyMode = 'weather_location_mode';
  static const String _keyLat = 'weather_lat';
  static const String _keyLon = 'weather_lon';
  static const String _keyLabel = 'weather_location_label';
  static const String _keyCacheJson = 'weather_cache_json';

  final SharedPreferences _prefs;
  final http.Client _client;
  final DateTime Function() _nowProvider;

  @override
  WeatherLocation? getSavedLocation() {
    final String? modeStr = _prefs.getString(_keyMode);
    final double? lat = _prefs.getDouble(_keyLat);
    final double? lon = _prefs.getDouble(_keyLon);
    final String? label = _prefs.getString(_keyLabel);
    if (modeStr == null || lat == null || lon == null || label == null) {
      return null;
    }
    final WeatherLocationMode mode = modeStr == WeatherLocationMode.manual.name
        ? WeatherLocationMode.manual
        : WeatherLocationMode.auto;
    return WeatherLocation(
      mode: mode,
      latitude: roundWeatherCoordinate(lat),
      longitude: roundWeatherCoordinate(lon),
      label: label,
    );
  }

  @override
  Future<void> saveLocation(WeatherLocation location) async {
    await _prefs.setString(_keyMode, location.mode.name);
    await _prefs.setDouble(_keyLat, roundWeatherCoordinate(location.latitude));
    await _prefs.setDouble(_keyLon, roundWeatherCoordinate(location.longitude));
    await _prefs.setString(_keyLabel, location.label);
  }

  @override
  Future<void> clearLocation() async {
    await _prefs.remove(_keyMode);
    await _prefs.remove(_keyLat);
    await _prefs.remove(_keyLon);
    await _prefs.remove(_keyLabel);
    await _prefs.remove(_keyCacheJson);
  }

  @override
  Future<WeatherForecastSnapshot?> fetchWeather(
    WeatherLocation location, {
    bool forceRefresh = false,
  }) async {
    final DateTime nowUtc = _nowProvider().toUtc();
    final _CachedForecast? cached = _readCache(location);

    if (!forceRefresh &&
        cached != null &&
        nowUtc.difference(cached.fetchedAt) < WeatherThresholds.cacheTtl) {
      return WeatherForecastSnapshot(
        location: location,
        buckets: cached.buckets,
        risk: WeatherRiskEvaluator.evaluate(cached.buckets),
        fetchedAt: cached.fetchedAt,
        isStale: false,
      );
    }

    final Uri uri = Uri.https(
      'api.open-meteo.com',
      '/v1/forecast',
      <String, String>{
        'latitude': location.latitude.toStringAsFixed(2),
        'longitude': location.longitude.toStringAsFixed(2),
        'hourly': 'temperature_2m,relative_humidity_2m,precipitation',
        'forecast_days': '3',
        'timezone': 'auto',
      },
    );

    try {
      final http.Response response = await _client
          .get(uri)
          .timeout(WeatherThresholds.requestTimeout);

      if (response.statusCode == 200) {
        final Object? decoded = jsonDecode(response.body);
        if (decoded is Map<String, Object?>) {
          final List<DailyWeatherBucket> buckets = _parseHourlyForecast(
            decoded,
          );
          if (buckets.isNotEmpty) {
            await _writeCache(location, nowUtc, buckets);
            return WeatherForecastSnapshot(
              location: location,
              buckets: buckets,
              risk: WeatherRiskEvaluator.evaluate(buckets),
              fetchedAt: nowUtc,
              isStale: false,
            );
          }
        }
      } else {
        AppLogger.root.info(
          'Open-Meteo forecast returned HTTP ${response.statusCode}',
        );
      }
    } on TimeoutException {
      AppLogger.root.info('Open-Meteo forecast timed out.');
    } on SocketException {
      AppLogger.root.info('Open-Meteo forecast unreachable offline.');
    } on http.ClientException catch (error) {
      AppLogger.root.info('Open-Meteo HTTP client error: $error');
    } on FormatException catch (error) {
      AppLogger.root.warning('Open-Meteo forecast parse error: $error');
    } catch (error, stackTrace) {
      AppLogger.root.warning(
        'Unexpected error fetching Open-Meteo forecast',
        error,
        stackTrace,
      );
    }

    if (cached != null) {
      return WeatherForecastSnapshot(
        location: location,
        buckets: cached.buckets,
        risk: WeatherRiskEvaluator.evaluate(cached.buckets),
        fetchedAt: cached.fetchedAt,
        isStale: true,
      );
    }
    return null;
  }

  @override
  Future<Result<List<GeocodingPlace>, Failure>> searchCities(
    String query,
  ) async {
    final String trimmed = query.trim();
    if (trimmed.isEmpty) {
      return const Success<List<GeocodingPlace>, Failure>(<GeocodingPlace>[]);
    }

    final Uri uri = Uri.https(
      'geocoding-api.open-meteo.com',
      '/v1/search',
      <String, String>{'name': trimmed, 'count': '5', 'language': 'id'},
    );

    try {
      final http.Response response = await _client
          .get(uri)
          .timeout(WeatherThresholds.requestTimeout);

      if (response.statusCode != 200) {
        return const Err<List<GeocodingPlace>, Failure>(
          StorageFailure('Pencarian kota tidak tersedia saat ini.'),
        );
      }

      final Object? decoded = jsonDecode(response.body);
      if (decoded is! Map<String, Object?>) {
        return const Err<List<GeocodingPlace>, Failure>(
          StorageFailure('Format respons lokasi tidak valid.'),
        );
      }

      final Object? rawResults = decoded['results'];
      if (rawResults == null) {
        return const Success<List<GeocodingPlace>, Failure>(<GeocodingPlace>[]);
      }
      if (rawResults is! List<Object?>) {
        return const Success<List<GeocodingPlace>, Failure>(<GeocodingPlace>[]);
      }

      final List<GeocodingPlace> places = <GeocodingPlace>[];
      for (final Object? item in rawResults) {
        if (item is! Map<String, Object?>) continue;
        final String? name = item['name'] as String?;
        final num? lat = item['latitude'] as num?;
        final num? lon = item['longitude'] as num?;
        if (name == null || lat == null || lon == null) continue;
        places.add(
          GeocodingPlace(
            name: name,
            admin1: item['admin1'] as String?,
            country: item['country'] as String?,
            latitude: lat.toDouble(),
            longitude: lon.toDouble(),
          ),
        );
      }
      return Success<List<GeocodingPlace>, Failure>(places);
    } catch (_) {
      return const Err<List<GeocodingPlace>, Failure>(
        StorageFailure('Tidak dapat menghubungi layanan pencarian kota.'),
      );
    }
  }

  @override
  Future<bool> checkOnline() async {
    final Uri uri = Uri.https(
      'api.open-meteo.com',
      '/v1/forecast',
      <String, String>{'latitude': '0', 'longitude': '0', 'forecast_days': '1'},
    );
    try {
      final http.Response response = await _client
          .head(uri)
          .timeout(const Duration(seconds: 3));
      return response.statusCode >= 200 && response.statusCode < 500;
    } catch (_) {
      return false;
    }
  }

  _CachedForecast? _readCache(WeatherLocation location) {
    final String? raw = _prefs.getString(_keyCacheJson);
    if (raw == null || raw.isEmpty) return null;
    try {
      final Object? decoded = jsonDecode(raw);
      if (decoded is! Map<String, Object?>) return null;
      final double? lat = (decoded['lat'] as num?)?.toDouble();
      final double? lon = (decoded['lon'] as num?)?.toDouble();
      final int? fetchedAtMs = (decoded['fetchedAtMs'] as num?)?.toInt();
      final Object? rawBuckets = decoded['buckets'];
      if (lat == null ||
          lon == null ||
          fetchedAtMs == null ||
          rawBuckets is! List<Object?>) {
        return null;
      }
      if (roundWeatherCoordinate(lat) != location.latitude ||
          roundWeatherCoordinate(lon) != location.longitude) {
        return null;
      }

      final List<DailyWeatherBucket> buckets = <DailyWeatherBucket>[];
      for (final Object? entry in rawBuckets) {
        if (entry is Map<String, Object?>) {
          buckets.add(DailyWeatherBucket.fromJson(entry));
        }
      }
      if (buckets.isEmpty) return null;

      return _CachedForecast(
        fetchedAt: DateTime.fromMillisecondsSinceEpoch(
          fetchedAtMs,
          isUtc: true,
        ),
        buckets: buckets,
      );
    } catch (_) {
      return null;
    }
  }

  Future<void> _writeCache(
    WeatherLocation location,
    DateTime fetchedAtUtc,
    List<DailyWeatherBucket> buckets,
  ) async {
    final String payload = jsonEncode(<String, Object?>{
      'lat': location.latitude,
      'lon': location.longitude,
      'fetchedAtMs': fetchedAtUtc.millisecondsSinceEpoch,
      'buckets': buckets.map((DailyWeatherBucket b) => b.toJson()).toList(),
    });
    await _prefs.setString(_keyCacheJson, payload);
  }

  static List<DailyWeatherBucket> _parseHourlyForecast(
    Map<String, Object?> root,
  ) {
    final Object? hourlyRaw = root['hourly'];
    if (hourlyRaw is! Map<String, Object?>) return const <DailyWeatherBucket>[];
    final Object? timesRaw = hourlyRaw['time'];
    final Object? rhRaw = hourlyRaw['relative_humidity_2m'];
    final Object? precipRaw = hourlyRaw['precipitation'];
    final Object? tempRaw = hourlyRaw['temperature_2m'];

    if (timesRaw is! List<Object?> ||
        rhRaw is! List<Object?> ||
        precipRaw is! List<Object?>) {
      return const <DailyWeatherBucket>[];
    }

    final Map<String, _MutableDayAcc> byDay = <String, _MutableDayAcc>{};
    final int length = <int>[
      timesRaw.length,
      rhRaw.length,
      precipRaw.length,
    ].reduce((int a, int b) => a < b ? a : b);

    for (int i = 0; i < length; i++) {
      final Object? timeVal = timesRaw[i];
      if (timeVal is! String || timeVal.length < 10) continue;
      final String day = timeVal.substring(0, 10);
      final _MutableDayAcc acc = byDay.putIfAbsent(day, _MutableDayAcc.new);

      final num? rh = rhRaw[i] as num?;
      if (rh != null) {
        acc.rhSum += rh.toDouble();
        acc.rhCount++;
      }

      final num? precip = precipRaw[i] as num?;
      if (precip != null) {
        acc.precipSum += precip.toDouble();
      }

      if (tempRaw is List<Object?> && i < tempRaw.length) {
        final num? temp = tempRaw[i] as num?;
        if (temp != null) {
          acc.tempSum += temp.toDouble();
          acc.tempCount++;
        }
      }
    }

    return byDay.entries
        .take(3)
        .map((MapEntry<String, _MutableDayAcc> entry) {
          final _MutableDayAcc acc = entry.value;
          return DailyWeatherBucket(
            isoDate: entry.key,
            avgHumidity: acc.rhCount == 0 ? 0.0 : acc.rhSum / acc.rhCount,
            totalPrecipitationMm: acc.precipSum,
            avgTemperatureC: acc.tempCount == 0
                ? 0.0
                : acc.tempSum / acc.tempCount,
          );
        })
        .toList(growable: false);
  }
}

class _CachedForecast {
  const _CachedForecast({required this.fetchedAt, required this.buckets});

  final DateTime fetchedAt;
  final List<DailyWeatherBucket> buckets;
}

class _MutableDayAcc {
  double rhSum = 0;
  int rhCount = 0;
  double precipSum = 0;
  double tempSum = 0;
  int tempCount = 0;
}
