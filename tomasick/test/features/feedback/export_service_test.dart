import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:tomasick/core/db/app_database.dart';
import 'package:tomasick/core/detection/confidence_tier.dart';
import 'package:tomasick/core/detection/detection.dart';
import 'package:tomasick/core/detection/live_detection.dart';
import 'package:tomasick/core/detection/scan_summary.dart';
import 'package:tomasick/core/errors/failure.dart';
import 'package:tomasick/core/errors/result.dart';
import 'package:tomasick/core/storage/image_store.dart';
import 'package:tomasick/features/feedback/data/drift_feedback_repository.dart';
import 'package:tomasick/features/feedback/data/export_service.dart';
import 'package:tomasick/features/feedback/domain/feedback_entry.dart';
import 'package:tomasick/features/history/data/drift_scan_repository.dart';
import 'package:tomasick/features/history/domain/scan_record.dart';
import 'package:tomasick/features/result/domain/still_scan_input.dart';

Uint8List _sampleJpeg() {
  final img.Image canvas = img.Image(width: 240, height: 180);
  img.fill(canvas, color: img.ColorRgb8(64, 136, 58));
  return Uint8List.fromList(img.encodeJpg(canvas, quality: 85));
}

Future<ScanRecord> _saveSampleScan(
  DriftScanRepository scanRepo, {
  required String classId,
  required double score,
  required DateTime createdAt,
}) async {
  final Result<ScanRecord, Failure> res = await scanRepo.saveScan(
    SaveScanRequest(
      imageBytes: _sampleJpeg(),
      source: ScanSource.capture,
      summary: ScanSummary(
        tier: ConfidenceTier.confident,
        primaryClassId: classId,
        primaryScore: score,
        candidates: <CandidateScore>[
          CandidateScore(classId: classId, score: score),
        ],
      ),
      detections: <Detection>[
        Detection(
          classId: classId,
          score: score,
          box: const BoxRect(left: 24, top: 18, right: 144, bottom: 144),
          normalizedBox: const NormalizedBox(
            left: 0.1,
            top: 0.1,
            right: 0.6,
            bottom: 0.8,
          ),
        ),
      ],
      modelVersion: 'yolo26n-E4_merged_640-e2e-w8a32-2026-12-05',
      createdAt: createdAt,
    ),
  );
  return (res as Success<ScanRecord, Failure>).value;
}

void main() {
  late Directory tempDir;
  late AppDatabase db;
  late ImageStore imageStore;
  late DriftScanRepository scanRepo;
  late DriftFeedbackRepository feedbackRepo;
  late ExportService exportService;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('tomasick_export_');
    db = AppDatabase.forTesting(NativeDatabase.memory());
    imageStore = ImageStore(baseDirectoryProvider: () async => tempDir);
    scanRepo = DriftScanRepository(db: db, imageStore: imageStore);
    feedbackRepo = DriftFeedbackRepository(db: db, imageStore: imageStore);
    exportService = ExportService(
      feedbackRepository: feedbackRepo,
      imageStore: imageStore,
      appVersion: '1.0.0',
    );
  });

  tearDown(() async {
    await db.close();
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  group('ExportService (T5.2, FR-20, TC-26, DATA-MODEL §5)', () {
    test('returns StorageFailure when there are no feedback entries', () async {
      final Result<ExportResult, Failure> res = await exportService
          .createFeedbackZip();
      expect(res.isFailure, isTrue);
      expect(
        (res as Err<ExportResult, Failure>).failure,
        isA<StorageFailure>(),
      );
    });

    test('TC-26: builds valid ZIP containing feedback.json and only corrected scan images', () async {
      final ScanRecord correctedScan = await _saveSampleScan(
        scanRepo,
        classId: 'early_blight',
        score: 0.85,
        createdAt: DateTime.utc(2026, 12, 5, 9, 30),
      );
      final ScanRecord uncorrectedScan = await _saveSampleScan(
        scanRepo,
        classId: 'healthy',
        score: 0.94,
        createdAt: DateTime.utc(2026, 12, 5, 10, 0),
      );

      await feedbackRepo.saveFeedback(
        SaveFeedbackRequest(
          scanId: correctedScan.id,
          correctLabel: 'septoria_spot',
          note: 'Bercak melingkar abu',
        ),
      );

      final DateTime exportMoment = DateTime(2026, 12, 5, 10, 15, 30);
      final Result<ExportResult, Failure> res = await exportService
          .createFeedbackZip(now: exportMoment);
      expect(res.isSuccess, isTrue);
      final ExportResult export = (res as Success<ExportResult, Failure>).value;

      expect(export.fileName, 'tomasick-feedback-20261205-101530.zip');
      expect(export.itemCount, 1);
      expect(export.zipPath, contains('exports${Platform.pathSeparator}'));

      final File zipFile = File(export.zipPath);
      expect(await zipFile.exists(), isTrue);
      final Uint8List rawZip = await zipFile.readAsBytes();
      expect(export.zipBytes, rawZip.length);

      final Archive archive = ZipDecoder().decodeBytes(rawZip);
      final List<String> names = archive.files
          .map((ArchiveFile f) => f.name)
          .toList();
      expect(
        names,
        unorderedEquals(<String>[
          'feedback.json',
          'images/${correctedScan.uuid}.jpg',
        ]),
      );
      expect(names, isNot(contains('images/${uncorrectedScan.uuid}.jpg')));

      final ArchiveFile jsonFile = archive.files.firstWhere(
        (ArchiveFile f) => f.name == 'feedback.json',
      );
      final Map<String, Object?> parsed =
          jsonDecode(utf8.decode(jsonFile.content)) as Map<String, Object?>;
      expect(parsed['format_version'], 1);
      expect(parsed['app_version'], '1.0.0');
      expect(parsed['exported_at'], isA<String>());

      final List<Object?> items = parsed['items']! as List<Object?>;
      expect(items.length, 1);
      final Map<String, Object?> item = items.first! as Map<String, Object?>;
      expect(item['scan_uuid'], correctedScan.uuid);
      expect(item['image'], 'images/${correctedScan.uuid}.jpg');
      expect(
        item['model_version'],
        'yolo26n-E4_merged_640-e2e-w8a32-2026-12-05',
      );
      expect(item['correct_label'], 'septoria_spot');
      expect(item['note'], 'Bercak melingkar abu');

      final Map<String, Object?> predicted =
          item['predicted']! as Map<String, Object?>;
      expect(predicted['class_id'], 'early_blight');
      expect(predicted['score'], closeTo(0.85, 1e-6));
      expect(predicted['tier'], 'confident');

      final List<Object?> detections = item['detections']! as List<Object?>;
      expect(detections.length, 1);
      final Map<String, Object?> det0 =
          detections.first! as Map<String, Object?>;
      final List<Object?> box = det0['box_xyxy_norm']! as List<Object?>;
      expect(box.length, 4);

      final ArchiveFile zippedImg = archive.files.firstWhere(
        (ArchiveFile f) => f.name == 'images/${correctedScan.uuid}.jpg',
      );
      final Uint8List diskBytes = await File(correctedScan.resolvedImagePath)
          .readAsBytes();
      expect(zippedImg.content, equals(diskBytes));

      // Verify exported_at timestamp updated in SQLite.
      final FeedbackEntry? updatedEntry =
          ((await feedbackRepo.getFeedbackForScan(
            correctedScan.id,
          )) as Success<FeedbackEntry?, Failure>).value;
      expect(updatedEntry?.exportedAt, isNotNull);
    });
  });
}
