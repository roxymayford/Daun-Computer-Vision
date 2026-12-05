import 'dart:typed_data';

import '../../../core/detection/class_ids.dart';
import '../../../core/detection/confidence_tier.dart';
import '../../../core/detection/detection.dart';
import '../../../core/detection/live_detection.dart';
import '../../../core/detection/scan_summary.dart';
import '../../result/domain/still_scan_input.dart';

/// Persisted detection bounding box in normalized `[0.0, 1.0]` coordinates (`DATA-MODEL.md` §1.2).
class StoredDetection {
  /// Creates a [StoredDetection].
  const StoredDetection({
    required this.id,
    required this.classId,
    required this.score,
    required this.x1,
    required this.y1,
    required this.x2,
    required this.y2,
  });

  /// Database row ID.
  final int id;

  /// Canonical class ID.
  final String classId;

  /// Confidence score in `[0.0, 1.0]`.
  final double score;

  /// Normalized left coordinate.
  final double x1;

  /// Normalized top coordinate.
  final double y1;

  /// Normalized right coordinate.
  final double x2;

  /// Normalized bottom coordinate.
  final double y2;

  /// Converts stored normalized coordinates to [NormalizedBox] for overlay painting.
  NormalizedBox get normalizedBox =>
      NormalizedBox(left: x1, top: y1, right: x2, bottom: y2);

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is StoredDetection &&
        other.id == id &&
        other.classId == classId &&
        other.score == score &&
        other.x1 == x1 &&
        other.y1 == y1 &&
        other.x2 == x2 &&
        other.y2 == y2;
  }

  @override
  int get hashCode => Object.hash(id, classId, score, x1, y1, x2, y2);
}

/// Persisted still-scan entry (`DATA-MODEL.md` §1.1).
class ScanRecord {
  /// Creates a [ScanRecord].
  const ScanRecord({
    required this.id,
    required this.uuid,
    required this.createdAt,
    required this.source,
    required this.imagePath,
    required this.thumbPath,
    required this.resolvedImagePath,
    required this.resolvedThumbPath,
    required this.imageBytes,
    required this.tier,
    required this.primaryClassId,
    required this.primaryScore,
    required this.candidates,
    required this.modelVersion,
    required this.isCorrected,
    this.handledAt,
    this.locationId,
  });

  /// Database primary key.
  final int id;

  /// Unique UUID matching stored filenames.
  final String uuid;

  /// Creation timestamp in UTC.
  final DateTime createdAt;

  /// Origin of the scan (`capture` or `gallery`).
  final ScanSource source;

  /// Relative photo path (`scans/yyyy/MM/<uuid>.jpg`).
  final String imagePath;

  /// Relative thumbnail path (`thumbs/<uuid>.jpg`).
  final String thumbPath;

  /// Absolute photo file path on local storage.
  final String resolvedImagePath;

  /// Absolute thumbnail file path on local storage.
  final String resolvedThumbPath;

  /// Combined compressed photo + thumbnail byte count (`FR-18`).
  final int imageBytes;

  /// Summarized confidence tier (`confident` or `uncertain`).
  final ConfidenceTier tier;

  /// Primary class ID.
  final String primaryClassId;

  /// Primary confidence score.
  final double primaryScore;

  /// Ordered candidate classes (up to 2).
  final List<CandidateScore> candidates;

  /// Model version string from `app_config.json`.
  final String modelVersion;

  /// Whether user feedback exists for this scan (`FR-19`).
  final bool isCorrected;

  /// UTC timestamp when a high-severity scan was marked handled (`FR-26`).
  final DateTime? handledAt;

  /// Optional garden bed or location tag ID (`FR-29`).
  final int? locationId;

