import 'package:drift/drift.dart';

import 'app_database.dart';
import 'tables.dart';

part 'feedback_dao.g.dart';

/// Joined feedback, parent scan, and scan detection rows used for ZIP export.
class FeedbackExportJoinRow {
  /// Creates a [FeedbackExportJoinRow].
  const FeedbackExportJoinRow({
    required this.feedback,
    required this.scan,
    required this.detections,
  });

  /// Feedback row.
  final FeedbackRow feedback;

  /// Parent scan row.
  final ScanRow scan;

  /// Child detection rows belonging to [scan].
  final List<DetectionRow> detections;
}

/// Data access object for user correction feedback (`DATA-MODEL.md` §1.3, `FR-19`, `FR-20`).
@DriftAccessor(tables: <Type>[Scans, Detections, FeedbackEntries])
class FeedbackDao extends DatabaseAccessor<AppDatabase>
    with _$FeedbackDaoMixin {
  /// Creates a [FeedbackDao].
  FeedbackDao(super.attachedDatabase);

  /// Inserts or updates feedback for [scanId] and marks `scans.is_corrected = 1`
  /// in a single transaction (`TC-20`).
  Future<FeedbackRow> upsertFeedback({
    required int scanId,
    required String correctLabel,
    String? note,
    required int createdAt,
  }) {
    return transaction(() async {
      final FeedbackRow? existing = await getFeedbackByScanId(scanId);
      if (existing != null) {
        await (update(
          feedbackEntries,
        )..where(($FeedbackEntriesTable t) => t.id.equals(existing.id))).write(
          FeedbackEntriesCompanion(
            createdAt: Value<int>(createdAt),
            correctLabel: Value<String>(correctLabel),
            note: Value<String?>(note),
          ),
        );
      } else {
        await into(feedbackEntries).insert(
          FeedbackEntriesCompanion.insert(
            scanId: scanId,
            createdAt: createdAt,
            correctLabel: correctLabel,
            note: Value<String?>(note),
          ),
        );
      }

      await (update(scans)..where(($ScansTable t) => t.id.equals(scanId)))
          .write(const ScansCompanion(isCorrected: Value<bool>(true)));

      return (await getFeedbackByScanId(scanId))!;
    });
  }

  /// Fetches feedback for [scanId], or `null` if none exists.
  Future<FeedbackRow?> getFeedbackByScanId(int scanId) {
    return (select(feedbackEntries)
          ..where(($FeedbackEntriesTable t) => t.scanId.equals(scanId)))
        .getSingleOrNull();
  }

  /// Watches feedback for [scanId].
  Stream<FeedbackRow?> watchFeedbackByScanId(int scanId) {
    return (select(feedbackEntries)
          ..where(($FeedbackEntriesTable t) => t.scanId.equals(scanId)))
        .watchSingleOrNull();
  }

  /// Watches total number of scans that currently have feedback (`SCR-10`).
  Stream<int> watchFeedbackCount() {
    final Expression<int> countExpr = feedbackEntries.id.count();
    return (selectOnly(feedbackEntries)
          ..addColumns(<Expression<Object>>[countExpr]))
        .watchSingle()
        .map((TypedResult row) => row.read(countExpr) ?? 0);
  }

  /// Fetches all feedback rows joined with their scans and detections (`DATA-MODEL.md` §5).
  Future<List<FeedbackExportJoinRow>> getExportableFeedbackItems() async {
    final List<TypedResult> joinedRows =
        await (select(feedbackEntries).join(<Join<HasResultSet, Object?>>[
              innerJoin(scans, scans.id.equalsExp(feedbackEntries.scanId)),
            ])..orderBy(<OrderingTerm>[
              OrderingTerm(
                expression: scans.createdAt,
                mode: OrderingMode.desc,
              ),
              OrderingTerm(expression: scans.id, mode: OrderingMode.desc),
            ]))
            .get();

    if (joinedRows.isEmpty) {
      return const <FeedbackExportJoinRow>[];
    }

    final List<int> scanIds = joinedRows
        .map((TypedResult row) => row.readTable(scans).id)
        .toList(growable: false);

    final List<DetectionRow> allDetections =
        await (select(detections)
              ..where(($DetectionsTable t) => t.scanId.isIn(scanIds))
              ..orderBy(<OrderingTerm Function($DetectionsTable)>[
                ($DetectionsTable t) =>
                    OrderingTerm(expression: t.score, mode: OrderingMode.desc),
                ($DetectionsTable t) =>
                    OrderingTerm(expression: t.id, mode: OrderingMode.asc),
              ]))
            .get();

    final Map<int, List<DetectionRow>> detectionsByScan =
        <int, List<DetectionRow>>{};
    for (final DetectionRow d in allDetections) {
      detectionsByScan.putIfAbsent(d.scanId, () => <DetectionRow>[]).add(d);
    }

    return joinedRows
        .map((TypedResult row) {
          final FeedbackRow feedback = row.readTable(feedbackEntries);
          final ScanRow scan = row.readTable(scans);
          return FeedbackExportJoinRow(
            feedback: feedback,
            scan: scan,
            detections: detectionsByScan[scan.id] ?? const <DetectionRow>[],
          );
        })
        .toList(growable: false);
  }

  /// Updates `exported_at` on the exported feedback rows.
  Future<void> markFeedbackExported(
    List<int> feedbackIds,
    int exportedAt,
  ) async {
    if (feedbackIds.isEmpty) return;
    await (update(feedbackEntries)
          ..where(($FeedbackEntriesTable t) => t.id.isIn(feedbackIds)))
        .write(FeedbackEntriesCompanion(exportedAt: Value<int?>(exportedAt)));
  }
}
