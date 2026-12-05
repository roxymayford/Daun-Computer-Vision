import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:tomasick/app/l10n/app_l10n.dart';
import 'package:tomasick/app/router.dart';
import 'package:tomasick/core/config/app_config.dart';
import 'package:tomasick/core/config/app_config_provider.dart';
import 'package:tomasick/core/theme/app_theme.dart';
import 'package:tomasick/features/about/presentation/about_screen.dart';
import 'package:tomasick/features/disease_info/presentation/encyclopedia_screen.dart';
import 'package:tomasick/features/history/data/drift_scan_repository.dart';
import 'package:tomasick/features/history/domain/scan_record.dart';
import 'package:tomasick/features/history/domain/scan_repository.dart';
import 'package:tomasick/features/history/presentation/history_screen.dart';

class _MockScanRepository extends Mock implements ScanRepository {}

const AppConfig _testConfig = AppConfig(
  modelAsset: 'assets/models/best.tflite',
  modelVersion: 'yolo26n-E4_merged_640-e2e-w8a32-2026-12-05',
  pluginConfThreshold: 0.35,
  tierConfidentMin: 0.65,
  tierUncertainMin: 0.35,
  liveMaxFps: 10,
  liveStabilizerWindowMs: 1000,
  maxCandidates: 2,
);

Widget _buildRouterApp({
  required String initialLocation,
  ScanRepository? scanRepository,
}) {
  final _MockScanRepository fallbackRepo = _MockScanRepository();
  when(() => fallbackRepo.watchScans(classId: any(named: 'classId')))
      .thenAnswer((_) => Stream<List<ScanRecord>>.value(const <ScanRecord>[]));

  final GoRouter router = GoRouter(
    initialLocation: initialLocation,
    routes: <RouteBase>[
      GoRoute(
        path: AppRoutes.history,
        builder: (_, _) => Scaffold(body: HistoryScreen(onGoToScan: () {})),
      ),
      GoRoute(
        path: AppRoutes.diseases,
        builder: (_, _) => const Scaffold(body: EncyclopediaScreen()),
      ),
      GoRoute(path: AppRoutes.about, builder: (_, _) => const AboutScreen()),
    ],
  );

  return ProviderScope(
    overrides: [
      appConfigProvider.overrideWith((ref) => _testConfig),
      scanRepositoryProvider.overrideWithValue(scanRepository ?? fallbackRepo),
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
  // FR-24, TC-28 / SCR-11
  group('SCR-11 AboutScreen', () {
    testWidgets(
      'TC-28: displays app version, dynamic model_version, disclaimer, dataset, and AGPL-3.0 license',
      (WidgetTester tester) async {
        await tester.pumpWidget(
          _buildRouterApp(initialLocation: AppRoutes.about),
        );
        await tester.pumpAndSettle();

        expect(find.text('Tentang aplikasi'), findsOneWidget);
        expect(find.text('1.0.0'), findsOneWidget);
        expect(
          find.text('yolo26n-E4_merged_640-e2e-w8a32-2026-12-05'),
          findsOneWidget,
        );
        expect(find.text('Alat bantu pengenalan awal'), findsOneWidget);
        expect(
          find.textContaining('tomato-leaf-diseases-0n4pp/tomato-n9beu'),
          findsOneWidget,
        );
        expect(find.textContaining('AGPL-3.0'), findsOneWidget);

        await tester.ensureVisible(find.text('Lihat lisensi pustaka'));
        await tester.tap(find.text('Lihat lisensi pustaka'));
        await tester.pumpAndSettle();
        expect(find.byType(LicensePage), findsOneWidget);
      },
    );

    testWidgets(
      'opens AboutScreen from EncyclopediaScreen and HistoryScreen info buttons',
      (WidgetTester tester) async {
        await tester.pumpWidget(
          _buildRouterApp(initialLocation: AppRoutes.diseases),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byTooltip('Tentang aplikasi'));
        await tester.pumpAndSettle();
        expect(find.text('Alat bantu pengenalan awal'), findsOneWidget);

        await tester.pumpWidget(
          _buildRouterApp(initialLocation: AppRoutes.history),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byTooltip('Tentang aplikasi'));
        await tester.pumpAndSettle();
        expect(find.text('Alat bantu pengenalan awal'), findsOneWidget);
      },
    );
  });
}
