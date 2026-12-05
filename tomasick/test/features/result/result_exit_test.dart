import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:tomasick/app/nav_branch.dart';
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
import 'package:tomasick/features/locations/data/drift_location_repository.dart';
import 'package:tomasick/features/locations/domain/location_repository.dart';
import 'package:tomasick/features/locations/domain/location_tag.dart';
import 'package:tomasick/features/result/data/yolo_detector_repository.dart';
import 'package:tomasick/features/result/domain/still_scan_input.dart';
import 'package:tomasick/features/scan/domain/camera_permission_repository.dart';
import 'package:tomasick/features/scan/domain/camera_permission_state.dart';
import 'package:tomasick/features/scan/presentation/camera_permission_controller.dart';
import 'package:tomasick/features/scan/presentation/scan_camera_handle.dart';
import 'package:tomasick/features/scan/presentation/widgets/yolo_camera_feed.dart';
import 'package:tomasick/main.dart';

class _MockPermissionRepo extends Mock implements CameraPermissionRepository {}

class _MockDetectorRepo extends Mock implements DetectorRepository {}

class _MockScanRepository extends Mock implements ScanRepository {}

class _MockFeedbackRepository extends Mock implements FeedbackRepository {}

class _MockLocationRepository extends Mock implements LocationRepository {}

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

  // TC-34 / FR-01 / FR-25
  group('TC-34 ResultScreen exit behavior', () {
    testWidgets(
      'back returns ResultExit.done (moves to Beranda) while Foto ulang returns ResultExit.retake (stays on Scan)',
      (WidgetTester tester) async {
        final Uint8List imgBytes = _testImageBytes();
        final _MockPermissionRepo permRepo = _MockPermissionRepo();
        final _MockDetectorRepo detector = _MockDetectorRepo();
        final _MockScanRepository scanRepo = _MockScanRepository();
        final _MockFeedbackRepository fbRepo = _MockFeedbackRepository();
        final _MockLocationRepository locRepo = _MockLocationRepository();

        when(permRepo.checkStatus)
            .thenAnswer((_) async => CameraPermissionState.granted);
        when(() => scanRepo.watchScans(classId: any(named: 'classId')))
            .thenAnswer(
              (_) => Stream<List<ScanRecord>>.value(const <ScanRecord>[]),
            );
        when(() => locRepo.watchLocations()).thenAnswer(
          (_) => Stream<List<LocationTag>>.value(const <LocationTag>[]),
        );
        when(() => fbRepo.watchFeedbackForScan(any()))
            .thenAnswer((_) => Stream<FeedbackEntry?>.value(null));
        when(() => scanRepo.saveScan(any())).thenAnswer(
          (_) async => Success<ScanRecord, Failure>(
            ScanRecord(
              id: 1,
              uuid: 'exit-1',
              createdAt: DateTime.utc(2026, 12, 5),
              source: ScanSource.capture,
              imagePath: 'scans/2026/12/exit-1.jpg',
              thumbPath: 'thumbs/exit-1.jpg',
              resolvedImagePath: '/tmp/exit-1.jpg',
              resolvedThumbPath: '/tmp/t-exit-1.jpg',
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

        bool returnUncertain = false;
        when(() => detector.detectImage(any())).thenAnswer((_) async {
          if (returnUncertain) {
            return Success<StillDetectionOutput, Failure>(
              StillDetectionOutput(
                imageBytes: imgBytes,
                imageWidth: 160,
                imageHeight: 120,
                detections: const <Detection>[],
                inferenceMs: 20,
              ),
            );
          }
          return Success<StillDetectionOutput, Failure>(
            StillDetectionOutput(
              imageBytes: imgBytes,
              imageWidth: 160,
              imageHeight: 120,
              detections: const <Detection>[
                Detection(
                  classId: 'healthy',
                  score: 0.9,
                  box: BoxRect(left: 10, top: 10, right: 100, bottom: 100),
                  normalizedBox: NormalizedBox(
                    left: 0.06,
                    top: 0.08,
                    right: 0.62,
                    bottom: 0.83,
                  ),
                ),
              ],
              inferenceMs: 20,
            ),
          );
        });

        VoidCallback? notifyModelLoaded;
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              onboardingDoneProvider.overrideWithValue(true),
              appConfigProvider.overrideWith((ref) => _testConfig),
              cameraPermissionRepositoryProvider.overrideWithValue(permRepo),
              detectorRepositoryProvider.overrideWithValue(detector),
              scanRepositoryProvider.overrideWithValue(scanRepo),
              feedbackRepositoryProvider.overrideWithValue(fbRepo),
              locationRepositoryProvider.overrideWithValue(locRepo),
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

        final ProviderContainer container = tester.container();
        expect(container.read(activeNavBranchProvider), NavBranch.home);

        // Open Scan via FAB -> capture -> tap back on ResultScreen -> moves to Beranda.
        await tester.tap(find.byTooltip('Scan'));
        await tester.pumpAndSettle();
        notifyModelLoaded!();
        await tester.pump();
        await tester.tap(find.text('Ambil foto'));
        await tester.pumpAndSettle();

        expect(find.text('Daun tampak sehat'), findsOneWidget);
        await tester.tap(find.byTooltip('Kembali ke kamera'));
        await tester.pumpAndSettle();
        expect(container.read(activeNavBranchProvider), NavBranch.home);

        // Open Scan via FAB -> capture (notDetected) -> tap "Foto ulang" -> stays on Scan.
        returnUncertain = true;
        await tester.tap(find.byTooltip('Scan'));
        await tester.pumpAndSettle();
        notifyModelLoaded!();
        await tester.pump();
        await tester.tap(find.text('Ambil foto'));
        await tester.pumpAndSettle();

        expect(find.text('Tidak menemukan daun tomat'), findsOneWidget);
        await tester.tap(find.text('Foto ulang'));
        await tester.pumpAndSettle();
        expect(container.read(activeNavBranchProvider), NavBranch.scan);
      },
    );
  });
}
