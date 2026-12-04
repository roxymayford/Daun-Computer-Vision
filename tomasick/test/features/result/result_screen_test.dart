import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:image/image.dart' as img;
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:tomasick/app/l10n/app_l10n.dart';
import 'package:tomasick/app/router.dart';
import 'package:tomasick/core/config/app_config.dart';
import 'package:tomasick/core/config/app_config_provider.dart';
import 'package:tomasick/core/detection/detection.dart';
import 'package:tomasick/core/detection/detector_repository.dart';
import 'package:tomasick/core/detection/live_detection.dart';
import 'package:tomasick/core/errors/failure.dart';
import 'package:tomasick/core/errors/result.dart';
import 'package:tomasick/core/theme/app_theme.dart';
import 'package:tomasick/features/disease_info/presentation/disease_detail_screen.dart';
import 'package:tomasick/features/result/data/yolo_detector_repository.dart';
import 'package:tomasick/features/result/domain/still_scan_input.dart';
import 'package:tomasick/features/result/presentation/result_screen.dart';
import 'package:tomasick/features/scan/presentation/widgets/detection_box_overlay.dart';

class _MockDetectorRepository extends Mock implements DetectorRepository {}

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

Uint8List _testImageBytes() {
  final img.Image canvas = img.Image(width: 200, height: 150);
  img.fill(canvas, color: img.ColorRgb8(64, 128, 56));
  return Uint8List.fromList(img.encodeJpg(canvas, quality: 80));
}

Detection _fakeBox(String classId, double score, double offset) {
  return Detection(
    classId: classId,
    score: score,
    box: BoxRect(
      left: 10 + offset,
      top: 10 + offset,
      right: 90 + offset,
      bottom: 90 + offset,
    ),
    normalizedBox: NormalizedBox(
      left: (10 + offset) / 200,
      top: (10 + offset) / 150,
      right: (90 + offset) / 200,
      bottom: (90 + offset) / 150,
    ),
  );
}

