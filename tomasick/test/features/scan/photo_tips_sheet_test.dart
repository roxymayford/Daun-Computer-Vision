import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:tomasick/app/l10n/app_l10n.dart';
import 'package:tomasick/app/router.dart';
import 'package:tomasick/core/config/app_config.dart';
import 'package:tomasick/core/config/app_config_provider.dart';
import 'package:tomasick/core/detection/live_detection.dart';
import 'package:tomasick/core/theme/app_theme.dart';
import 'package:tomasick/features/scan/domain/camera_permission_repository.dart';
import 'package:tomasick/features/scan/domain/camera_permission_state.dart';
import 'package:tomasick/features/scan/presentation/camera_permission_controller.dart';
import 'package:tomasick/features/scan/presentation/scan_camera_handle.dart';
import 'package:tomasick/features/scan/presentation/widgets/photo_tips_sheet.dart';
import 'package:tomasick/features/scan/presentation/widgets/yolo_camera_feed.dart';
import 'package:tomasick/main.dart';

class _MockPermissionRepo extends Mock implements CameraPermissionRepository {}

const AppConfig _testConfig = AppConfig(
  modelAsset: 'assets/models/best.tflite',
  modelVersion: 'yolo26n-E3_n_640-e2e-w8a32-2026-12-04',
  pluginConfThreshold: 0.35,
  tierConfidentMin: 0.65,
  tierUncertainMin: 0.35,
  liveMaxFps: 10,
  liveStabilizerWindowMs: 1000,
  maxCandidates: 2,
);

void main() {
  // TC-17 / FR-15 / SCR-02 -> SCR-03
  group('TC-17 PhotoTipsSheet (SCR-03)', () {
    testWidgets(
      'tapping Tips foto on SCR-02 pauses camera and opens SCR-03 with 4 tips',
      (WidgetTester tester) async {
        final repo = _MockPermissionRepo();
        when(repo.checkStatus)
            .thenAnswer((_) async => CameraPermissionState.granted);

        bool? lastFeedActive;

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              onboardingDoneProvider.overrideWithValue(true),
              dashboardScreenBuilderProvider.overrideWithValue(
                (_, _) => const SizedBox.shrink(),
              ),
              appConfigProvider.overrideWith((ref) => _testConfig),
              cameraPermissionRepositoryProvider.overrideWithValue(repo),
              cameraFeedBuilderProvider.overrideWithValue((
                BuildContext context, {
                required AppConfig config,
                required bool isActive,
                required bool torchEnabled,
                required ValueChanged<List<LiveDetection>> onDetections,
                required ValueChanged<String> onModelError,
                required VoidCallback onModelLoaded,
                ScanCameraHandle? captureHandle,
              }) {
                lastFeedActive = isActive;
                return const ColoredBox(color: Colors.black);
              }),
            ],
            child: const TomasickApp(),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byTooltip('Scan'));
        await tester.pumpAndSettle();

        expect(lastFeedActive, isTrue);

        await tester.tap(find.text('Tips foto'));
        await tester.pumpAndSettle();

        expect(lastFeedActive, isFalse);
        expect(find.text('Tips memotret daun tomat'), findsOneWidget);
        expect(find.text('Satu daun penuh di bingkai'), findsOneWidget);
        expect(find.text('Jarak sekitar 20 sampai 30 cm'), findsOneWidget);
        expect(
          find.text('Cahaya cukup, jangan lawan matahari'),
          findsOneWidget,
        );
        expect(find.text('Tahan tangan agar tidak blur'), findsOneWidget);

        await tester.tap(find.text('Mengerti'));
        await tester.pumpAndSettle();

        expect(find.text('Tips memotret daun tomat'), findsNothing);
        expect(lastFeedActive, isTrue);
      },
    );

    testWidgets('renders cleanly at 1.3x textScaler without overflow', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: appSupportedLocales,
          locale: const Locale('id'),
          home: MediaQuery(
            data: const MediaQueryData(
              size: Size(360, 640),
              textScaler: TextScaler.linear(1.3),
            ),
            child: const Scaffold(body: PhotoTipsSheet()),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Tips memotret daun tomat'), findsOneWidget);
      expect(find.text('Mengerti'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
