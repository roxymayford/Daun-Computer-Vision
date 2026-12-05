import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/db/app_database.dart';
import '../../../core/db/database_provider.dart';
import '../../../core/db/feedback_dao.dart';
import '../../../core/detection/confidence_tier.dart';
import '../../../core/errors/failure.dart';
import '../../../core/errors/result.dart';
import '../../../core/storage/image_store.dart';
import '../../history/domain/scan_record.dart';
import '../domain/feedback_entry.dart';
import '../domain/feedback_labels.dart';
import '../domain/feedback_repository.dart';

/// [FeedbackRepository] backed by drift (`FeedbackDao`) and [ImageStore].
class DriftFeedbackRepository implements FeedbackRepository {
  /// Creates a [DriftFeedbackRepository].
  DriftFeedbackRepository({
    required this._db,
    required this._imageStore,
    DateTime Function()? nowProvider,
  }) : _nowProvider = nowProvider ?? (() => DateTime.now().toUtc());

  final AppDatabase _db;
  final ImageStore _imageStore;
  final DateTime Function() _nowProvider;

  @override
  Future<Result<FeedbackEntry, Failure>> saveFeedback(
    SaveFeedbackRequest request,
  ) async {
    if (!isValidFeedbackLabel(request.correctLabel)) {
      return Err<FeedbackEntry, Failure>(
        StorageFailure('Label koreksi tidak dikenal: ${request.correctLabel}'),
      );
    }

    final String? trimmedNote = request.note?.trim();
    final String? normalizedNote = (trimmedNote == null || trimmedNote.isEmpty)
        ? null
        : trimmedNote;
    if (normalizedNote != null &&
        normalizedNote.length > feedbackNoteMaxLength) {
      return const Err<FeedbackEntry, Failure>(
        StorageFailure('Catatan maksimal 500 karakter.'),
      );
    }

    try {
      final int createdAtMs = _nowProvider().toUtc().millisecondsSinceEpoch;
      final FeedbackRow row = await _db.feedbackDao.upsertFeedback(
        scanId: request.scanId,
        correctLabel: request.correctLabel,
        note: normalizedNote,
        createdAt: createdAtMs,
      );
      return Success<FeedbackEntry, Failure>(_mapRow(row));
    } catch (error) {
      return Err<FeedbackEntry, Failure>(
        StorageFailure('Gagal menyimpan koreksi ke penyimpanan lokal.', error),
      );
    }
  }

  @override
  Future<Result<FeedbackEntry?, Failure>> getFeedbackForScan(int scanId) async {
    try {
      final FeedbackRow? row = await _db.feedbackDao.getFeedbackByScanId(
        scanId,
      );
      return Success<FeedbackEntry?, Failure>(
        row == null ? null : _mapRow(row),
      );
    } catch (error) {
      return Err<FeedbackEntry?, Failure>(
        StorageFailure('Gagal membaca koreksi untuk riwayat ini.', error),
      );
    }
  }

  @override
  Stream<FeedbackEntry?> watchFeedbackForScan(int scanId) {
    return _db.feedbackDao
        .watchFeedbackByScanId(scanId)
        .map((FeedbackRow? row) => row == null ? null : _mapRow(row));
  }

  @override
  Stream<int> watchFeedbackCount() {
    return _db.feedbackDao.watchFeedbackCount();
  }

  @override
  Future<Result<List<FeedbackExportItem>, Failure>> getExportItems() async {
    try {
      final List<FeedbackExportJoinRow> rows = await _db.feedbackDao
          .getExportableFeedbackItems();
      if (rows.isEmpty) {
        return const Success<List<FeedbackExportItem>, Failure>(
          <FeedbackExportItem>[],
        );
      }

      final String baseDir = await _imageStore.getBaseDirectoryPath();
      final List<FeedbackExportItem> items = rows
          .map((FeedbackExportJoinRow joined) {
            final ScanRow scan = joined.scan;
            final FeedbackRow feedback = joined.feedback;
            return FeedbackExportItem(
              feedbackId: feedback.id,
              scanUuid: scan.uuid,
              createdAt: DateTime.fromMillisecondsSinceEpoch(
                scan.createdAt,
                isUtc: true,
              ),
              resolvedImagePath: ImageStore.resolveAbsolutePath(
                baseDir,
                scan.imagePath,
              ),
              modelVersion: scan.modelVersion,
              predictedClassId: scan.primaryClassId,
              predictedScore: scan.primaryScore,
              tier: scan.tier == 'uncertain'
                  ? ConfidenceTier.uncertain
                  : ConfidenceTier.confident,
              detections: joined.detections
                  .map(
                    (DetectionRow d) => StoredDetection(
                      id: d.id,
                      classId: d.classId,
                      score: d.score,
                      x1: d.x1,
                      y1: d.y1,
                      x2: d.x2,
                      y2: d.y2,
                    ),
                  )
                  .toList(growable: false),
              correctLabel: feedback.correctLabel,
              note: feedback.note,
            );
          })
          .toList(growable: false);

      return Success<List<FeedbackExportItem>, Failure>(items);
    } catch (error) {
      return Err<List<FeedbackExportItem>, Failure>(
        StorageFailure('Gagal menyiapkan data koreksi untuk diekspor.', error),
      );
    }
  }

  @override
  Future<Result<void, Failure>> markExported(
    List<int> feedbackIds,
    DateTime exportedAtUtc,
  ) async {
    try {
      await _db.feedbackDao.markFeedbackExported(
        feedbackIds,
        exportedAtUtc.toUtc().millisecondsSinceEpoch,
      );
      return const Success<void, Failure>(null);
    } catch (error) {
      return Err<void, Failure>(
        StorageFailure('Gagal memperbarui waktu ekspor koreksi.', error),
      );
    }
  }

  static FeedbackEntry _mapRow(FeedbackRow row) {
    return FeedbackEntry(
      id: row.id,
      scanId: row.scanId,
      createdAt: DateTime.fromMillisecondsSinceEpoch(
        row.createdAt,
        isUtc: true,
      ),
      correctLabel: row.correctLabel,
      note: row.note,
      exportedAt: row.exportedAt == null
          ? null
          : DateTime.fromMillisecondsSinceEpoch(row.exportedAt!, isUtc: true),
    );
  }
}

/// Provides the app-wide [FeedbackRepository] (`FR-19`, `FR-20`).
final feedbackRepositoryProvider = Provider<FeedbackRepository>((Ref ref) {
  return DriftFeedbackRepository(
    db: ref.watch(appDatabaseProvider),
    imageStore: ref.watch(imageStoreProvider),
  );
});