Widget _buildTestRouterApp({
  required DetectorRepository detector,
  required StillScanInput input,
}) {
  final GoRouter router = GoRouter(
    initialLocation: AppRoutes.scanResult,
    routes: <RouteBase>[
      GoRoute(
        path: AppRoutes.scan,
        builder: (_, _) => const Scaffold(body: Center(child: Text('Scan'))),
      ),
      GoRoute(
        path: AppRoutes.scanResult,
        builder: (_, _) => ResultScreen(input: input),
      ),
      GoRoute(
        path: AppRoutes.diseaseDetailPattern,
        builder: (_, GoRouterState state) =>
            DiseaseDetailScreen(classId: state.pathParameters['classId'] ?? ''),
      ),
    ],
  );

  return ProviderScope(
    overrides: [
      appConfigProvider.overrideWith((ref) => _testConfig),
      detectorRepositoryProvider.overrideWithValue(detector),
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
  setUpAll(() {
    registerFallbackValue(Uint8List(0));
  });

  // TC-08, TC-12, TC-13 / FR-07, FR-10, FR-11 / SCR-04
  group('SCR-04 ResultScreen states', () {
    testWidgets(
      'TC-08: renders all 3 detection boxes and confident disease summary',
      (WidgetTester tester) async {
        final Uint8List imgBytes = _testImageBytes();
        final _MockDetectorRepository detector = _MockDetectorRepository();
        when(() => detector.detectImage(any())).thenAnswer(
          (_) async => Success<StillDetectionOutput, Failure>(
            StillDetectionOutput(
              imageBytes: imgBytes,
              imageWidth: 200,
              imageHeight: 150,
              detections: <Detection>[
                _fakeBox('early_blight', 0.85, 0),
                _fakeBox('septoria_spot', 0.72, 20),
                _fakeBox('healthy', 0.68, 40),
              ],
              inferenceMs: 35,
            ),
          ),
        );

        await tester.pumpWidget(
          _buildTestRouterApp(
            detector: detector,
            input: StillScanInput(
              imageBytes: imgBytes,
              source: ScanSource.capture,
            ),
          ),
        );
        await tester.pumpAndSettle();

        final DetectionBoxOverlay overlay = tester.widget<DetectionBoxOverlay>(
          find.byType(DetectionBoxOverlay),
        );
        expect(overlay.detections.length, 3);
        expect(find.text('Terindikasi penyakit'), findsOneWidget);
        expect(find.text('Bercak kering (early blight)'), findsOneWidget);
        expect(find.text('Tingkat keyakinan 85%'), findsOneWidget);
        expect(find.text('Lihat penanganan'), findsOneWidget);
        expect(find.text('Hasil salah?'), findsOneWidget);

        // Tap primary CTA opens SCR-05 Info Penyakit.
        await tester.tap(find.text('Lihat penanganan'));
        await tester.pumpAndSettle();
        expect(find.text('Info penyakit'), findsOneWidget);
        expect(find.text('Gejala'), findsOneWidget);
      },
    );

    testWidgets('shows healthy state and Tips perawatan CTA when healthy', (
      WidgetTester tester,
    ) async {
      final Uint8List imgBytes = _testImageBytes();
      final _MockDetectorRepository detector = _MockDetectorRepository();
      when(() => detector.detectImage(any())).thenAnswer(
        (_) async => Success<StillDetectionOutput, Failure>(
          StillDetectionOutput(
            imageBytes: imgBytes,
            imageWidth: 200,
            imageHeight: 150,
            detections: <Detection>[_fakeBox('healthy', 0.91, 0)],
            inferenceMs: 28,
          ),
        ),
      );

      await tester.pumpWidget(
        _buildTestRouterApp(
          detector: detector,
          input: StillScanInput(
            imageBytes: imgBytes,
            source: ScanSource.gallery,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Daun tampak sehat'), findsOneWidget);
      expect(find.text('Sehat'), findsOneWidget);
      expect(find.text('Tips perawatan'), findsOneWidget);
    });

    testWidgets(
      'TC-12: uncertain state displays at most 2 distinct candidates and retake CTA',
      (WidgetTester tester) async {
        final Uint8List imgBytes = _testImageBytes();
        final _MockDetectorRepository detector = _MockDetectorRepository();
        when(() => detector.detectImage(any())).thenAnswer(
          (_) async => Success<StillDetectionOutput, Failure>(
            StillDetectionOutput(
              imageBytes: imgBytes,
              imageWidth: 200,
              imageHeight: 150,
              detections: <Detection>[
                _fakeBox('early_blight', 0.58, 0),
                _fakeBox('target_spot', 0.51, 20),
                _fakeBox('septoria_spot', 0.42, 40),
              ],
              inferenceMs: 31,
            ),
          ),
        );

        await tester.pumpWidget(
          _buildTestRouterApp(
            detector: detector,
            input: StillScanInput(
              imageBytes: imgBytes,
              source: ScanSource.capture,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.text(
            'Hasil kurang yakin. Foto ulang lebih dekat dengan cahaya cukup.',
          ),
          findsOneWidget,
        );
        expect(find.text('Bercak kering (early blight)'), findsOneWidget);
        expect(find.text('Bercak target'), findsOneWidget);
        expect(find.text('Bercak septoria'), findsNothing);
        expect(find.text('Foto ulang'), findsOneWidget);

        // Tap a candidate opens SCR-05.
        await tester.tap(find.text('Bercak target'));
        await tester.pumpAndSettle();
        expect(find.text('Info penyakit'), findsOneWidget);
        expect(find.text('Target spot'), findsOneWidget);
      },
    );

    testWidgets(
      'TC-13: notDetected state shows FR-11 guidance and tips button',
      (WidgetTester tester) async {
        final Uint8List imgBytes = _testImageBytes();
        final _MockDetectorRepository detector = _MockDetectorRepository();
        when(() => detector.detectImage(any())).thenAnswer(
          (_) async => Success<StillDetectionOutput, Failure>(
            StillDetectionOutput(
              imageBytes: imgBytes,
              imageWidth: 200,
              imageHeight: 150,
              detections: const <Detection>[],
              inferenceMs: 22,
            ),
          ),
        );

        await tester.pumpWidget(
          _buildTestRouterApp(
            detector: detector,
            input: StillScanInput(
              imageBytes: imgBytes,
              source: ScanSource.capture,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Tidak menemukan daun tomat'), findsOneWidget);
        expect(find.text('Lihat tips foto'), findsOneWidget);
        expect(find.text('Foto ulang'), findsOneWidget);

        await tester.tap(find.text('Lihat tips foto'));
        await tester.pumpAndSettle();
        expect(find.text('Tips memotret daun tomat'), findsOneWidget);
        expect(find.text('Satu daun penuh di bingkai'), findsOneWidget);
      },
    );

    testWidgets(
      'error state renders ImageDecodeFailure message and back button',
      (WidgetTester tester) async {
        final _MockDetectorRepository detector = _MockDetectorRepository();
        when(() => detector.detectImage(any())).thenAnswer(
          (_) async => const Err<StillDetectionOutput, Failure>(
            ImageDecodeFailure('Corrupt bytes'),
          ),
        );

        await tester.pumpWidget(
          _buildTestRouterApp(
            detector: detector,
            input: StillScanInput(
              imageBytes: Uint8List.fromList(<int>[1, 2, 3]),
              source: ScanSource.gallery,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Foto tidak dapat diproses'), findsOneWidget);
        expect(find.text('Kembali'), findsOneWidget);
      },
    );
  });
}
