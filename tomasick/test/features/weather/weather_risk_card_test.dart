import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tomasick/app/l10n/app_l10n.dart';
import 'package:tomasick/app/router.dart';
import 'package:tomasick/core/errors/failure.dart';
import 'package:tomasick/core/errors/result.dart';
import 'package:tomasick/core/theme/app_theme.dart';
import 'package:tomasick/core/widgets/floating_bottom_nav.dart';
import 'package:tomasick/features/dashboard/presentation/dashboard_providers.dart';
import 'package:tomasick/features/weather/domain/device_location_service.dart';
import 'package:tomasick/features/weather/domain/weather_models.dart';
import 'package:tomasick/features/weather/domain/weather_repository.dart';
import 'package:tomasick/features/weather/domain/weather_risk_evaluator.dart';
import 'package:tomasick/features/weather/presentation/weather_providers.dart';
import 'package:tomasick/features/weather/presentation/widgets/weather_disease_icon_row.dart';
import 'package:tomasick/features/weather/presentation/widgets/weather_location_sheet.dart';
import 'package:tomasick/features/weather/presentation/widgets/weather_risk_card.dart';
import 'package:tomasick/main.dart';

class _FakeWeatherRepository implements WeatherRepository {
  _FakeWeatherRepository({
    this.initialLocation,
    this.online = true,
    this.isStale = false,
  });

  WeatherLocation? initialLocation;
  bool online;
  bool isStale;
  List<GeocodingPlace> searchResults = <GeocodingPlace>[
    GeocodingPlace(
      name: 'Bandung',
      admin1: 'Jawa Barat',
      country: 'Indonesia',
      latitude: -6.92,
      longitude: 107.61,
    ),
  ];

  @override
  WeatherLocation? getSavedLocation() => initialLocation;

  @override
  Future<void> saveLocation(WeatherLocation location) async {
    initialLocation = location;
  }

  @override
  Future<void> clearLocation() async {
    initialLocation = null;
  }

  @override
  Future<bool> checkOnline() async => online;

  @override
  Future<Result<List<GeocodingPlace>, Failure>> searchCities(
    String query,
  ) async => Success<List<GeocodingPlace>, Failure>(searchResults);

  @override
  Future<WeatherForecastSnapshot?> fetchWeather(
    WeatherLocation location, {
    bool forceRefresh = false,
  }) async {
    final List<DailyWeatherBucket> buckets = <DailyWeatherBucket>[
      const DailyWeatherBucket(
        isoDate: '2026-12-05',
        avgHumidity: 88,
        totalPrecipitationMm: 4.0,
        avgTemperatureC: 23,
      ),
      const DailyWeatherBucket(
        isoDate: '2026-12-06',
        avgHumidity: 86,
        totalPrecipitationMm: 2.5,
        avgTemperatureC: 23,
      ),
      const DailyWeatherBucket(
        isoDate: '2026-12-07',
        avgHumidity: 80,
        totalPrecipitationMm: 0.0,
        avgTemperatureC: 24,
      ),
    ];
    return WeatherForecastSnapshot(
      location: location,
      buckets: buckets,
      risk: WeatherRiskEvaluator.evaluate(buckets),
      fetchedAt: DateTime.utc(2026, 12, 5, 10),
      isStale: isStale,
    );
  }
}

class _FakeLocationService implements DeviceLocationService {
  _FakeLocationService(this.nextResult);

  DeviceLocationResult nextResult;
  int appSettingsCalls = 0;

  @override
  Future<DeviceLocationResult> detectCoarseLocation() async => nextResult;

  @override
  Future<bool> openLocationSettings() async => true;

  @override
  Future<bool> openAppSettings() async {
    appSettingsCalls++;
    return true;
  }
}

Widget _buildWeatherHost({
  required WeatherRepository repo,
  required DeviceLocationService locationService,
}) {
  final GoRouter router = GoRouter(
    initialLocation: '/host',
    routes: <RouteBase>[
      GoRoute(
        path: '/host',
        builder: (BuildContext context, _) => Scaffold(
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: WeatherRiskCard(
              onOpenDisease: (String classId) =>
                  context.push(AppRoutes.diseaseDetail(classId)),
            ),
          ),
        ),
      ),
      GoRoute(
        path: AppRoutes.diseaseDetailPattern,
        builder: (_, GoRouterState state) =>
            Scaffold(body: Text('Disease:${state.pathParameters['classId']}')),
      ),
    ],
  );

  return ProviderScope(
    overrides: [
      weatherRepositoryProvider.overrideWithValue(repo),
      deviceLocationServiceProvider.overrideWithValue(locationService),
      dashboardNowProvider.overrideWithValue(
        () => DateTime.utc(2026, 12, 5, 13),
      ),
    ],
    child: MaterialApp.router(
      theme: AppTheme.light,
      routerConfig: router,
      localizationsDelegates: appLocalizationsDelegates,
      supportedLocales: appSupportedLocales,
      locale: const Locale('id'),
    ),
  );
}

