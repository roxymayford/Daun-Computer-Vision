import 'dart:math' as math;
import 'dart:typed_data';

import 'prototype_entry.dart';

/// Pure-Dart vector math for L2-normalized embeddings and cosine classification.
abstract final class PrototypeMath {
  /// Returns an L2-normalized copy of [vector].
  static List<double> l2Normalize(List<double> vector, {double eps = 1e-12}) {
    if (vector.isEmpty) {
      throw ArgumentError('Embedding vector cannot be empty.');
    }
    double sumSq = 0.0;
    for (final double v in vector) {
      sumSq += v * v;
    }
    final double denom = math.max(math.sqrt(sumSq), eps);
    return vector.map((double v) => v / denom).toList(growable: false);
  }

  /// Computes cosine similarity between [a] and [b].
  static double cosineSimilarity(List<double> a, List<double> b) {
    if (a.length != b.length) {
      throw ArgumentError(
        'Embedding dimension mismatch: ${a.length} vs ${b.length}.',
      );
    }
    final List<double> na = l2Normalize(a);
    final List<double> nb = l2Normalize(b);
    double dot = 0.0;
    for (int i = 0; i < na.length; i++) {
      dot += na[i] * nb[i];
    }
    return dot;
  }

  /// Computes the L2-normalized arithmetic mean of non-empty [vectors].
  static List<double> meanEmbedding(List<List<double>> vectors) {
    if (vectors.isEmpty) {
      throw ArgumentError('At least one sample embedding is required.');
    }
    final int dim = vectors.first.length;
    final List<double> acc = List<double>.filled(dim, 0.0);
    for (final List<double> vec in vectors) {
      if (vec.length != dim) {
        throw ArgumentError('All embeddings must share dimension $dim.');
      }
      final List<double> norm = l2Normalize(vec);
      for (int i = 0; i < dim; i++) {
        acc[i] += norm[i];
      }
    }
    final double n = vectors.length.toDouble();
    return l2Normalize(acc.map((double s) => s / n).toList(growable: false));
  }

  /// Classifies [embedding] against [entries] using [unknownThreshold] (`tau`).
  static PrototypeClassification classifyEmbedding(
    List<double> embedding,
    Iterable<PrototypeClassEntry> entries, {
    double unknownThreshold = 0.50,
  }) {
    PrototypeClassEntry? best;
    double bestSim = -1.0;

    for (final PrototypeClassEntry entry in entries) {
      if (entry.needsRecapture || entry.prototype.isEmpty) {
        continue;
      }
      final double sim = cosineSimilarity(embedding, entry.prototype);
      if (sim > bestSim) {
        bestSim = sim;
        best = entry;
      }
    }

    if (best == null || bestSim < unknownThreshold) {
      return PrototypeClassification(
        isUnknown: true,
        similarity: best == null ? 0.0 : bestSim,
      );
    }
    return PrototypeClassification(
      isUnknown: false,
      similarity: bestSim,
      matchedClassId: best.classId,
      matchedDisplayName: best.displayName,
    );
  }

  /// Computes a deterministic 128-d L2-normalized signature from raw [cropBytes]
  /// and bounding box `[x1, y1, x2, y2]` when a model embedding tensor is absent.
  static List<double> computeDeterministicCropEmbedding(
    Uint8List cropBytes, {
    required double x1,
    required double y1,
    required double x2,
    required double y2,
    int dim = 128,
  }) {
    final List<double> raw = List<double>.filled(dim, 0.0);
    if (cropBytes.isNotEmpty) {
      final int stride = math.max(1, cropBytes.length ~/ 512);
      for (int i = 0; i < cropBytes.length; i += stride) {
        final int bucket = (cropBytes[i] + (i % dim)) % dim;
        raw[bucket] += 1.0;
      }
    }
    raw[0] += x1.clamp(0.0, 1.0) * 4.0;
    raw[1] += y1.clamp(0.0, 1.0) * 4.0;
    raw[2] += x2.clamp(0.0, 1.0) * 4.0;
    raw[3] += y2.clamp(0.0, 1.0) * 4.0;
    return l2Normalize(raw);
  }
}
