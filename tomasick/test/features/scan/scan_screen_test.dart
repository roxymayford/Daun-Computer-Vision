import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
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
import 'package:tomasick/features/feedback/data/drift_feedback_repository.dart';
import 'package:tomasick/features/feedback/domain/feedback_entry.dart';
import 'package:tomasick/features/feedback/domain/feedback_repository.dart';
import 'package:tomasick/features/history/data/drift_scan_repository.dart';
import 'package:tomasick/features/history/domain/scan_record.dart';
import 'package:tomasick/features/history/domain/scan_repository.dart';
import 'package:tomasick/features/result/data/yolo_detector_repository.dart';
import 'package:tomasick/features/result/domain/still_scan_input.dart';
import 'package:tomasick/features/scan/data/image_picker_gallery_repository.dart';
import 'package:tomasick/features/scan/domain/camera_permission_repository.dart';
import 'package:tomasick/features/scan/domain/camera_permission_state.dart';
import 'package:tomasick/features/scan/domain/gallery_image_picker.dart';
import 'package:tomasick/features/scan/presentation/camera_permission_controller.dart';
import 'package:tomasick/features/scan/presentation/scan_camera_handle.dart';
import 'package:tomasick/features/scan/presentation/widgets/yolo_camera_feed.dart';
import 'package:tomasick/main.dart';

class _MockPermissionRepo extends Mock implements CameraPermissionRepository {}

class _MockGalleryPicker extends Mock implements GalleryImagePicker {}

class _MockDetectorRepo extends Mock implements DetectorRepository {}

class _MockScanRepository extends Mock implements ScanRepository {}

class _MockFeedbackRepository extends Mock implements FeedbackRepository {}

_MockFeedbackRepository _defaultMockFeedbackRepo() {
  final _MockFeedbackRepository repo = _MockFeedbackRepository();
  when(() => repo.watchFeedbackForScan(any()))
      .thenAnswer((_) => Stream<FeedbackEntry?>.value(null));
  return repo;
}

_MockScanRepository _defaultMockScanRepo() {
  final _MockScanRepository repo = _MockScanRepository();
  when(() => repo.watchScans(classId: any(named: 'classId')))
      .thenAnswer((_) => Stream<List<ScanRecord>>.value(const <ScanRecord>[]));
  when(() => repo.saveScan(any())).thenAnswer(
    (_) async => Success<ScanRecord, Failure>(
      ScanRecord(
        id: 1,
        uuid: 'scan-test-1',
        createdAt: DateTime.utc(2026, 12, 5),
        source: ScanSource.capture,
        imagePath: 'scans/2026/12/scan-test-1.jpg',
        thumbPath: 'thumbs/scan-test-1.jpg',
        resolvedImagePath: '/tmp/scan-test-1.jpg',
        resolvedThumbPath: '/tmp/thumb-scan-test-1.jpg',
        imageBytes: 1024,
        tier: ConfidenceTier.confident,
        primaryClassId: 'healthy',
        primaryScore: 0.9,
        candidates: const <CandidateScore>[
          CandidateScore(classId: 'healthy', score: 0.9),
        ],
        modelVersion: _testConfig.modelVersion,
        isCorrected: false,
      ),
    ),
  );
  return repo;
}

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
  final img.Image canvas = img.Image(width: 160, height: 120);
  img.fill(canvas, color: img.ColorRgb8(80, 140, 60));
  return Uint8List.fromList(img.encodeJpg(canvas, quality: 80));
}

