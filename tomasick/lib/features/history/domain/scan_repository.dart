import '../../../core/errors/failure.dart';
import '../../../core/errors/result.dart';
import 'scan_record.dart';

/// Repository contract for local scan history persistence (`FR-16..18`, `NFR-08..09`).
abstract class ScanRepository {
  /// Compresses image/thumbnail and persists a scan with detections (`FR-16`).
  Future<Result<ScanRecord, Failure>> saveScan(SaveScanRequest request);

  /// Watches persisted scans ordered newest-first, optionally filtered by [classId].
  Stream<List<ScanRecord>> watchScans({String? classId});

  /// Fetches persisted scans ordered newest-first, optionally filtered by [classId].
  Future<Result<List<ScanRecord>, Failure>> getScans({String? classId});

  /// Fetches one scan and its detections by [scanId].
  Future<Result<ScanDetail?, Failure>> getScanDetail(int scanId);

  /// Watches one scan and its detections by [scanId].
  Stream<ScanDetail?> watchScanDetail(int scanId);

  /// Deletes one scan row and its associated image/thumbnail files (`FR-18`).
  Future<Result<void, Failure>> deleteScan(int scanId);

  /// Deletes all scan rows and clears managed media folders (`FR-18`).
  Future<Result<void, Failure>> deleteAllScans();

  /// Removes unreferenced image/thumbnail files on disk (`DATA-MODEL.md` §2).
  Future<Result<int, Failure>> cleanupOrphanFiles();

  /// Marks scan [scanId] as handled (`FR-26`).
  Future<Result<void, Failure>> markHandled(int scanId, {DateTime? handledAt});

  /// Clears handled status for scan [scanId] (`FR-26`).
  Future<Result<void, Failure>> unmarkHandled(int scanId);

  /// Assigns or clears the optional location/bed tag for [scanId] (`FR-29`).
  Future<Result<void, Failure>> setLocation(int scanId, int? locationId);
}