void main() {
  // TC-40 / FR-31, NFR-09
  group('TC-40 WeatherRiskCard & WeatherLocationSheet', () {
    testWidgets(
      'omits card silently when offline without saved location or cache',
      (WidgetTester tester) async {
        final _FakeWeatherRepository repo = _FakeWeatherRepository(
          online: false,
        );
        final _FakeLocationService loc = _FakeLocationService(
          const DeviceLocationResult.success(
            latitude: -6.92,
            longitude: 107.61,
          ),
        );

        await tester.pumpWidget(
          _buildWeatherHost(repo: repo, locationService: loc),
        );
        await tester.pumpAndSettle();

        expect(find.text('Weather data by Open-Meteo.com'), findsNothing);
        expect(find.text('Lihat risiko cuaca di tempatmu'), findsNothing);
      },
    );

    testWidgets(
      'supports equal auto-detect and manual city selection and switching anytime',
      (WidgetTester tester) async {
        final _FakeWeatherRepository repo = _FakeWeatherRepository(
          online: true,
        );
        final _FakeLocationService loc = _FakeLocationService(
          const DeviceLocationResult.success(
            latitude: -6.92,
            longitude: 107.61,
          ),
        );

        await tester.pumpWidget(
          _buildWeatherHost(repo: repo, locationService: loc),
        );
        await tester.pumpAndSettle();

        // Setup prompt exposes both Auto Detect & Manual City plus Perkiraan & Open-Meteo attribution.
        expect(find.text('Lihat risiko cuaca di tempatmu'), findsOneWidget);
        expect(find.text('Deteksi lokasi'), findsOneWidget);
        expect(find.text('Pilih kota'), findsOneWidget);
        expect(find.text('Perkiraan'), findsOneWidget);
        expect(find.text('Weather data by Open-Meteo.com'), findsOneWidget);

        // Tap Auto Detect -> loads high risk for Lokasi saat ini.
        await tester.tap(find.text('Deteksi lokasi'));
        await tester.pumpAndSettle();

        expect(find.text('Risiko cuaca'), findsOneWidget);
        expect(find.text('Tinggi'), findsOneWidget);
        expect(find.text('Perkiraan'), findsOneWidget);
        expect(find.text('Weather data by Open-Meteo.com'), findsOneWidget);
        expect(find.text('Lokasi saat ini · Ganti'), findsOneWidget);

        // Tap chip to switch to manual city Bandung.
        await tester.tap(find.text('Lokasi saat ini · Ganti'));
        await tester.pumpAndSettle();

        expect(find.text('Deteksi otomatis (lokasi kasar)'), findsOneWidget);
        expect(find.text('Pilih kota manual'), findsOneWidget);
        await tester.enterText(find.byType(TextField), 'Bandung');
        await tester.tap(find.text('Cari'));
        await tester.pumpAndSettle();

        await tester.tap(
          find.descendant(
            of: find.byType(ListTile),
            matching: find.text('Bandung'),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Bandung · Ganti'), findsOneWidget);

        // Switch back to Auto Detect when permanently denied -> shows settings link cleanly.
        loc.nextResult = const DeviceLocationResult.error(
          DeviceLocationError.permissionDeniedForever,
        );
        await tester.tap(find.text('Bandung · Ganti'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Gunakan lokasi otomatis'));
        await tester.pumpAndSettle();

        expect(find.text('Buka pengaturan'), findsOneWidget);
        await tester.tap(find.text('Buka pengaturan'));
        await tester.pumpAndSettle();
        expect(loc.appSettingsCalls, 1);
      },
    );

    testWidgets(
      'renders stale timestamp caption, expands inline disease description on icon tap, and navigates to SCR-05',
      (WidgetTester tester) async {
        final _FakeWeatherRepository repo = _FakeWeatherRepository(
          initialLocation: WeatherLocation(
            mode: WeatherLocationMode.manual,
            latitude: -6.92,
            longitude: 107.61,
            label: 'Bandung',
          ),
          isStale: true,
        );
        final _FakeLocationService loc = _FakeLocationService(
          const DeviceLocationResult.success(
            latitude: -6.92,
            longitude: 107.61,
          ),
        );

        await tester.pumpWidget(
          _buildWeatherHost(repo: repo, locationService: loc),
        );
        await tester.pumpAndSettle();

        expect(find.text('Diperbarui 3 jam lalu'), findsOneWidget);
        expect(find.text('Weather data by Open-Meteo.com'), findsOneWidget);
        expect(find.byType(WeatherDiseaseIconRow), findsOneWidget);
        expect(find.byType(ActionChip), findsOneWidget);
        expect(find.text('Hawar daun'), findsOneWidget);
        expect(find.byKey(const Key('weather-disease-more')), findsNothing);

        // Tap disease icon -> opens inline panel with cause, 2 symptoms, and detail CTA.
        await tester.tap(
          find.byKey(const Key('weather-disease-icon-late_blight')),
        );
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('weather-disease-panel-late_blight')),
          findsOneWidget,
        );
        expect(find.text('Hawar daun (late blight)'), findsOneWidget);
        expect(find.text('Gejala utama'), findsOneWidget);
        expect(find.text('Lihat detail'), findsOneWidget);

        // Tapping same icon again collapses the inline panel.
        await tester.tap(
          find.byKey(const Key('weather-disease-icon-late_blight')),
        );
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('weather-disease-panel-late_blight')),
          findsNothing,
        );

        // Reopen and tap Lihat detail -> navigates to SCR-05.
        await tester.tap(
          find.byKey(const Key('weather-disease-icon-late_blight')),
        );
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.text('Lihat detail'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Lihat detail'));
        await tester.pumpAndSettle();
        expect(find.text('Disease:late_blight'), findsOneWidget);
      },
    );

    testWidgets(
      'WeatherDiseaseIconRow caps collapsed icons at 3 and expands overflow on "..." tap',
      (WidgetTester tester) async {
        await tester.pumpWidget(
          ProviderScope(
            child: MaterialApp(
              theme: AppTheme.light,
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: appSupportedLocales,
              locale: const Locale('id'),
              home: Scaffold(
                body: Padding(
                  padding: const EdgeInsets.all(16),
                  child: WeatherDiseaseIconRow(
                    relatedClassIds: const <String>[
                      'late_blight',
                      'septoria_spot',
                      'early_blight',
                      'leaf_mold',
                      'bacterial_spot',
                    ],
                    onOpenDisease: (_) {},
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('weather-disease-icon-late_blight')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('weather-disease-icon-septoria_spot')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('weather-disease-icon-early_blight')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('weather-disease-icon-leaf_mold')),
          findsNothing,
        );
        expect(
          find.byKey(const Key('weather-disease-icon-bacterial_spot')),
          findsNothing,
        );
        expect(find.byKey(const Key('weather-disease-more')), findsOneWidget);

        await tester.tap(find.byKey(const Key('weather-disease-more')));
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('weather-disease-more')), findsNothing);
        expect(
          find.byKey(const Key('weather-disease-icon-leaf_mold')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('weather-disease-icon-bacterial_spot')),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'opens WeatherLocationSheet above FloatingBottomNav on root navigator so search controls remain interactive',
      (WidgetTester tester) async {
        final _FakeWeatherRepository repo = _FakeWeatherRepository(
          online: true,
        );
        final _FakeLocationService loc = _FakeLocationService(
          const DeviceLocationResult.success(
            latitude: -6.92,
            longitude: 107.61,
          ),
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              onboardingDoneProvider.overrideWithValue(true),
              weatherRepositoryProvider.overrideWithValue(repo),
              deviceLocationServiceProvider.overrideWithValue(loc),
              dashboardScreenBuilderProvider.overrideWithValue(
                (_, _) => Scaffold(
                  body: SingleChildScrollView(
                    padding: const EdgeInsets.all(16),
                    child: WeatherRiskCard(onOpenDisease: (_) {}),
                  ),
                ),
              ),
              scanScreenBuilderProvider.overrideWithValue(
                (_) => const SizedBox.shrink(),
              ),
            ],
            child: const TomasickApp(showIntro: false),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(FloatingBottomNav), findsOneWidget);
        await tester.tap(find.text('Pilih kota'));
        await tester.pumpAndSettle();

        expect(find.byType(WeatherLocationSheet), findsOneWidget);
        await tester.enterText(find.byType(TextField), 'Bandung');
        await tester.tap(find.text('Cari'));
        await tester.pumpAndSettle();

        expect(
          find.descendant(
            of: find.byType(ListTile),
            matching: find.text('Bandung'),
          ),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
      },
    );
  });
}
