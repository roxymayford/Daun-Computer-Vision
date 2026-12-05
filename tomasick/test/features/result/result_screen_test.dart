import 'dart:async';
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
import 'package:tomasick/core/detection/confidence_tier.dart';
import 'package:tomasick/core/detection/detection.dart';
import 'package:tomasick/core/detection/detector_repository.dart';
import 'package:tomasick/core/detection/live_detection.dart';
import 'package:tomasick/core/detection/scan_summary.dart';
import 'package:tomasick/core/errors/failure.dart';
import 'package:tomasick/core/errors/result.dart';
import 'package:tomasick/core/theme/app_theme.dart';
import 'package:tomasick/features/disease_info/presentation/disease_detail_screen.dart';
import 'package:tomasick/features/feedback/data/drift_feedback_repository.dart';
import 'package:tomasick/features/feedback/domain/feedback_entry.dart';
import 'package:tomasick/features/feedback/domain/feedback_labels.dart';
import 'package:tomasick/features/feedback/domain/feedback_repository.dart';
import 'package:tomasick/features/history/data/drift_scan_repository.dart';
import 'package:tomasick/features/history/domain/scan_record.dart';
import 'package:tomasick/features/history/domain/scan_repository.dart';
import 'package:tomasick/features/result/data/yolo_detector_repository.dart';
import 'package:tomasick/features/result/domain/still_scan_input.dart';
import 'package:tomasick/features/result/presentation/result_screen.dart';
import 'package:tomasick/features/scan/presentation/widgets/detection_box_overlay.dart';

class _MockDetectorRepository extends Mock implements DetectorRepository {}

class _MockScanRepository extends Mock implements ScanRepository {}

class _MockFeedbackRepository extends Mock implements FeedbackRepository {}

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

ScanRecord _fakeSavedRecord({String classId = 'early_blight'}) {
  return ScanRecord(
    id: 42,
    uuid: 'saved-uuid-42',
    createdAt: DateTime.utc(2026, 12, 5, 10, 0),
    source: ScanSource.capture,
    imagePath: 'scans/2026/12/saved-uuid-42.jpg',
    thumbPath: 'thumbs/saved-uuid-42.jpg',
    resolvedImagePath: '/tmp/saved-uuid-42.jpg',
    resolvedThumbPath: '/tmp/thumbs-saved-uuid-42.jpg',
    imageBytes: 2048,
    tier: ConfidenceTier.confident,
    primaryClassId: classId,
    primaryScore: 0.85,
    candidates: <CandidateScore>[CandidateScore(classId: classId, score: 0.85)],
    modelVersion: _testConfig.modelVersion,
    isCorrected: false,
  );
}

_MockScanRepository _defaultMockScanRepo() {
  final _MockScanRepository repo = _MockScanRepository();
  when(
    () => repo.saveScan(any()),
  ).thenAnswer((_) async => Success<ScanRecord, Failure>(_fakeSavedRecord()));
  return repo;
}

_MockFeedbackRepository _defaultMockFeedbackRepo() {
  final _MockFeedbackRepository repo = _MockFeedbackRepository();
  when(() => repo.watchFeedbackForScan(any()))
      .thenAnswer((_) => Stream<FeedbackEntry?>.value(null));
  return repo;
}

