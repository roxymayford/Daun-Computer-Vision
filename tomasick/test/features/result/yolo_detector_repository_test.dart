import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:mocktail/mocktail.dart';
import 'package:tomasick/core/config/app_config.dart';
import 'package:tomasick/core/detection/detector_repository.dart';
import 'package:tomasick/core/errors/failure.dart';
import 'package:tomasick/core/errors/result.dart';
import 'package:tomasick/features/result/data/still_image_normalizer.dart';
import 'package:tomasick/features/result/data/yolo_detector_repository.dart';
import 'package:ultralytics_yolo/models/yolo_exceptions.dart';

class _MockYoloClient extends Mock implements YoloSingleImageClient {}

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

Uint8List _encodeTestJpeg(int width, int height, {int? orientation}) {
  final img.Image canvas = img.Image(width: width, height: height);
  img.fill(canvas, color: img.ColorRgb8(72, 132, 48));
  if (orientation != null) {
    canvas.exif.imageIfd.orientation = orientation;
  }
  return Uint8List.fromList(img.encodeJpg(canvas, quality: 85));
}

void main() {
  setUpAll(() {
    registerFallbackValue(_testConfig);
    registerFallbackValue(Uint8List(0));
  });

  group('T2.2 YoloDetectorRepository & StillImageNormalizer', () {
    test(
      'maps boxes to original image coordinates, reads class string rather '
      'than hardcoded classIndex 0, clamps bounds, and filters < 0.35',
      () async {
        final _MockYoloClient client = _MockYoloClient();
        when(() => client.ensureLoaded(any())).thenAnswer((_) async {});
        when(
          () => client.predict(
            any(),
            confidenceThreshold: any(named: 'confidenceThreshold'),
          ),
        ).thenAnswer(
          (_) async => <String, dynamic>{
            'imageSize': <String, dynamic>{'width': 400, 'height': 300},
            'boxes': <Map<String, dynamic>>[
              <String, dynamic>{
                'classIndex': 0, // ultralytics_yolo bug always emits 0 here
                'class': 'early_blight',
                'className': 'early_blight',
                'confidence': 0.88,
                'x1': -20.0,
                'y1': 30.0,
                'x2': 200.0,
                'y2': 330.0,
              },
              <String, dynamic>{
                'class': 'healthy',
                'confidence': 0.52,
                'x1': 220.0,
                'y1': 60.0,
                'x2': 380.0,
                'y2': 240.0,
              },
              <String, dynamic>{
                'class': 'late_blight',
                'confidence': 0.34, // below 0.35 threshold -> excluded
                'x1': 10.0,
                'y1': 10.0,
                'x2': 50.0,
                'y2': 50.0,
              },
            ],
            'speed': 42.5,
          },
        );

        final YoloDetectorRepository repo = YoloDetectorRepository(
          loadConfig: () async => _testConfig,
          client: client,
        );
        final Uint8List jpegBytes = _encodeTestJpeg(400, 300);

        final Result<StillDetectionOutput, Failure> result = await repo
            .detectImage(jpegBytes);

        expect(result.isSuccess, isTrue);
        final StillDetectionOutput output =
            (result as Success<StillDetectionOutput, Failure>).value;
        expect(output.imageWidth, 400);
        expect(output.imageHeight, 300);
        expect(output.inferenceMs, 42.5);
        expect(output.detections.length, 2);

        expect(output.detections[0].classId, 'early_blight');
        expect(output.detections[0].score, 0.88);
        expect(output.detections[0].box.left, 0.0);
        expect(output.detections[0].box.top, 30.0);
        expect(output.detections[0].box.right, 200.0);
        expect(output.detections[0].box.bottom, 300.0);
        expect(output.detections[0].normalizedBox.left, 0.0);
        expect(output.detections[0].normalizedBox.top, closeTo(0.1, 1e-6));
        expect(output.detections[0].normalizedBox.right, closeTo(0.5, 1e-6));
        expect(output.detections[0].normalizedBox.bottom, 1.0);

        expect(output.detections[1].classId, 'healthy');
        expect(output.detections[1].score, 0.52);

        verify(
          () => client.predict(
            any(),
            confidenceThreshold: _testConfig.pluginConfThreshold,
          ),
        ).called(1);
      },
    );

    test('bakes EXIF orientation 6 so portrait photos become upright', () {
      final Uint8List rotated = _encodeTestJpeg(200, 100, orientation: 6);
      final NormalizedStillImage? normalized = StillImageNormalizer.normalize(
        rotated,
      );

      expect(normalized, isNotNull);
      expect(normalized!.width, 100);
      expect(normalized.height, 200);
    });

    test('returns ImageDecodeFailure for empty or corrupt bytes', () async {
      final _MockYoloClient client = _MockYoloClient();
      final YoloDetectorRepository repo = YoloDetectorRepository(
        loadConfig: () async => _testConfig,
        client: client,
      );

      final Result<StillDetectionOutput, Failure> emptyRes = await repo
          .detectImage(Uint8List(0));
      expect(emptyRes.isFailure, isTrue);
      expect(
        (emptyRes as Err<StillDetectionOutput, Failure>).failure,
        isA<ImageDecodeFailure>(),
      );

      final Result<StillDetectionOutput, Failure> corruptRes = await repo
          .detectImage(Uint8List.fromList(<int>[1, 2, 3, 4, 5, 6]));
      expect(corruptRes.isFailure, isTrue);
      expect(
        (corruptRes as Err<StillDetectionOutput, Failure>).failure,
        isA<ImageDecodeFailure>(),
      );
      verifyNever(() => client.ensureLoaded(any()));
    });

    test('returns ModelLoadFailure when model loading throws', () async {
      final _MockYoloClient client = _MockYoloClient();
      when(() => client.ensureLoaded(any()))
          .thenThrow(ModelLoadingException('Missing tflite asset'));

      final YoloDetectorRepository repo = YoloDetectorRepository(
        loadConfig: () async => _testConfig,
        client: client,
      );
      final Uint8List jpegBytes = _encodeTestJpeg(120, 120);

      final Result<StillDetectionOutput, Failure> res = await repo.detectImage(
        jpegBytes,
      );

      expect(res.isFailure, isTrue);
      expect(
        (res as Err<StillDetectionOutput, Failure>).failure,
        isA<ModelLoadFailure>(),
      );
    });
  });
}
