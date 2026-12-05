import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../../core/db/app_database.dart';
import '../../../core/db/database_provider.dart';
import '../../../core/db/scan_dao.dart';
import '../../../core/detection/confidence_tier.dart';
import '../../../core/detection/detection.dart';
import '../../../core/detection/scan_summary.dart';
import '../../../core/errors/failure.dart';
import '../../../core/errors/result.dart';
import '../../../core/storage/image_store.dart';
import '../../result/domain/still_scan_input.dart';
import '../domain/scan_record.dart';
import '../domain/scan_repository.dart';

/// [ScanRepository] backed by drift (`AppDatabase`) and local [ImageStore].
class DriftScanRepository implements ScanRepository {
  /// Creates a [DriftScanRepository].
  DriftScanRepository({
    required this._db,
    required this._imageStore,
    Uuid? uuid,
    DateTime Function()? nowProvider,
  }) : _uuid = uuid ?? const Uuid(),
       _nowProvider = nowProvider ?? (() => DateTime.now().toUtc());

  final AppDatabase _db;
  final ImageStore _imageStore;
  final Uuid _uuid;
  final DateTime Function() _nowProvider;

  @override
  Future<Result<ScanRecord, Failure>> saveScan(SaveScanRequest request) async {
    final ScanSummary summary = request.summary;
    if (summary.tier == ConfidenceTier.notDetected ||
        summary.primaryClassId == null ||
        summary.primaryScore == null) {
      return const Err<ScanRecord, Failure>(
        StorageFailure('Hasil tidak terdeteksi tidak disimpan ke riwayat.'),
      );
    }

    final DateTime createdAtUtc = (request.createdAt ?? _nowProvider()).toUtc();
    final String uuid = _uuid.v4();
    final Result<StoredScanImages, Failure> imageResult = await _imageStore
        .saveScanImage(
          sourceBytes: request.imageBytes,
          uuid: uuid,
          createdAtUtc: createdAtUtc,
        );

    final StoredScanImages storedImages;
    switch (imageResult) {
      case Success<StoredScanImages, Failure>(:final value):
        storedImages = value;
      case Err<StoredScanImages, Failure>(:final failure):
        return Err<ScanRecord, Failure>(failure);
    }

    final List<CandidateScore> boundedCandidates = summary.candidates
        .take(2)
        .toList(growable: false);
    final String candidatesJson = jsonEncode(
      boundedCandidates
          .map(
            (CandidateScore c) => <String, Object>{
              'class_id': c.classId,
              'score': c.score,
            },
          )
          .toList(growable: false),
    );
    final String sourceText = request.source == ScanSource.gallery
        ? 'gallery'
        : 'capture';
    final String tierText = summary.tier == ConfidenceTier.uncertain
        ? 'uncertain'
        : 'confident';
    final String primaryClassId = summary.primaryClassId!;
    final double primaryScore = summary.primaryScore!;

    final List<DetectionsCompanion> detectionRows = request.detections
        .map(
          (Detection d) => DetectionsCompanion.insert(
            scanId: 0,
            classId: d.classId,
            score: d.score,
            x1: d.normalizedBox.left,
            y1: d.normalizedBox.top,
            x2: d.normalizedBox.right,
            y2: d.normalizedBox.bottom,
          ),
        )
        .toList(growable: false);

    try {
      final int scanId = await _db.scanDao.insertScanWithDetections(
        ScansCompanion.insert(
          uuid: uuid,
          createdAt: createdAtUtc.millisecondsSinceEpoch,
          source: sourceText,
          imagePath: storedImages.imagePath,
          thumbPath: storedImages.thumbPath,
          imageBytes: storedImages.totalBytes,
          tier: tierText,
          primaryClassId: primaryClassId,
          primaryScore: primaryScore,
          candidatesJson: candidatesJson,
          modelVersion: request.modelVersion,
        ),
        detectionRows,
      );

      final String baseDir = await _imageStore.getBaseDirectoryPath();
      return Success<ScanRecord, Failure>(
        ScanRecord(
          id: scanId,
          uuid: uuid,
          createdAt: createdAtUtc,
          source: request.source,
          imagePath: storedImages.imagePath,
          thumbPath: storedImages.thumbPath,
          resolvedImagePath: ImageStore.resolveAbsolutePath(
            baseDir,
            storedImages.imagePath,
          ),
          resolvedThumbPath: ImageStore.resolveAbsolutePath(
            baseDir,
            storedImages.thumbPath,
          ),
          imageBytes: storedImages.totalBytes,
          tier: summary.tier,
          primaryClassId: primaryClassId,
          primaryScore: primaryScore,
          candidates: boundedCandidates,
          modelVersion: request.modelVersion,
          isCorrected: false,
        ),
      );
    } catch (error) {
      await _imageStore.deleteScanFiles(
        imagePath: storedImages.imagePath,
        thumbPath: storedImages.thumbPath,
      );
      return Err<ScanRecord, Failure>(
        StorageFailure('Gagal menyimpan riwayat pemeriksaan.', error),
      );
    }
  }

