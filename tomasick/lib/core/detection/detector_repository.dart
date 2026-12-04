import 'dart:typed_data';

import '../errors/failure.dart';
import '../errors/result.dart';
import 'detection.dart';

/// Output from single-image inference normalized to upright image coordinates.
class StillDetectionOutput {
  /// Creates a [StillDetectionOutput].
  const StillDetectionOutput({
    required this.imageBytes,
    required this.imageWidth,
    required this.imageHeight,
    required this.detections,
    required this.inferenceMs,
  });

  /// Upright encoded image bytes matching [imageWidth] x [imageHeight].
  final Uint8List imageBytes;

  /// Upright image width in pixels.
  final int imageWidth;

  /// Upright image height in pixels.
  final int imageHeight;

  /// Parsed detections in original upright image coordinates.
  final List<Detection> detections;

  /// Inference wall-clock latency in milliseconds.
  final double inferenceMs;
}

/// Runs single-image tomato leaf detection (`ARCHITECTURE.md` §3, `FR-05`, `FR-06`).
abstract class DetectorRepository {
  /// Detects tomato leaf classes on raw encoded image bytes (`JPEG`/`PNG`).
  Future<Result<StillDetectionOutput, Failure>> detectImage(
    Uint8List imageBytes,
  );
}
