import '../../../core/detection/confidence_tier.dart';
import '../../history/domain/scan_record.dart';

/// Stored user correction feedback for a saved scan (`DATA-MODEL.md` §1.3, `FR-19`).
class FeedbackEntry {
  /// Creates a [FeedbackEntry].
  const FeedbackEntry({
    required this.id,
    required this.scanId,
    required this.createdAt,
    required this.correctLabel,
    required this.note,
    required this.exportedAt,
  });

  /// Database primary key.
  final int id;

  /// Foreign key to `scans.id`.
  final int scanId;

  /// Creation or last-update timestamp in UTC.
  final DateTime createdAt;

  /// Selected label (`10 classes` | `not_tomato` | `unknown`).
  final String correctLabel;

  /// Optional note (at most 500 characters).
  final String? note;

  /// Last export timestamp in UTC, if already exported.
  final DateTime? exportedAt;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is FeedbackEntry &&
        other.id == id &&
        other.scanId == scanId &&
        other.createdAt == createdAt &&
        other.correctLabel == correctLabel &&
        other.note == note &&
        other.exportedAt == exportedAt;
  }

  @override
  int get hashCode =>
      Object.hash(id, scanId, createdAt, correctLabel, note, exportedAt);
}

/// Request payload to create or update feedback (`FR-19`).
class SaveFeedbackRequest {
  /// Creates a [SaveFeedbackRequest].
  const SaveFeedbackRequest({
    required this.scanId,
    required this.correctLabel,
    this.note,
  });

  /// Target `scans.id`.
  final int scanId;

  /// Selected label (`10 classes` | `not_tomato` | `unknown`).
  final String correctLabel;

  /// Optional free-text note.
  final String? note;
}

/// Complete feedback + scan + detection bundle prepared for ZIP export (`DATA-MODEL.md` §5).
class FeedbackExportItem {
  /// Creates a [FeedbackExportItem].
  const FeedbackExportItem({
    required this.feedbackId,
    required this.scanUuid,
    required this.createdAt,
    required this.resolvedImagePath,
    required this.modelVersion,
    required this.predictedClassId,
    required this.predictedScore,
    required this.tier,
    required this.detections,
    required this.correctLabel,
    required this.note,
  });

  /// Feedback row ID.
  final int feedbackId;

  /// Parent scan UUID.
  final String scanUuid;

  /// Parent scan creation timestamp in UTC.
  final DateTime createdAt;

  /// Absolute file path to the stored JPEG photo.
  final String resolvedImagePath;

  /// Model version used during prediction.
  final String modelVersion;

  /// Primary predicted class ID.
  final String predictedClassId;

  /// Primary predicted confidence score.
  final double predictedScore;

  /// Summarized confidence tier (`confident` or `uncertain`).
  final ConfidenceTier tier;

  /// Stored normalized detections for this scan.
  final List<StoredDetection> detections;

  /// User-selected label.
  final String correctLabel;

  /// Optional user note.
  final String? note;
}

/// Summary of a completed feedback ZIP archive (`SCR-10`, `FR-20`).
class ExportResult {
  /// Creates an [ExportResult].
  const ExportResult({
    required this.zipPath,
    required this.fileName,
    required this.itemCount,
    required this.zipBytes,
  });

  /// Absolute path to the generated ZIP file inside internal `exports/`.
  final String zipPath;

  /// File basename (`tomasick-feedback-<yyyyMMdd-HHmmss>.zip`).
  final String fileName;

  /// Number of feedback entries included in `feedback.json`.
  final int itemCount;

  /// Generated ZIP file byte size.
  final int zipBytes;
}

/// Formats [dateTime] as ISO-8601 with explicit offset (`DATA-MODEL.md` §5).
String formatIso8601WithOffset(DateTime dateTime) {
  final String yyyy = dateTime.year.toString().padLeft(4, '0');
  final String mm = dateTime.month.toString().padLeft(2, '0');
  final String dd = dateTime.day.toString().padLeft(2, '0');
  final String hh = dateTime.hour.toString().padLeft(2, '0');
  final String min = dateTime.minute.toString().padLeft(2, '0');
  final String ss = dateTime.second.toString().padLeft(2, '0');
  final Duration offset = dateTime.timeZoneOffset;
  if (offset.inMinutes == 0) {
    return '$yyyy-$mm-${dd}T$hh:$min:${ss}Z';
  }
  final String sign = offset.isNegative ? '-' : '+';
  final int absMinutes = offset.inMinutes.abs();
  final String offH = (absMinutes ~/ 60).toString().padLeft(2, '0');
  final String offM = (absMinutes % 60).toString().padLeft(2, '0');
  return '$yyyy-$mm-${dd}T$hh:$min:$ss$sign$offH:$offM';
}
