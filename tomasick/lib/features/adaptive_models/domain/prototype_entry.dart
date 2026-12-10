/// Stored crop sample coordinates paired with a user-added prototype class.
class PrototypeCrop {
  /// Creates a [PrototypeCrop].
  const PrototypeCrop({
    required this.imagePath,
    required this.x1,
    required this.y1,
    required this.x2,
    required this.y2,
  });

  /// Local path to the saved leaf crop photo.
  final String imagePath;

  /// Normalized box left coordinate `[0, 1]`.
  final double x1;

  /// Normalized box top coordinate `[0, 1]`.
  final double y1;

  /// Normalized box right coordinate `[0, 1]`.
  final double x2;

  /// Normalized box bottom coordinate `[0, 1]`.
  final double y2;

  /// Parses a [PrototypeCrop] from JSON.
  factory PrototypeCrop.fromJson(Map<String, dynamic> json) {
    return PrototypeCrop(
      imagePath: json['image_path'] as String,
      x1: (json['x1'] as num).toDouble(),
      y1: (json['y1'] as num).toDouble(),
      x2: (json['x2'] as num).toDouble(),
      y2: (json['y2'] as num).toDouble(),
    );
  }

  /// Serializes this crop entry to JSON.
  Map<String, dynamic> toJson() => <String, dynamic>{
    'image_path': imagePath,
    'x1': x1,
    'y1': y1,
    'x2': x2,
    'y2': y2,
  };
}

/// One user-defined disease/cultivar prototype entry inside [PrototypeBank].
class PrototypeClassEntry {
  /// Creates a [PrototypeClassEntry].
  const PrototypeClassEntry({
    required this.classId,
    required this.displayName,
    required this.modelId,
    required this.modelVersion,
    required this.prototype,
    required this.sampleCount,
    required this.createdAtMs,
    this.needsRecapture = false,
    this.crops = const <PrototypeCrop>[],
  });

  /// Stable internal slug identifier.
  final String classId;

  /// User-facing class label.
  final String displayName;

  /// Model ID that computed [prototype].
  final String modelId;

  /// Model version that computed [prototype].
  final String modelVersion;

  /// L2-normalized embedding vector (`128-d`).
  final List<double> prototype;

  /// Number of example crops averaged into [prototype].
  final int sampleCount;

  /// Creation timestamp in UTC epoch milliseconds.
  final int createdAtMs;

  /// True when model switched and no crops exist to recompute [prototype].
  final bool needsRecapture;

  /// Stored example crops used to recompute prototypes on model switch.
  final List<PrototypeCrop> crops;

  /// Returns a copy with overridden properties.
  PrototypeClassEntry copyWith({
    String? displayName,
    String? modelId,
    String? modelVersion,
    List<double>? prototype,
    int? sampleCount,
    bool? needsRecapture,
    List<PrototypeCrop>? crops,
  }) {
    return PrototypeClassEntry(
      classId: classId,
      displayName: displayName ?? this.displayName,
      modelId: modelId ?? this.modelId,
      modelVersion: modelVersion ?? this.modelVersion,
      prototype: prototype ?? this.prototype,
      sampleCount: sampleCount ?? this.sampleCount,
      createdAtMs: createdAtMs,
      needsRecapture: needsRecapture ?? this.needsRecapture,
      crops: crops ?? this.crops,
    );
  }

  /// Parses a [PrototypeClassEntry] from decoded JSON.
  factory PrototypeClassEntry.fromJson(Map<String, dynamic> json) {
    return PrototypeClassEntry(
      classId: json['class_id'] as String,
      displayName: json['display_name'] as String,
      modelId: json['model_id'] as String,
      modelVersion: json['model_version'] as String,
      prototype: (json['prototype'] as List<dynamic>)
          .map((dynamic e) => (e as num).toDouble())
          .toList(growable: false),
      sampleCount: (json['sample_count'] as num).toInt(),
      createdAtMs: (json['created_at_ms'] as num).toInt(),
      needsRecapture: (json['needs_recapture'] as bool?) ?? false,
      crops: ((json['crops'] as List<dynamic>?) ?? const <dynamic>[])
          .map((dynamic e) => PrototypeCrop.fromJson(e as Map<String, dynamic>))
          .toList(growable: false),
    );
  }

  /// Serializes this entry into JSON.
  Map<String, dynamic> toJson() => <String, dynamic>{
    'class_id': classId,
    'display_name': displayName,
    'model_id': modelId,
    'model_version': modelVersion,
    'prototype': prototype,
    'sample_count': sampleCount,
    'created_at_ms': createdAtMs,
    'needs_recapture': needsRecapture,
    'crops': crops.map((PrototypeCrop c) => c.toJson()).toList(),
  };
}

/// Outcome of matching an embedding against a [PrototypeBank].
class PrototypeClassification {
  /// Creates a [PrototypeClassification].
  const PrototypeClassification({
    required this.isUnknown,
    required this.similarity,
    this.matchedClassId,
    this.matchedDisplayName,
  });

  /// Whether maximum similarity fell below the unknown threshold.
  final bool isUnknown;

  /// Maximum cosine similarity across active entries.
  final double similarity;

  /// Matched [PrototypeClassEntry.classId] when [isUnknown] is `false`.
  final String? matchedClassId;

  /// Matched [PrototypeClassEntry.displayName] when [isUnknown] is `false`.
  final String? matchedDisplayName;
}