  /// Whether this scan has been marked handled (`handledAt != null`).
  bool get isHandled => handledAt != null;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! ScanRecord) return false;
    if (other.id != id ||
        other.uuid != uuid ||
        other.createdAt != createdAt ||
        other.source != source ||
        other.imagePath != imagePath ||
        other.thumbPath != thumbPath ||
        other.resolvedImagePath != resolvedImagePath ||
        other.resolvedThumbPath != resolvedThumbPath ||
        other.imageBytes != imageBytes ||
        other.tier != tier ||
        other.primaryClassId != primaryClassId ||
        other.primaryScore != primaryScore ||
        other.modelVersion != modelVersion ||
        other.isCorrected != isCorrected ||
        other.handledAt != handledAt ||
        other.locationId != locationId ||
        other.candidates.length != candidates.length) {
      return false;
    }
    for (int i = 0; i < candidates.length; i++) {
      if (other.candidates[i] != candidates[i]) return false;
    }
    return true;
  }

  @override
  int get hashCode => Object.hash(
    id,
    uuid,
    createdAt,
    source,
    imagePath,
    thumbPath,
    imageBytes,
    tier,
    primaryClassId,
    primaryScore,
    modelVersion,
    isCorrected,
    handledAt,
    locationId,
    Object.hashAll(candidates),
  );
}

/// Complete history entry with stored bounding boxes (`SCR-06a`).
class ScanDetail {
  /// Creates a [ScanDetail].
  const ScanDetail({required this.scan, required this.detections});

  /// Parent scan record.
  final ScanRecord scan;

  /// Child detections stored for [scan].
  final List<StoredDetection> detections;

  /// Reconstructed [ScanSummary] for detail presentation.
  ScanSummary get summary => ScanSummary(
    tier: scan.tier,
    primaryClassId: scan.primaryClassId,
    primaryScore: scan.primaryScore,
    candidates: scan.candidates,
  );
}

/// Payload submitted by `SCR-04` analysis to persist a scan (`FR-16`).
class SaveScanRequest {
  /// Creates a [SaveScanRequest].
  const SaveScanRequest({
    required this.imageBytes,
    required this.source,
    required this.summary,
    required this.detections,
    required this.modelVersion,
    this.createdAt,
  });

  /// Upright still image bytes to compress and store.
  final Uint8List imageBytes;

  /// Capture or gallery source.
  final ScanSource source;

  /// Summarized result (`tier` must not be [ConfidenceTier.notDetected]).
  final ScanSummary summary;

  /// All detected boxes in original image coordinates.
  final List<Detection> detections;

  /// Active model version string from `app_config.json`.
  final String modelVersion;

  /// Optional timestamp override (defaults to `DateTime.now().toUtc()`).
  final DateTime? createdAt;
}

/// Aggregated statistics displayed on `SCR-06` (`FR-18`, `DESIGN.md` §5).
class HistoryStats {
  /// Creates [HistoryStats].
  const HistoryStats({
    required this.totalScans,
    required this.healthyCount,
    required this.needsAttentionCount,
    required this.totalBytes,
  });

  /// Empty statistics state.
  const HistoryStats.empty()
    : totalScans = 0,
      healthyCount = 0,
      needsAttentionCount = 0,
      totalBytes = 0;

  /// Computes statistics across all persisted [scans].
  factory HistoryStats.fromScans(List<ScanRecord> scans) {
    int healthy = 0;
    int bytes = 0;
    for (final ScanRecord scan in scans) {
      bytes += scan.imageBytes;
      if (scan.tier == ConfidenceTier.confident &&
          isHealthyClass(scan.primaryClassId)) {
        healthy++;
      }
    }
    return HistoryStats(
      totalScans: scans.length,
      healthyCount: healthy,
      needsAttentionCount: scans.length - healthy,
      totalBytes: bytes,
    );
  }

  /// Total persisted scan count.
  final int totalScans;

  /// Number of confident healthy leaf scans.
  final int healthyCount;

  /// Number of scans indicating disease or requiring closer retake.
  final int needsAttentionCount;

  /// Total bytes occupied by stored photos and thumbnails.
  final int totalBytes;

  /// Proportion of healthy scans in `[0.0, 1.0]`.
  double get healthyRatio => totalScans == 0 ? 0.0 : healthyCount / totalScans;
}