  @override
  Stream<List<ScanRecord>> watchScans({String? classId}) {
    return _db.scanDao.watchScans(classId: classId).asyncMap((
      List<ScanRow> rows,
    ) async {
      final String baseDir = await _imageStore.getBaseDirectoryPath();
      return rows
          .map((ScanRow row) => _mapScanRow(row, baseDir))
          .toList(growable: false);
    });
  }

  @override
  Future<Result<List<ScanRecord>, Failure>> getScans({String? classId}) async {
    try {
      final String baseDir = await _imageStore.getBaseDirectoryPath();
      final List<ScanRow> rows = await _db.scanDao.getScans(classId: classId);
      return Success<List<ScanRecord>, Failure>(
        rows
            .map((ScanRow row) => _mapScanRow(row, baseDir))
            .toList(growable: false),
      );
    } catch (error) {
      return Err<List<ScanRecord>, Failure>(
        StorageFailure('Gagal membaca daftar riwayat pemeriksaan.', error),
      );
    }
  }

  @override
  Future<Result<ScanDetail?, Failure>> getScanDetail(int scanId) async {
    try {
      final ScanWithDetectionsRow? joined = await _db.scanDao.getScanById(
        scanId,
      );
      if (joined == null) {
        return const Success<ScanDetail?, Failure>(null);
      }
      final String baseDir = await _imageStore.getBaseDirectoryPath();
      return Success<ScanDetail?, Failure>(_mapJoinedRow(joined, baseDir));
    } catch (error) {
      return Err<ScanDetail?, Failure>(
        StorageFailure('Gagal membaca detail riwayat.', error),
      );
    }
  }

  @override
  Stream<ScanDetail?> watchScanDetail(int scanId) {
    return _db.scanDao.watchScanById(scanId).asyncMap((
      ScanWithDetectionsRow? joined,
    ) async {
      if (joined == null) return null;
      final String baseDir = await _imageStore.getBaseDirectoryPath();
      return _mapJoinedRow(joined, baseDir);
    });
  }

  @override
  Future<Result<void, Failure>> deleteScan(int scanId) async {
    try {
      final ScanWithDetectionsRow? existing = await _db.scanDao.getScanById(
        scanId,
      );
      if (existing == null) {
        return const Err<void, Failure>(
          StorageFailure('Riwayat yang akan dihapus tidak ditemukan.'),
        );
      }
      final int deleted = await _db.scanDao.deleteScanById(scanId);
      if (deleted == 0) {
        return const Err<void, Failure>(
          StorageFailure('Riwayat gagal dihapus dari database.'),
        );
      }
      return await _imageStore.deleteScanFiles(
        imagePath: existing.scan.imagePath,
        thumbPath: existing.scan.thumbPath,
      );
    } catch (error) {
      return Err<void, Failure>(
        StorageFailure('Gagal menghapus riwayat pemeriksaan.', error),
      );
    }
  }

  @override
  Future<Result<void, Failure>> deleteAllScans() async {
    try {
      await _db.scanDao.deleteAllScans();
      return await _imageStore.clearAllFiles();
    } catch (error) {
      return Err<void, Failure>(
        StorageFailure('Gagal menghapus seluruh riwayat pemeriksaan.', error),
      );
    }
  }

  @override
  Future<Result<int, Failure>> cleanupOrphanFiles() async {
    try {
      final Set<String> refs = await _db.scanDao.getAllStoredRelativePaths();
      return await _imageStore.cleanupOrphanFiles(refs);
    } catch (error) {
      return Err<int, Failure>(
        StorageFailure('Gagal membersihkan berkas yatim.', error),
      );
    }
  }

