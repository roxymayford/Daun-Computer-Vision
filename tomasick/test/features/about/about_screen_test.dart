import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:tomasick/app/l10n/app_l10n.dart';
import 'package:tomasick/app/router.dart';
import 'package:tomasick/core/config/app_config.dart';
import 'package:tomasick/core/config/app_config_provider.dart';
import 'package:tomasick/core/theme/app_theme.dart';
import 'package:tomasick/features/about/presentation/about_screen.dart';
import 'package:tomasick/features/history/data/drift_scan_repository.dart';
import 'package:tomasick/features/history/domain/scan_record.dart';
import 'package:tomasick/features/history/domain/scan_repository.dart';
import 'package:tomasick/main.dart';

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

Widget _buildShellApp({ScanRepository? scanRepository}) {
  final _MockScanRepository fallbackRepo = _MockScanRepository();
  when(() => fallbackRepo.watchScans(classId: any(named: 'classId')))
      .thenAnswer((_) => Stream<List<ScanRecord>>.value(const <ScanRecord>[]));

  return ProviderScope(
    overrides: [
      onboardingDoneProvider.overrideWithValue(true),
      appConfigProvider.overrideWith((ref) => _testConfig),
      scanRepositoryProvider.overrideWithValue(scanRepository ?? fallbackRepo),
      dashboardScreenBuilderProvider.overrideWithValue(
        (_, _) => const Center(child: Text('Fake Home Screen')),
      ),
      scanScreenBuilderProvider.overrideWithValue(
        (_) => const Center(child: Text('Fake Scan Screen')),
      ),
    ],
    child: const TomasickApp(),
  );
}

void main() {
  // FR-24, TC-28 / SCR-11
  group('SCR-11 AboutScreen', () {
    testWidgets(
      'TC-28: opens from Tentang shell tab without back button and displays version, disclaimer, dataset, and AGPL-3.0',
      (WidgetTester tester) async {
        await tester.pumpWidget(_buildShellApp());
        await tester.pumpAndSettle();

        await tester.tap(find.text('Tentang'));
        await tester.pumpAndSettle();

        expect(find.byIcon(Icons.arrow_back_rounded), findsNothing);
        expect(find.text('Tentang aplikasi'), findsOneWidget);
        expect(find.text('1.0.0'), findsOneWidget);
        expect(
          find.text('yolo26n-E4_merged_640-e2e-w8a32-2026-12-05'),
          findsOneWidget,
        );
        expect(find.text('Alat bantu pengenalan awal'), findsOneWidget);
        expect(find.text('Privasi cuaca'), findsOneWidget);
        expect(
          find.textContaining('tomato-leaf-diseases-0n4pp/tomato-n9beu'),
          findsOneWidget,
        );
        expect(find.textContaining('AGPL-3.0'), findsOneWidget);
        expect(find.textContaining('Open-Meteo.com'), findsOneWidget);

        await tester.ensureVisible(find.text('Lihat lisensi pustaka'));
        await tester.tap(find.text('Lihat lisensi pustaka'));
        await tester.pumpAndSettle();
        expect(find.byType(LicensePage), findsOneWidget);
      },
    );

    testWidgets('renders back button when showBack is true', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [appConfigProvider.overrideWith((ref) => _testConfig)],
          child: MaterialApp(
            theme: AppTheme.light,
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: appSupportedLocales,
            locale: const Locale('id'),
            home: const AboutScreen(showBack: true),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byIcon(Icons.arrow_back_rounded), findsOneWidget);
    });
  });
}
