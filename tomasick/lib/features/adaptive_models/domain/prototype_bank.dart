import 'prototype_entry.dart';
import 'prototype_math.dart';

/// Function computing a new 128-d embedding vector from stored crop metadata.
typedef CropEmbeddingRecomputer = Future<List<double>?> Function(
  PrototypeCrop crop,
);

/// Versioned local store of user-added leaf disease prototypes (`Phase 7.4`).
class PrototypeBank {
  /// Creates a [PrototypeBank].
  const PrototypeBank({
    required this.modelId,
    required this.modelVersion,
    this.unknownThreshold = 0.50,
    this.entries = const <String, PrototypeClassEntry>{},
  });

  /// Active model identifier that owns these prototypes.
  final String modelId;

  /// Active model version string.
  final String modelVersion;

  /// Val-calibrated threshold `tau` below which detections are marked unknown.
  final double unknownThreshold;

  /// Prototype entries keyed by `classId`.
  final Map<String, PrototypeClassEntry> entries;

  /// Adds [displayName] computed from [embeddings] without mutating other classes.
  PrototypeBank addClass({
    required String classId,
    required String displayName,
    required List<List<double>> embeddings,
    List<PrototypeCrop> crops = const <PrototypeCrop>[],
    int? createdAtMs,
  }) {
    final List<double> meanVec = PrototypeMath.meanEmbedding(embeddings);
    final Map<String, PrototypeClassEntry> next =
        Map<String, PrototypeClassEntry>.from(entries);
    next[classId] = PrototypeClassEntry(
      classId: classId,
      displayName: displayName.trim(),
      modelId: modelId,
      modelVersion: modelVersion,
      prototype: meanVec,
      sampleCount: embeddings.length,
      createdAtMs: createdAtMs ?? DateTime.now().toUtc().millisecondsSinceEpoch,
      needsRecapture: false,
      crops: List<PrototypeCrop>.unmodifiable(crops),
    );
    return PrototypeBank(
      modelId: modelId,
      modelVersion: modelVersion,
      unknownThreshold: unknownThreshold,
      entries: Map<String, PrototypeClassEntry>.unmodifiable(next),
    );
  }

  /// Renames an existing class without recomputing prototypes.
  PrototypeBank renameClass(String classId, String newDisplayName) {
    final PrototypeClassEntry? existing = entries[classId];
    if (existing == null) {
      throw StateError('Kelas "$classId" tidak ditemukan.');
    }
    final String trimmed = newDisplayName.trim();
    if (trimmed.isEmpty) {
      throw ArgumentError('Nama kelas tidak boleh kosong.');
    }
    final Map<String, PrototypeClassEntry> next =
        Map<String, PrototypeClassEntry>.from(entries);
    next[classId] = existing.copyWith(displayName: trimmed);
    return PrototypeBank(
      modelId: modelId,
      modelVersion: modelVersion,
      unknownThreshold: unknownThreshold,
      entries: Map<String, PrototypeClassEntry>.unmodifiable(next),
    );
  }

  /// Deletes [classId] from the bank without affecting other prototypes.
  PrototypeBank removeClass(String classId) {
    final Map<String, PrototypeClassEntry> next =
        Map<String, PrototypeClassEntry>.from(entries)..remove(classId);
    return PrototypeBank(
      modelId: modelId,
      modelVersion: modelVersion,
      unknownThreshold: unknownThreshold,
      entries: Map<String, PrototypeClassEntry>.unmodifiable(next),
    );
  }

  /// Matches [embedding] against active prototypes using cosine similarity.
  PrototypeClassification classify(List<double> embedding) {
    return PrototypeMath.classifyEmbedding(
      embedding,
      entries.values,
      unknownThreshold: unknownThreshold,
    );
  }

  /// Recomputes prototypes from stored crops on model switch, or flags classes
  /// lacking saved crops with `needsRecapture = true`.
  Future<PrototypeBank> switchModel({
    required String newModelId,
    required String newModelVersion,
    CropEmbeddingRecomputer? recomputer,
  }) async {
    final Map<String, PrototypeClassEntry> next =
        <String, PrototypeClassEntry>{};

    for (final MapEntry<String, PrototypeClassEntry> item in entries.entries) {
      final PrototypeClassEntry entry = item.value;
      if (entry.crops.isEmpty) {
        next[item.key] = entry.copyWith(
          modelId: newModelId,
          modelVersion: newModelVersion,
          needsRecapture: true,
        );
        continue;
      }

      if (recomputer == null) {
        next[item.key] = entry.copyWith(
          modelId: newModelId,
          modelVersion: newModelVersion,
          needsRecapture: false,
        );
        continue;
      }

      final List<List<double>> recomputed = <List<double>>[];
      for (final PrototypeCrop crop in entry.crops) {
        final List<double>? vec = await recomputer(crop);
        if (vec != null && vec.isNotEmpty) {
          recomputed.add(vec);
        }
      }

      if (recomputed.isEmpty) {
        next[item.key] = entry.copyWith(
          modelId: newModelId,
          modelVersion: newModelVersion,
          needsRecapture: true,
        );
      } else {
        next[item.key] = entry.copyWith(
          modelId: newModelId,
          modelVersion: newModelVersion,
          prototype: PrototypeMath.meanEmbedding(recomputed),
          sampleCount: recomputed.length,
          needsRecapture: false,
        );
      }
    }

    return PrototypeBank(
      modelId: newModelId,
      modelVersion: newModelVersion,
      unknownThreshold: unknownThreshold,
      entries: Map<String, PrototypeClassEntry>.unmodifiable(next),
    );
  }

  /// Parses a [PrototypeBank] from JSON.
  factory PrototypeBank.fromJson(Map<String, dynamic> json) {
    final Map<String, dynamic> rawEntries =
        (json['entries'] as Map<String, dynamic>?) ?? <String, dynamic>{};
    final Map<String, PrototypeClassEntry> parsed =
        <String, PrototypeClassEntry>{};
    for (final MapEntry<String, dynamic> e in rawEntries.entries) {
      parsed[e.key] = PrototypeClassEntry.fromJson(
        e.value as Map<String, dynamic>,
      );
    }
    return PrototypeBank(
      modelId: (json['model_id'] as String?) ?? 'yolo26n-e4',
      modelVersion: (json['model_version'] as String?) ?? '1.0.0',
      unknownThreshold: (json['unknown_threshold'] as num?)?.toDouble() ?? 0.50,
      entries: Map<String, PrototypeClassEntry>.unmodifiable(parsed),
    );
  }

  /// Serializes the full versioned bank to JSON.
  Map<String, dynamic> toJson() => <String, dynamic>{
    'model_id': modelId,
    'model_version': modelVersion,
    'unknown_threshold': unknownThreshold,
    'entries': entries.map(
      (String key, PrototypeClassEntry value) =>
          MapEntry<String, dynamic>(key, value.toJson()),
    ),
  };
}
