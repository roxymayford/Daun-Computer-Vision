/// Normalized `[0.0, 1.0]` bounding box coordinates relative to the frame.
class NormalizedBox {
  /// Creates a [NormalizedBox] clamped within `0.0..1.0`.
  const NormalizedBox({
    required double left,
    required double top,
    required double right,
    required double bottom,
  }) : left = left < 0.0 ? 0.0 : (left > 1.0 ? 1.0 : left),
       top = top < 0.0 ? 0.0 : (top > 1.0 ? 1.0 : top),
       right = right < 0.0 ? 0.0 : (right > 1.0 ? 1.0 : right),
       bottom = bottom < 0.0 ? 0.0 : (bottom > 1.0 ? 1.0 : bottom);

  /// Left edge in `[0.0, 1.0]`.
  final double left;

  /// Top edge in `[0.0, 1.0]`.
  final double top;

  /// Right edge in `[0.0, 1.0]`.
  final double right;

  /// Bottom edge in `[0.0, 1.0]`.
  final double bottom;

  /// Normalized width (`>= 0`).
  double get width => right > left ? right - left : 0.0;

  /// Normalized height (`>= 0`).
  double get height => bottom > top ? bottom - top : 0.0;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is NormalizedBox &&
        other.left == left &&
        other.top == top &&
        other.right == right &&
        other.bottom == bottom;
  }

  @override
  int get hashCode => Object.hash(left, top, right, bottom);
}

/// A single live detection emitted during camera preview (`FR-02`).
class LiveDetection {
  /// Creates a [LiveDetection].
  const LiveDetection({
    required this.classId,
    required this.score,
    required this.box,
  });

  /// Canonical class ID (e.g. `early_blight` or `healthy`).
  final String classId;

  /// Model confidence score in `[0.0, 1.0]`.
  final double score;

  /// Normalized bounding box within the upright frame.
  final NormalizedBox box;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is LiveDetection &&
        other.classId == classId &&
        other.score == score &&
        other.box == box;
  }

  @override
  int get hashCode => Object.hash(classId, score, box);

  @override
  String toString() => 'LiveDetection(classId: $classId, score: $score)';
}