void main() {
  setUpAll(() {
    registerFallbackValue(Uint8List(0));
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

  // TC-02 / TC-03 / FR-02 / FR-03 / FR-05 / FR-06 / SCR-02 / SCR-08
  group('SCR-02 ScanScreen live feed, capture, and gallery', () {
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
              onboardingDoneProvider.overrideWithValue(true),
              dashboardScreenBuilderProvider.overrideWithValue(
                (_, _) => const SizedBox.shrink(),
              ),
              appConfigProvider.overrideWith((ref) => _testConfig),
              cameraPermissionRepositoryProvider.overrideWithValue(repo),
              scanRepositoryProvider.overrideWithValue(_defaultMockScanRepo()),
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

        await tester.tap(find.byTooltip('Scan'));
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

    testWidgets('FR-05 capture stops live feed and opens SCR-04 ResultScreen', (
      WidgetTester tester,
    ) async {
      final Uint8List imgBytes = _testImageBytes();
      final repo = _MockPermissionRepo();
      final detector = _MockDetectorRepo();
      when(repo.checkStatus)
          .thenAnswer((_) async => CameraPermissionState.granted);
      when(() => detector.detectImage(any())).thenAnswer(
        (_) async => Success<StillDetectionOutput, Failure>(
          StillDetectionOutput(
            imageBytes: imgBytes,
            imageWidth: 160,
            imageHeight: 120,
            detections: const <Detection>[
              Detection(
                classId: 'bacterial_spot',
                score: 0.82,
                box: BoxRect(left: 10, top: 10, right: 100, bottom: 100),
                normalizedBox: NormalizedBox(
                  left: 0.06,
                  top: 0.08,
                  right: 0.62,
                  bottom: 0.83,
                ),
              ),
            ],
            inferenceMs: 25,
          ),
        ),
      );

      bool? lastFeedActive;
      VoidCallback? notifyModelLoaded;

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            onboardingDoneProvider.overrideWithValue(true),
            dashboardScreenBuilderProvider.overrideWithValue(
              (_, _) => const SizedBox.shrink(),
            ),
            appConfigProvider.overrideWith((ref) => _testConfig),
            cameraPermissionRepositoryProvider.overrideWithValue(repo),
            detectorRepositoryProvider.overrideWithValue(detector),
            scanRepositoryProvider.overrideWithValue(_defaultMockScanRepo()),
            feedbackRepositoryProvider.overrideWithValue(
              _defaultMockFeedbackRepo(),
            ),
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
              notifyModelLoaded = onModelLoaded;
              if (isActive) {
                captureHandle?.attach(() async => imgBytes);
              } else {
                captureHandle?.detach();
              }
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

      await tester.tap(find.byTooltip('Scan'));
      await tester.pumpAndSettle();

      notifyModelLoaded!();
      await tester.pump();

      await tester.tap(find.text('Ambil foto'));
      await tester.pumpAndSettle();

      expect(lastFeedActive, isFalse);
      expect(find.text('Bercak bakteri'), findsOneWidget);
      expect(find.text('Lihat penanganan'), findsOneWidget);
    });

    testWidgets(
      'SCR-08 permission denied allows gallery pick and navigates to SCR-04',
      (WidgetTester tester) async {
        final Uint8List imgBytes = _testImageBytes();
        final repo = _MockPermissionRepo();
        final gallery = _MockGalleryPicker();
        final detector = _MockDetectorRepo();
        when(repo.checkStatus)
            .thenAnswer((_) async => CameraPermissionState.denied);
        when(repo.request)
            .thenAnswer((_) async => CameraPermissionState.denied);
        when(gallery.pickImageBytes)
            .thenAnswer((_) async => Success<Uint8List?, Failure>(imgBytes));
        when(() => detector.detectImage(any())).thenAnswer(
          (_) async => Success<StillDetectionOutput, Failure>(
            StillDetectionOutput(
              imageBytes: imgBytes,
              imageWidth: 160,
              imageHeight: 120,
              detections: const <Detection>[
                Detection(
                  classId: 'healthy',
                  score: 0.92,
                  box: BoxRect(left: 10, top: 10, right: 120, bottom: 100),
                  normalizedBox: NormalizedBox(
                    left: 0.06,
                    top: 0.08,
                    right: 0.75,
                    bottom: 0.83,
                  ),
                ),
              ],
              inferenceMs: 20,
            ),
          ),
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              onboardingDoneProvider.overrideWithValue(true),
              dashboardScreenBuilderProvider.overrideWithValue(
                (_, _) => const SizedBox.shrink(),
              ),
              appConfigProvider.overrideWith((ref) => _testConfig),
              cameraPermissionRepositoryProvider.overrideWithValue(repo),
              galleryImagePickerProvider.overrideWithValue(gallery),
              detectorRepositoryProvider.overrideWithValue(detector),
              scanRepositoryProvider.overrideWithValue(_defaultMockScanRepo()),
              feedbackRepositoryProvider.overrideWithValue(
                _defaultMockFeedbackRepo(),
              ),
            ],
            child: const TomasickApp(),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byTooltip('Scan'));
        await tester.pumpAndSettle();

        expect(find.text('Izinkan kamera untuk memindai daun'), findsOneWidget);
        expect(find.text('Izinkan kamera'), findsOneWidget);
        expect(find.text('Pilih dari galeri'), findsOneWidget);

        await tester.tap(find.text('Pilih dari galeri'));
        await tester.pumpAndSettle();

        expect(find.text('Daun tampak sehat'), findsOneWidget);
        expect(find.text('Tips perawatan'), findsOneWidget);
      },
    );
  });
}
