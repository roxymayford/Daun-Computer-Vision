import '../../../core/detection/class_ids.dart';
import '../../../core/detection/detection.dart';
import '../../../core/detection/live_detection.dart';

/// Parses raw `YOLO.predict` response maps into [Detection] objects in upright
/// image coordinates (`FR-05`, `FR-06`).
///
/// NOTE: `ultralytics_yolo 0.8.1` (`YOLOInference._createDetectionMap`) sets
/// `classIndex: 0` on `detections` entries for single-image predict, so this
/// parser reads class labels from `boxes` (`class` / `className`) rather than
/// trusting `classIndex == 0`.
List<Detection> parseYoloPredictResponse(
  Map<String, dynamic> response, {
  required int fallbackWidth,
  required int fallbackHeight,
  required double minConfidence,
}) {
  final (int imageWidth, int imageHeight) = _resolveImageSize(
    response['imageSize'],
    fallbackWidth: fallbackWidth,
    fallbackHeight: fallbackHeight,
  );
  if (imageWidth <= 0 || imageHeight <= 0) {
    return const <Detection>[];
  }

  final Object? rawEntries = response['boxes'] ?? response['detections'];
  if (rawEntries is! List) {
    return const <Detection>[];
  }

  final List<Detection> parsed = <Detection>[];
  for (final Object? entry in rawEntries) {
    if (entry is! Map) continue;
    final Detection? detection = _parseSingleEntry(
      entry,
      imageWidth: imageWidth,
      imageHeight: imageHeight,
      minConfidence: minConfidence,
    );
    if (detection != null) {
      parsed.add(detection);
    }
  }

  parsed.sort((Detection a, Detection b) => b.score.compareTo(a.score));
  return List<Detection>.unmodifiable(parsed);
}

(int, int) _resolveImageSize(
  Object? rawSize, {
  required int fallbackWidth,
  required int fallbackHeight,
}) {
  if (rawSize is Map) {
    final int? width = _toInt(rawSize['width']);
    final int? height = _toInt(rawSize['height']);
    if (width != null && height != null && width > 0 && height > 0) {
      return (width, height);
    }
  }
  return (fallbackWidth, fallbackHeight);
}

Detection? _parseSingleEntry(
  Map<dynamic, dynamic> map, {
  required int imageWidth,
  required int imageHeight,
  required double minConfidence,
}) {
  final double? score = _toDouble(map['confidence'] ?? map['score']);
  if (score == null || !score.isFinite || score < minConfidence) {
    return null;
  }

  final String? classId = _resolveClassId(map);
  if (classId == null || classId.isEmpty) {
    return null;
  }

  final BoxRect? rawBox = _extractBoxRect(
    map,
    imageWidth: imageWidth,
    imageHeight: imageHeight,
  );
  if (rawBox == null) return null;

  final BoxRect clamped = rawBox.clampToImage(imageWidth, imageHeight);
  if (clamped.width <= 0 || clamped.height <= 0) {
    return null;
  }

  final NormalizedBox normalized = clamped.toNormalized(
    imageWidth,
    imageHeight,
  );
  return Detection(
    classId: classId,
    score: score.clamp(0.0, 1.0),
    box: clamped,
    normalizedBox: normalized,
  );
}

String? _resolveClassId(Map<dynamic, dynamic> map) {
  final Object? rawName = map['className'] ?? map['class'] ?? map['name'];
  if (rawName is String) {
    final String trimmed = rawName.trim();
    if (trimmed.isNotEmpty) {
      final int? numeric = int.tryParse(trimmed);
      if (numeric != null) {
        return classIdFromIndex(numeric) ?? trimmed;
      }
      return trimmed;
    }
  } else if (rawName is num) {
    return classIdFromIndex(rawName.toInt());
  }

  final int? classIndex = _toInt(map['classIndex']);
  if (classIndex != null) {
    return classIdFromIndex(classIndex);
  }
  return null;
}

BoxRect? _extractBoxRect(
  Map<dynamic, dynamic> map, {
  required int imageWidth,
  required int imageHeight,
}) {
  // 1. Direct pixel coordinates from `response['boxes']` (`x1, y1, x2, y2`).
  final double? x1 = _toDouble(map['x1']);
  final double? y1 = _toDouble(map['y1']);
  final double? x2 = _toDouble(map['x2']);
  final double? y2 = _toDouble(map['y2']);
  if (x1 != null && y1 != null && x2 != null && y2 != null) {
    return BoxRect(left: x1, top: y1, right: x2, bottom: y2);
  }

  // 2. Nested pixel `boundingBox` map (`left, top, right, bottom`).
  final Object? boundingBox = map['boundingBox'];
  if (boundingBox is Map) {
    final double? left = _toDouble(boundingBox['left']);
    final double? top = _toDouble(boundingBox['top']);
    final double? right = _toDouble(boundingBox['right']);
    final double? bottom = _toDouble(boundingBox['bottom']);
    if (left != null && top != null && right != null && bottom != null) {
      return BoxRect(left: left, top: top, right: right, bottom: bottom);
    }
  }

  // 3. Normalized coordinates (`x1_norm..y2_norm` or `normalizedBox`).
  final double? x1Norm = _toDouble(map['x1_norm']);
  final double? y1Norm = _toDouble(map['y1_norm']);
  final double? x2Norm = _toDouble(map['x2_norm']);
  final double? y2Norm = _toDouble(map['y2_norm']);
  if (x1Norm != null && y1Norm != null && x2Norm != null && y2Norm != null) {
    return BoxRect(
      left: x1Norm * imageWidth,
      top: y1Norm * imageHeight,
      right: x2Norm * imageWidth,
      bottom: y2Norm * imageHeight,
    );
  }

  final Object? normalizedBox = map['normalizedBox'];
  if (normalizedBox is Map) {
    final double? left = _toDouble(normalizedBox['left']);
    final double? top = _toDouble(normalizedBox['top']);
    final double? right = _toDouble(normalizedBox['right']);
    final double? bottom = _toDouble(normalizedBox['bottom']);
    if (left != null && top != null && right != null && bottom != null) {
      return BoxRect(
        left: left * imageWidth,
        top: top * imageHeight,
        right: right * imageWidth,
        bottom: bottom * imageHeight,
      );
    }
  }

  return null;
}

double? _toDouble(Object? value) {
  if (value is num) {
    final double d = value.toDouble();
    return d.isFinite ? d : null;
  }
  return null;
}

int? _toInt(Object? value) {
  if (value is int) return value;
  if (value is num && value.isFinite) return value.toInt();
  return null;
}
