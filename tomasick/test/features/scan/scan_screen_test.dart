import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:tomasick/core/config/app_config.dart';
import 'package:tomasick/core/config/app_config_provider.dart';
import 'package:tomasick/core/detection/live_detection.dart';
import 'package:tomasick/features/scan/domain/camera_permission_repository.dart';
import 'package:tomasick/features/scan/domain/camera_permission_state.dart';
import 'package:tomasick/features/scan/presentation/camera_permission_controller.dart';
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
  // TC-02 / TC-03 / FR-02 / FR-03 / SCR-02 / SCR-08
  group('SCR-02 ScanScreen live feed & overlays', () {
    testWidgets(
      'shows empty guide initially, renders Indonesian label on detections, '
      'and stops feed when switching tabs',
      (WidgetTester tester) async {
        final repo = _MockPermissionRepo();
        when(repo.checkStatus)
            .thenAnswer((_) async => CameraPermissionState.granted);

        bool? lastFeedActive;
        ValueChanged<List<LiveDetection>>? emitDetections;
        VoidCallback? notifyModelLoaded;

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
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
              }) {
                lastFeedActive = isActive;
                emitDetections = onDetections;
                notifyModelLoaded = onModelLoaded;
                return ColoredBox(
                  key: Key('fake_camera_feed_$isActive'),
                  color: Colors.black,
                );
              }),
            ],
            child: const TomasickApp(),
          ),
        );
        await tester.pumpAndSettle();

        expect(lastFeedActive, isTrue);
        expect(find.text('Menyiapkan kamera dan model...'), findsOneWidget);
        expect(find.text('Tips foto'), findsOneWidget);

        // Once the model finishes loading without detections yet, show guide prompt.
        notifyModelLoaded!();
        await tester.pump();
        expect(
          find.text('Arahkan ke satu daun tomat, lebih dekat'),
          findsOneWidget,
        );

        // Emit 4 detections including one below 0.35 that must be ignored.
        emitDetections!(const <LiveDetection>[
          LiveDetection(
            classId: 'early_blight',
            score: 0.87,
            box: NormalizedBox(left: 0.1, top: 0.1, right: 0.5, bottom: 0.5),
          ),
          LiveDetection(
            classId: 'healthy',
            score: 0.72,
            box: NormalizedBox(left: 0.5, top: 0.1, right: 0.9, bottom: 0.5),
          ),
          LiveDetection(
            classId: 'late_blight',
            score: 0.45,
            box: NormalizedBox(left: 0.1, top: 0.5, right: 0.4, bottom: 0.8),
          ),
          LiveDetection(
            classId: 'leaf_mold',
            score: 0.36,
            box: NormalizedBox(left: 0.5, top: 0.5, right: 0.8, bottom: 0.8),
          ),
          LiveDetection(
            classId: 'mosaic_virus',
            score: 0.20,
            box: NormalizedBox(left: 0.2, top: 0.2, right: 0.3, bottom: 0.3),
          ),
        ]);
        await tester.pump();

        expect(find.text('Bercak kering (early blight) 87%'), findsOneWidget);
        expect(find.text('Terindikasi penyakit'), findsOneWidget);

        // Switch away to Riwayat tab; live feed must become inactive (FR-03).
        await tester.tap(find.text('Riwayat'));
        await tester.pumpAndSettle();
        expect(lastFeedActive, isFalse);

        // Switch back to Scan tab; live feed resumes.
        await tester.tap(find.byTooltip('Scan'));
        await tester.pumpAndSettle();
        expect(lastFeedActive, isTrue);
      },
    );

    testWidgets('shows SCR-08 when camera permission is denied', (
      WidgetTester tester,
    ) async {
      final repo = _MockPermissionRepo();
      when(repo.checkStatus)
          .thenAnswer((_) async => CameraPermissionState.denied);
      when(repo.request).thenAnswer((_) async => CameraPermissionState.denied);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appConfigProvider.overrideWith((ref) => _testConfig),
            cameraPermissionRepositoryProvider.overrideWithValue(repo),
          ],
          child: const TomasickApp(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Izinkan kamera untuk memindai daun'), findsOneWidget);
      expect(find.text('Izinkan kamera'), findsOneWidget);
      expect(find.text('Pilih dari galeri'), findsOneWidget);
    });
  });
}
