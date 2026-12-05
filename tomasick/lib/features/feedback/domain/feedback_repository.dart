import '../../../core/errors/failure.dart';
import '../../../core/errors/result.dart';
import 'feedback_entry.dart';

/// Repository contract for local user correction feedback (`FR-19`, `FR-20`).
abstract class FeedbackRepository {
  /// Creates or updates feedback for a scan and sets `is_corrected = 1` (`TC-20`).
  Future<Result<FeedbackEntry, Failure>> saveFeedback(
    SaveFeedbackRequest request,
  );

  /// Fetches existing feedback for [scanId], or `null` if none exists.
  Future<Result<FeedbackEntry?, Failure>> getFeedbackForScan(int scanId);

  /// Watches feedback for [scanId].
  Stream<FeedbackEntry?> watchFeedbackForScan(int scanId);

  /// Watches total count of corrected scans ready for export.
  Stream<int> watchFeedbackCount();

  /// Loads all scans that have feedback along with detections for export (`DATA-MODEL.md` §5).
  Future<Result<List<FeedbackExportItem>, Failure>> getExportItems();

  /// Records export timestamp on exported feedback entries.
  Future<Result<void, Failure>> markExported(
    List<int> feedbackIds,
    DateTime exportedAtUtc,
  );
}