  @override
  Future<Result<void, Failure>> markHandled(
    int scanId, {
    DateTime? handledAt,
  }) async {
    try {
      final int epochMs = (handledAt ?? _nowProvider())
          .toUtc()
          .millisecondsSinceEpoch;
      final int updated = await _db.scanDao.updateHandledAt(scanId, epochMs);
      if (updated == 0) {
        return const Err<void, Failure>(
          StorageFailure('Riwayat yang akan ditandai tidak ditemukan.'),
        );
      }
      return const Success<void, Failure>(null);
    } catch (error) {
      return Err<void, Failure>(
        StorageFailure('Gagal menandai riwayat sudah ditangani.', error),
      );
    }
  }

  @override
  Future<Result<void, Failure>> unmarkHandled(int scanId) async {
    try {
      final int updated = await _db.scanDao.updateHandledAt(scanId, null);
      if (updated == 0) {
        return const Err<void, Failure>(
          StorageFailure('Riwayat yang akan dibatalkan tidak ditemukan.'),
        );
      }
      return const Success<void, Failure>(null);
    } catch (error) {
      return Err<void, Failure>(
        StorageFailure('Gagal membatalkan status penanganan.', error),
      );
    }
  }

  @override
  Future<Result<void, Failure>> setLocation(int scanId, int? locationId) async {
    try {
      final int updated = await _db.scanDao.updateLocationId(
        scanId,
        locationId,
      );
      if (updated == 0) {
        return const Err<void, Failure>(
          StorageFailure('Riwayat yang akan diberi lokasi tidak ditemukan.'),
        );
      }
      return const Success<void, Failure>(null);
    } catch (error) {
      return Err<void, Failure>(
        StorageFailure('Gagal menyimpan lokasi pemeriksaan.', error),
      );
    }
  }

  ScanDetail _mapJoinedRow(ScanWithDetectionsRow joined, String baseDir) {
    return ScanDetail(
      scan: _mapScanRow(joined.scan, baseDir),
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
    );
  }

  ScanRecord _mapScanRow(ScanRow row, String baseDir) {
    final ScanSource source = row.source == 'gallery'
        ? ScanSource.gallery
        : ScanSource.capture;
    final ConfidenceTier tier = row.tier == 'uncertain'
        ? ConfidenceTier.uncertain
        : ConfidenceTier.confident;

    return ScanRecord(
      id: row.id,
      uuid: row.uuid,
      createdAt: DateTime.fromMillisecondsSinceEpoch(
        row.createdAt,
        isUtc: true,
      ),
      source: source,
      imagePath: row.imagePath,
      thumbPath: row.thumbPath,
      resolvedImagePath: ImageStore.resolveAbsolutePath(baseDir, row.imagePath),
      resolvedThumbPath: ImageStore.resolveAbsolutePath(baseDir, row.thumbPath),
      imageBytes: row.imageBytes,
      tier: tier,
      primaryClassId: row.primaryClassId,
      primaryScore: row.primaryScore,
      candidates: _decodeCandidates(row.candidatesJson),
      modelVersion: row.modelVersion,
      isCorrected: row.isCorrected,
      handledAt: row.handledAt == null
          ? null
          : DateTime.fromMillisecondsSinceEpoch(row.handledAt!, isUtc: true),
      locationId: row.locationId,
    );
  }

  static List<CandidateScore> _decodeCandidates(String rawJson) {
    try {
      final Object? decoded = jsonDecode(rawJson);
      if (decoded is! List<Object?>) return const <CandidateScore>[];
      final List<CandidateScore> result = <CandidateScore>[];
      for (final Object? item in decoded) {
        if (item is Map<String, Object?>) {
          final Object? classId = item['class_id'];
          final Object? score = item['score'];
          if (classId is String && score is num) {
            result.add(
              CandidateScore(classId: classId, score: score.toDouble()),
            );
          }
        }
      }
      return result;
    } catch (_) {
      return const <CandidateScore>[];
    }
  }
}

/// Provides the app-wide [ScanRepository] (`FR-16..18`).
final scanRepositoryProvider = Provider<ScanRepository>((Ref ref) {
  return DriftScanRepository(
    db: ref.watch(appDatabaseProvider),
    imageStore: ref.watch(imageStoreProvider),
  );
});
