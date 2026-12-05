import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tomasick/core/errors/failure.dart';
import 'package:tomasick/core/errors/result.dart';
import 'package:tomasick/features/weather/data/open_meteo_weather_repository.dart';
import 'package:tomasick/features/weather/domain/weather_models.dart';

String _forecastPayload({double rh = 88, double rainPerDay = 2.0}) {
  final List<String> times = <String>[];
  final List<double> temps = <double>[];
  final List<double> rhs = <double>[];
  final List<double> precips = <double>[];
  for (final String day in const <String>[
    '2026-12-05',
    '2026-12-06',
    '2026-12-07',
  ]) {
    for (int hour = 0; hour < 2; hour++) {
      times.add('${day}T0$hour:00');
      temps.add(24.0);
      rhs.add(rh);
      precips.add(rainPerDay / 2);
    }
  }
  return jsonEncode(<String, Object?>{
    'hourly': <String, Object?>{
      'time': times,
      'temperature_2m': temps,
      'relative_humidity_2m': rhs,
      'precipitation': precips,
    },
  });
}

void main() {
  // TC-39 / FR-31, NFR-01
  group('TC-39 OpenMeteoWeatherRepository', () {
    test('rounds coordinates to 2 decimals, caches for 2h TTL, and falls back to stale cache or null without throwing', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final SharedPreferences prefs = await SharedPreferences.getInstance();

      DateTime nowUtc = DateTime.utc(2026, 12, 5, 10, 0);
      int calls = 0;
      late Uri lastUri;
      int nextMode = 0; // 0 = 200, 1 = 429, 2 = timeout, 3 = socket error

      final MockClient client = MockClient((http.Request request) async {
        calls++;
        lastUri = request.url;
        if (nextMode == 1) {
          return http.Response('rate limit', 429);
        }
        if (nextMode == 2) {
          throw TimeoutException('timed out');
        }
        if (nextMode == 3) {
          throw const SocketException('offline');
        }
        return http.Response(_forecastPayload(rh: 87, rainPerDay: 2.0), 200);
      });

      final OpenMeteoWeatherRepository repo = OpenMeteoWeatherRepository(
        prefs: prefs,
        client: client,
        nowProvider: () => nowUtc,
      );

      final WeatherLocation location = WeatherLocation(
        mode: WeatherLocationMode.manual,
        latitude: -6.917464,
        longitude: 107.619123,
        label: 'Bandung',
      );
      expect(location.latitude, -6.92);
      expect(location.longitude, 107.62);

      await repo.saveLocation(location);
      expect(repo.getSavedLocation(), location);

      // 1st fetch -> HTTP 200, writes cache.
      final WeatherForecastSnapshot? first = await repo.fetchWeather(location);
      expect(first, isNotNull);
      expect(first!.isStale, isFalse);
      expect(first.risk.level, WeatherRiskLevel.high);
      expect(calls, 1);
      expect(lastUri.queryParameters['latitude'], '-6.92');
      expect(lastUri.queryParameters['longitude'], '107.62');

      // Within 2h TTL (1h 59m later) -> uses fresh cache, 0 network requests.
      nowUtc = nowUtc.add(const Duration(hours: 1, minutes: 59));
      final WeatherForecastSnapshot? cached = await repo.fetchWeather(location);
      expect(cached, isNotNull);
      expect(cached!.isStale, isFalse);
      expect(calls, 1);

      // Past 2h TTL + 429 -> returns stale cache without throwing.
      nowUtc = nowUtc.add(const Duration(minutes: 5));
      nextMode = 1;
      final WeatherForecastSnapshot? stale429 = await repo.fetchWeather(
        location,
      );
      expect(calls, 2);
      expect(stale429, isNotNull);
      expect(stale429!.isStale, isTrue);

      // Past TTL + SocketException -> returns stale cache.
      nextMode = 3;
      final WeatherForecastSnapshot? staleOffline = await repo.fetchWeather(
        location,
      );
      expect(calls, 3);
      expect(staleOffline, isNotNull);
      expect(staleOffline!.isStale, isTrue);

      // Different location with NO cache + Timeout -> returns null cleanly.
      nextMode = 2;
      final WeatherLocation garut = WeatherLocation(
        mode: WeatherLocationMode.manual,
        latitude: -7.22,
        longitude: 107.90,
        label: 'Garut',
      );
      final WeatherForecastSnapshot? noCache = await repo.fetchWeather(garut);
      expect(noCache, isNull);
    });

    test('searchCities parses geocoding results cleanly and checkOnline catches network failures', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final SharedPreferences prefs = await SharedPreferences.getInstance();

      bool failNetwork = false;
      final MockClient client = MockClient((http.Request request) async {
        if (failNetwork) {
          throw const SocketException('offline');
        }
        if (request.method == 'HEAD') {
          return http.Response('', 200);
        }
        return http.Response(
          jsonEncode(<String, Object?>{
            'results': <Map<String, Object?>>[
              <String, Object?>{
                'name': 'Bandung',
                'admin1': 'Jawa Barat',
                'country': 'Indonesia',
                'latitude': -6.9222,
                'longitude': 107.6069,
              },
            ],
          }),
          200,
        );
      });

      final OpenMeteoWeatherRepository repo = OpenMeteoWeatherRepository(
        prefs: prefs,
        client: client,
      );

      expect(await repo.checkOnline(), isTrue);

      final Result<List<GeocodingPlace>, Failure> res = await repo.searchCities(
        'Bandung',
      );
      final List<GeocodingPlace> places = res.when(
        success: (List<GeocodingPlace> list) => list,
        failure: (Failure f) => throw StateError(f.message),
      );
      expect(places.length, 1);
      expect(places.single.name, 'Bandung');
      expect(places.single.latitude, -6.92);
      expect(places.single.longitude, 107.61);

      failNetwork = true;
      expect(await repo.checkOnline(), isFalse);
      final Result<List<GeocodingPlace>, Failure> offlineRes = await repo
          .searchCities('Bandung');
      expect(offlineRes.isFailure, isTrue);
    });
  });
}
