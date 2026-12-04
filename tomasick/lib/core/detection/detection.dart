import 'live_detection.dart';

/// Pixel-coordinate bounding box in the upright original image (`ARCHITECTURE.md` §3).
class BoxRect {
  /// Creates a [BoxRect] in image pixel coordinates.
  const BoxRect({
    required this.left,
    required this.top,
    required this.right,
    required this.bottom,
  });

  /// Left edge in pixels.
  final double left;

  /// Top edge in pixels.
  final double top;

  /// Right edge in pixels.
  final double right;

  /// Bottom edge in pixels.
  final double bottom;

  /// Box width in pixels (`>= 0`).
  double get width => right > left ? right - left : 0.0;

  /// Box height in pixels (`>= 0`).
  double get height => bottom > top ? bottom - top : 0.0;

  /// Clamps edges to `[0, imageWidth] x [0, imageHeight]` keeping `left <= right`
  /// and `top <= bottom`.
  BoxRect clampToImage(int imageWidth, int imageHeight) {
    if (imageWidth <= 0 || imageHeight <= 0) {
      return const BoxRect(left: 0, top: 0, right: 0, bottom: 0);
    }
    final double maxW = imageWidth.toDouble();
    final double maxH = imageHeight.toDouble();
    final double clampedLeft = left.clamp(0.0, maxW);
    final double clampedTop = top.clamp(0.0, maxH);
    final double clampedRight = right.clamp(clampedLeft, maxW);
    final double clampedBottom = bottom.clamp(clampedTop, maxH);
    return BoxRect(
      left: clampedLeft,
      top: clampedTop,
      right: clampedRight,
      bottom: clampedBottom,
    );
  }

  /// Converts pixel coordinates to a normalized `[0.0, 1.0]` box.
  NormalizedBox toNormalized(int imageWidth, int imageHeight) {
    if (imageWidth <= 0 || imageHeight <= 0) {
      return const NormalizedBox(left: 0, top: 0, right: 0, bottom: 0);
    }
    return NormalizedBox(
      left: left / imageWidth,
      top: top / imageHeight,
      right: right / imageWidth,
      bottom: bottom / imageHeight,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is BoxRect &&
        other.left == left &&
        other.top == top &&
        other.right == right &&
        other.bottom == bottom;
  }

  @override
  int get hashCode => Object.hash(left, top, right, bottom);

  @override
  String toString() =>
      'BoxRect(left: $left, top: $top, right: $right, bottom: $bottom)';
}

/// A single detection in original image coordinates (`ARCHITECTURE.md` §3).
class Detection {
  /// Creates a [Detection].
  const Detection({
    required this.classId,
    required this.score,
    required this.box,
    required this.normalizedBox,
  });

  /// Canonical class ID (e.g., `early_blight` or `healthy`).
  final String classId;

  /// Confidence score in `[0.0, 1.0]`.
  final double score;

  /// Bounding box in original upright image pixel coordinates.
  final BoxRect box;

  /// Bounding box normalized to `[0.0, 1.0]` relative to the upright image.
  final NormalizedBox normalizedBox;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is Detection &&
        other.classId == classId &&
        other.score == score &&
        other.box == box &&
        other.normalizedBox == normalizedBox;
  }

  @override
  int get hashCode => Object.hash(classId, score, box, normalizedBox);

  @override
  String toString() => 'Detection(classId: $classId, score: $score, box: $box)';
}
