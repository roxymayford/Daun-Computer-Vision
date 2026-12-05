import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/app_version.dart';
import '../../../core/detection/confidence_tier.dart';
import '../../../core/errors/failure.dart';
import '../../../core/errors/result.dart';
import '../../../core/storage/image_store.dart';
import '../../history/domain/scan_record.dart';
import '../domain/feedback_entry.dart';
import '../domain/feedback_repository.dart';
import 'drift_feedback_repository.dart';

class _ArchiveBuildJob {
  const _ArchiveBuildJob({
    required this.zipPath,
    required this.feedbackJsonText,
    required this.entries,
  });

  final String zipPath;
  final String feedbackJsonText;
  final List<_ArchiveImageEntry> entries;
}

class _ArchiveImageEntry {
  const _ArchiveImageEntry({
    required this.archiveName,
    required this.sourcePath,
  });

  final String archiveName;
  final String sourcePath;
}

/// Builds offline feedback ZIP packages inside a background isolate (`DATA-MODEL.md` §5, `FR-20`).
class ExportService {
  /// Creates an [ExportService].
  ExportService({
    required this._feedbackRepository,
    required this._imageStore,
    this.appVersion = appVersionName,
    DateTime Function()? nowProvider,
  }) : _nowProvider = nowProvider ?? DateTime.now;

  final FeedbackRepository _feedbackRepository;
  final ImageStore _imageStore;

  /// App semantic version written into `feedback.json`.
  final String appVersion;

  final DateTime Function() _nowProvider;

  /// Packages all scans that have feedback into `exports/tomasick-feedback-<yyyyMMdd-HHmmss>.zip`.
  Future<Result<ExportResult, Failure>> createFeedbackZip({
    DateTime? now,
  }) async {
    final Result<List<FeedbackExportItem>, Failure> itemsResult =
        await _feedbackRepository.getExportItems();

    final List<FeedbackExportItem> items;
    switch (itemsResult) {
      case Err<List<FeedbackExportItem>, Failure>(:final failure):
        return Err<ExportResult, Failure>(failure);
      case Success<List<FeedbackExportItem>, Failure>(:final value):
        items = value;
    }

    if (items.isEmpty) {
      return const Err<ExportResult, Failure>(
        StorageFailure('Belum ada data koreksi untuk diekspor.'),
      );
    }

    final DateTime exportTime = now ?? _nowProvider();
    final DateTime localExportTime = exportTime.toLocal();
    final String fileName =
        'tomasick-feedback-${_formatFileTimestamp(localExportTime)}.zip';
    final String relativeZipPath = 'exports/$fileName';

    final String baseDir;
    try {
      baseDir = await _imageStore.getBaseDirectoryPath();
    } catch (error) {
      return Err<ExportResult, Failure>(
        StorageFailure('Direktori ekspor tidak dapat diakses.', error),
      );
    }

    final String zipPath = ImageStore.resolveAbsolutePath(
      baseDir,
      relativeZipPath,
    );

    final Map<String, Object?> payload = <String, Object?>{
      'format_version': 1,
      'exported_at': formatIso8601WithOffset(localExportTime),
      'app_version': appVersion,
      'items': items
          .map((FeedbackExportItem item) {
            final String imageEntryPath = 'images/${item.scanUuid}.jpg';
            return <String, Object?>{
              'scan_uuid': item.scanUuid,
              'created_at': formatIso8601WithOffset(item.createdAt.toLocal()),
              'image': imageEntryPath,
              'model_version': item.modelVersion,
              'predicted': <String, Object?>{
                'class_id': item.predictedClassId,
                'score': item.predictedScore,
                'tier': item.tier == ConfidenceTier.uncertain
                    ? 'uncertain'
                    : 'confident',
              },
              'detections': item.detections
                  .map(
                    (StoredDetection d) => <String, Object?>{
                      'class_id': d.classId,
                      'score': d.score,
                      'box_xyxy_norm': <double>[d.x1, d.y1, d.x2, d.y2],
                    },
                  )
                  .toList(growable: false),
              'correct_label': item.correctLabel,
              'note': item.note,
            };
          })
          .toList(growable: false),
    };

    final String jsonText = const JsonEncoder.withIndent('  ').convert(payload);
    final List<_ArchiveImageEntry> imageEntries = items
        .map(
          (FeedbackExportItem item) => _ArchiveImageEntry(
            archiveName: 'images/${item.scanUuid}.jpg',
            sourcePath: item.resolvedImagePath,
          ),
        )
        .toList(growable: false);

    final int zipBytes;
    try {
      zipBytes = await Isolate.run(
        () => _writeZipArchive(
          _ArchiveBuildJob(
            zipPath: zipPath,
            feedbackJsonText: jsonText,
            entries: imageEntries,
          ),
        ),
      );
    } catch (error) {
      return Err<ExportResult, Failure>(
        StorageFailure('Gagal membuat arsip ZIP koreksi.', error),
      );
    }

    final List<int> feedbackIds = items
        .map((FeedbackExportItem item) => item.feedbackId)
        .toList(growable: false);
    await _feedbackRepository.markExported(feedbackIds, exportTime.toUtc());

    return Success<ExportResult, Failure>(
      ExportResult(
        zipPath: zipPath,
        fileName: fileName,
        itemCount: items.length,
        zipBytes: zipBytes,
      ),
    );
  }

  static String _formatFileTimestamp(DateTime dt) {
    final String y = dt.year.toString().padLeft(4, '0');
    final String m = dt.month.toString().padLeft(2, '0');
    final String d = dt.day.toString().padLeft(2, '0');
    final String h = dt.hour.toString().padLeft(2, '0');
    final String min = dt.minute.toString().padLeft(2, '0');
    final String s = dt.second.toString().padLeft(2, '0');
    return '$y$m$d-$h$min$s';
  }
}

int _writeZipArchive(_ArchiveBuildJob job) {
  final Archive archive = Archive();
  final List<int> jsonBytes = utf8.encode(job.feedbackJsonText);
  archive.addFile(ArchiveFile.bytes('feedback.json', jsonBytes));

  for (final _ArchiveImageEntry entry in job.entries) {
    final File imageFile = File(entry.sourcePath);
    if (!imageFile.existsSync()) {
      throw FileSystemException(
        'Missing scan image for feedback export',
        entry.sourcePath,
      );
    }
    final Uint8List imgBytes = imageFile.readAsBytesSync();
    archive.addFile(ArchiveFile.bytes(entry.archiveName, imgBytes));
  }

  final Uint8List zipData = ZipEncoder().encodeBytes(archive);
  final File outFile = File(job.zipPath);
  outFile.parent.createSync(recursive: true);
  outFile.writeAsBytesSync(zipData, flush: true);
  return zipData.length;
}

/// Provides [ExportService] (`FR-20`).
final exportServiceProvider = Provider<ExportService>((Ref ref) {
  return ExportService(
    feedbackRepository: ref.watch(feedbackRepositoryProvider),
    imageStore: ref.watch(imageStoreProvider),
  );
});