Widget _buildTestRouterApp({
  required DetectorRepository detector,
  required StillScanInput input,
  ScanRepository? scanRepository,
  FeedbackRepository? feedbackRepository,
}) {
  final ScanRepository repo = scanRepository ?? _defaultMockScanRepo();
  final FeedbackRepository fbRepo =
      feedbackRepository ?? _defaultMockFeedbackRepo();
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
      scanRepositoryProvider.overrideWithValue(repo),
      feedbackRepositoryProvider.overrideWithValue(fbRepo),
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
    registerFallbackValue(
      const SaveFeedbackRequest(scanId: 1, correctLabel: 'healthy'),
    );
    registerFallbackValue(
      SaveScanRequest(
        imageBytes: Uint8List(0),
        source: ScanSource.capture,
        summary: const ScanSummary(
          tier: ConfidenceTier.confident,
          primaryClassId: 'healthy',
          primaryScore: 0.9,
          candidates: <CandidateScore>[],
        ),
        detections: const <Detection>[],
        modelVersion: 'test',
      ),
    );
  });

  // TC-06, TC-08, TC-12, TC-13 / FR-07, FR-10, FR-11, FR-16 / SCR-04
  group('SCR-04 ResultScreen states & auto-save', () {
    testWidgets(
      'TC-06 / TC-08: renders 3 boxes, confident disease summary, and auto-saves once',
      (WidgetTester tester) async {
        final Uint8List imgBytes = _testImageBytes();
        final _MockDetectorRepository detector = _MockDetectorRepository();
        final _MockScanRepository scanRepo = _defaultMockScanRepo();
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
            scanRepository: scanRepo,
            input: StillScanInput(
              imageBytes: imgBytes,
              source: ScanSource.capture,
            ),
          ),
        );
        await tester.pumpAndSettle();

        verify(() => scanRepo.saveScan(any())).called(1);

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
        await tester.ensureVisible(find.text('Lihat penanganan'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Lihat penanganan'));
        await tester.pumpAndSettle();
        expect(find.text('Info penyakit'), findsOneWidget);
        expect(find.text('Gejala'), findsOneWidget);
      },
    );

    testWidgets(
      'shows healthy state, Tips perawatan CTA, and auto-saves once',
      (WidgetTester tester) async {
        final Uint8List imgBytes = _testImageBytes();
        final _MockDetectorRepository detector = _MockDetectorRepository();
        final _MockScanRepository scanRepo = _defaultMockScanRepo();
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
            scanRepository: scanRepo,
            input: StillScanInput(
              imageBytes: imgBytes,
              source: ScanSource.gallery,
            ),
          ),
        );
        await tester.pumpAndSettle();

        verify(() => scanRepo.saveScan(any())).called(1);
        expect(find.text('Daun tampak sehat'), findsOneWidget);
        expect(find.text('Sehat'), findsOneWidget);
        expect(find.text('Tips perawatan'), findsOneWidget);
      },
    );

    testWidgets(
      'TC-12: uncertain state displays max 2 candidates, retake CTA, and auto-saves once',
      (WidgetTester tester) async {
        final Uint8List imgBytes = _testImageBytes();
        final _MockDetectorRepository detector = _MockDetectorRepository();
        final _MockScanRepository scanRepo = _defaultMockScanRepo();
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
            scanRepository: scanRepo,
            input: StillScanInput(
              imageBytes: imgBytes,
              source: ScanSource.capture,
            ),
          ),
        );
        await tester.pumpAndSettle();

        verify(() => scanRepo.saveScan(any())).called(1);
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
      'TC-13: notDetected state shows FR-11 guidance, tips button, and never saves to history',
      (WidgetTester tester) async {
        final Uint8List imgBytes = _testImageBytes();
        final _MockDetectorRepository detector = _MockDetectorRepository();
        final _MockScanRepository scanRepo = _defaultMockScanRepo();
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
            scanRepository: scanRepo,
            input: StillScanInput(
              imageBytes: imgBytes,
              source: ScanSource.capture,
            ),
          ),
        );
        await tester.pumpAndSettle();

        verifyNever(() => scanRepo.saveScan(any()));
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
      'StorageFailure during auto-save still renders result and shows snackbar',
      (WidgetTester tester) async {
        final Uint8List imgBytes = _testImageBytes();
        final _MockDetectorRepository detector = _MockDetectorRepository();
        final _MockScanRepository scanRepo = _MockScanRepository();
        when(() => detector.detectImage(any())).thenAnswer(
          (_) async => Success<StillDetectionOutput, Failure>(
            StillDetectionOutput(
              imageBytes: imgBytes,
              imageWidth: 200,
              imageHeight: 150,
              detections: <Detection>[_fakeBox('early_blight', 0.85, 0)],
              inferenceMs: 25,
            ),
          ),
        );
        when(() => scanRepo.saveScan(any())).thenAnswer(
          (_) async =>
              const Err<ScanRecord, Failure>(StorageFailure('Disk penuh')),
        );

        await tester.pumpWidget(
          _buildTestRouterApp(
            detector: detector,
            scanRepository: scanRepo,
            input: StillScanInput(
              imageBytes: imgBytes,
              source: ScanSource.capture,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Terindikasi penyakit'), findsOneWidget);
        expect(find.text('Bercak kering (early blight)'), findsOneWidget);
        expect(
          find.text('Hasil tampil, tetapi gagal disimpan ke riwayat lokal.'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'error state renders ImageDecodeFailure message and back button',
      (WidgetTester tester) async {
        final _MockDetectorRepository detector = _MockDetectorRepository();
        final _MockScanRepository scanRepo = _defaultMockScanRepo();
        when(() => detector.detectImage(any())).thenAnswer(
          (_) async => const Err<StillDetectionOutput, Failure>(
            ImageDecodeFailure('Corrupt bytes'),
          ),
        );

        await tester.pumpWidget(
          _buildTestRouterApp(
            detector: detector,
            scanRepository: scanRepo,
            input: StillScanInput(
              imageBytes: Uint8List.fromList(<int>[1, 2, 3]),
              source: ScanSource.gallery,
            ),
          ),
        );
        await tester.pumpAndSettle();

        verifyNever(() => scanRepo.saveScan(any()));
        expect(find.text('Foto tidak dapat diproses'), findsOneWidget);
        expect(find.text('Kembali'), findsOneWidget);
      },
    );

    testWidgets(
      'TC-20: Hasil salah opens SCR-07 feedback sheet and marks Dikoreksi on save',
      (WidgetTester tester) async {
        final Uint8List imgBytes = _testImageBytes();
        final _MockDetectorRepository detector = _MockDetectorRepository();
        when(() => detector.detectImage(any())).thenAnswer(
          (_) async => Success<StillDetectionOutput, Failure>(
            StillDetectionOutput(
              imageBytes: imgBytes,
              imageWidth: 200,
              imageHeight: 150,
              detections: <Detection>[_fakeBox('early_blight', 0.85, 0)],
              inferenceMs: 25,
            ),
          ),
        );

        final StreamController<FeedbackEntry?> fbStream =
            StreamController<FeedbackEntry?>.broadcast();
        addTearDown(fbStream.close);
        FeedbackEntry? currentFeedback;

        final _MockFeedbackRepository fbRepo = _MockFeedbackRepository();
        when(() => fbRepo.watchFeedbackForScan(42)).thenAnswer((_) async* {
          yield currentFeedback;
          yield* fbStream.stream;
        });
        when(() => fbRepo.saveFeedback(any())).thenAnswer((inv) async {
          final SaveFeedbackRequest req =
              inv.positionalArguments.first as SaveFeedbackRequest;
          currentFeedback = FeedbackEntry(
            id: 1,
            scanId: req.scanId,
            createdAt: DateTime.utc(2026, 12, 5),
            correctLabel: req.correctLabel,
            note: req.note,
            exportedAt: null,
          );
          fbStream.add(currentFeedback);
          return Success<FeedbackEntry, Failure>(currentFeedback!);
        });

        await tester.pumpWidget(
          _buildTestRouterApp(
            detector: detector,
            feedbackRepository: fbRepo,
            input: StillScanInput(
              imageBytes: imgBytes,
              source: ScanSource.capture,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Dikoreksi'), findsNothing);
        await tester.ensureVisible(find.text('Hasil salah?'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Hasil salah?'));
        await tester.pumpAndSettle();

        expect(find.text('Koreksi hasil'), findsOneWidget);
        await tester.ensureVisible(find.text('Bukan daun tomat'));
        await tester.tap(find.text('Bukan daun tomat'));
        await tester.ensureVisible(find.text('Simpan koreksi'));
        await tester.tap(find.text('Simpan koreksi'));
        await tester.pumpAndSettle();

        final SaveFeedbackRequest captured =
            verify(() => fbRepo.saveFeedback(captureAny())).captured.single
                as SaveFeedbackRequest;
        expect(captured.scanId, 42);
        expect(captured.correctLabel, feedbackLabelNotTomato);
        expect(find.text('Koreksi tersimpan di ponsel.'), findsOneWidget);
        expect(find.text('Dikoreksi'), findsOneWidget);
        expect(find.text('Ubah koreksi'), findsOneWidget);
      },
    );
  });
}
