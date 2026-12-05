import 'package:drift/drift.dart';

import 'app_database.dart';
import 'tables.dart';

part 'scan_dao.g.dart';

/// Joined scan row and its child detection rows.
class ScanWithDetectionsRow {
  /// Creates a [ScanWithDetectionsRow].
  const ScanWithDetectionsRow({required this.scan, required this.detections});

  /// Parent scan row.
  final ScanRow scan;

  /// Child detection rows ordered by descending confidence score.
  final List<DetectionRow> detections;
}

/// Data access object for local scan history tables (`DATA-MODEL.md` §1).
@DriftAccessor(tables: <Type>[Scans, Detections, FeedbackEntries])
class ScanDao extends DatabaseAccessor<AppDatabase> with _$ScanDaoMixin {
  /// Creates a [ScanDao].
  ScanDao(super.attachedDatabase);

  /// Inserts one scan and its detections inside a single transaction.
  Future<int> insertScanWithDetections(
    ScansCompanion scan,
    List<DetectionsCompanion> detectionRows,
  ) {
    return transaction(() async {
      final int scanId = await into(scans).insert(scan);
      if (detectionRows.isNotEmpty) {
        await batch((Batch batch) {
          batch.insertAll(
            detections,
            detectionRows
                .map(
                  (DetectionsCompanion row) =>
                      row.copyWith(scanId: Value(scanId)),
                )
                .toList(growable: false),
          );
        });
      }
      return scanId;
    });
  }

  SimpleSelectStatement<$ScansTable, ScanRow> _selectScansQuery({
    String? classId,
  }) {
    final SimpleSelectStatement<$ScansTable, ScanRow> query = select(scans);
    if (classId != null && classId.isNotEmpty) {
      query.where(($ScansTable t) => t.primaryClassId.equals(classId));
    }
    query.orderBy(<OrderingTerm Function($ScansTable)>[
      ($ScansTable t) =>
          OrderingTerm(expression: t.createdAt, mode: OrderingMode.desc),
      ($ScansTable t) =>
          OrderingTerm(expression: t.id, mode: OrderingMode.desc),
    ]);
    return query;
  }

  /// Watches saved scans newest-first, optionally filtered by [classId].
  Stream<List<ScanRow>> watchScans({String? classId}) {
    return _selectScansQuery(classId: classId).watch();
  }

  /// Fetches saved scans newest-first, optionally filtered by [classId].
  Future<List<ScanRow>> getScans({String? classId}) {
    return _selectScansQuery(classId: classId).get();
  }

  Future<List<DetectionRow>> _getDetectionsForScan(int scanId) {
    return (select(detections)
          ..where(($DetectionsTable t) => t.scanId.equals(scanId))
          ..orderBy(<OrderingTerm Function($DetectionsTable)>[
            ($DetectionsTable t) =>
                OrderingTerm(expression: t.score, mode: OrderingMode.desc),
            ($DetectionsTable t) =>
                OrderingTerm(expression: t.id, mode: OrderingMode.asc),
          ]))
        .get();
  }

  /// Fetches one scan and its child detections by [scanId].
  Future<ScanWithDetectionsRow?> getScanById(int scanId) async {
    final ScanRow? scan = await (select(
      scans,
    )..where(($ScansTable t) => t.id.equals(scanId))).getSingleOrNull();
    if (scan == null) return null;
    final List<DetectionRow> rows = await _getDetectionsForScan(scanId);
    return ScanWithDetectionsRow(scan: scan, detections: rows);
  }

  /// Watches one scan and its child detections by [scanId].
  Stream<ScanWithDetectionsRow?> watchScanById(int scanId) {
    return (select(scans)..where(($ScansTable t) => t.id.equals(scanId)))
        .watchSingleOrNull()
        .asyncMap((ScanRow? scan) async {
          if (scan == null) return null;
          final List<DetectionRow> rows = await _getDetectionsForScan(scanId);
          return ScanWithDetectionsRow(scan: scan, detections: rows);
        });
  }

  /// Updates `handled_at` for [scanId] (`NULL` unmarks handled status).
  Future<int> updateHandledAt(int scanId, int? handledAtEpochMs) {
    return (update(scans)..where(($ScansTable t) => t.id.equals(scanId))).write(
      ScansCompanion(handledAt: Value<int?>(handledAtEpochMs)),
    );
  }

  /// Updates optional `location_id` tag for [scanId].
  Future<int> updateLocationId(int scanId, int? locationId) {
    return (update(scans)..where(($ScansTable t) => t.id.equals(scanId))).write(
      ScansCompanion(locationId: Value<int?>(locationId)),
    );
  }

  /// Deletes a single scan row (child `detections` and `feedback` cascade).
  Future<int> deleteScanById(int scanId) {
    return (delete(scans)..where(($ScansTable t) => t.id.equals(scanId))).go();
  }

  /// Deletes all rows in `scans` (child tables cascade).
  Future<int> deleteAllScans() {
    return delete(scans).go();
  }

  /// Returns total stored image + thumbnail bytes across all scans.
  Future<int> getTotalImageBytes() async {
    final Expression<int> sumExpr = scans.imageBytes.sum();
    final TypedResult? row = await (selectOnly(
      scans,
    )..addColumns(<Expression<Object>>[sumExpr])).getSingleOrNull();
    return row?.read(sumExpr) ?? 0;
  }

  /// Returns all relative photo and thumbnail paths currently referenced in DB.
  Future<Set<String>> getAllStoredRelativePaths() async {
    final List<TypedResult> rows =
        await (selectOnly(scans)..addColumns(<Expression<Object>>[
              scans.imagePath,
              scans.thumbPath,
            ]))
            .get();
    final Set<String> paths = <String>{};
    for (final TypedResult row in rows) {
      final String? imagePath = row.read(scans.imagePath);
      final String? thumbPath = row.read(scans.thumbPath);
      if (imagePath != null && imagePath.isNotEmpty) {
        paths.add(imagePath);
      }
      if (thumbPath != null && thumbPath.isNotEmpty) {
        paths.add(thumbPath);
      }
    }
    return paths;
  }
}
