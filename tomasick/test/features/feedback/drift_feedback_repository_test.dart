import 'dart:io';
import 'dart:typed_data';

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
import 'package:tomasick/features/feedback/domain/feedback_entry.dart';
import 'package:tomasick/features/feedback/domain/feedback_labels.dart';
import 'package:tomasick/features/history/data/drift_scan_repository.dart';
import 'package:tomasick/features/history/domain/scan_record.dart';
import 'package:tomasick/features/result/domain/still_scan_input.dart';

Uint8List _sampleJpeg() {
  final img.Image canvas = img.Image(width: 200, height: 150);
  img.fill(canvas, color: img.ColorRgb8(72, 138, 62));
  return Uint8List.fromList(img.encodeJpg(canvas, quality: 85));
}

Future<ScanRecord> _seedScan(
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
          box: const BoxRect(left: 10, top: 10, right: 120, bottom: 100),
          normalizedBox: const NormalizedBox(
            left: 0.05,
            top: 0.067,
            right: 0.6,
            bottom: 0.667,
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

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('tomasick_fb_repo_');
    db = AppDatabase.forTesting(NativeDatabase.memory());
    imageStore = ImageStore(baseDirectoryProvider: () async => tempDir);
    scanRepo = DriftScanRepository(db: db, imageStore: imageStore);
    feedbackRepo = DriftFeedbackRepository(db: db, imageStore: imageStore);
  });

  tearDown(() async {
    await db.close();
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  group('DriftFeedbackRepository (T5.1, FR-19, TC-20)', () {
    test('TC-20: saves not_tomato + note, sets is_corrected=1, and updates in place on edit', () async {
      final ScanRecord scan = await _seedScan(
        scanRepo,
        classId: 'early_blight',
        score: 0.84,
        createdAt: DateTime.utc(2026, 12, 5, 8, 0),
      );
      expect(scan.isCorrected, isFalse);

      final Result<FeedbackEntry, Failure> insertRes = await feedbackRepo
          .saveFeedback(
            SaveFeedbackRequest(
              scanId: scan.id,
              correctLabel: feedbackLabelNotTomato,
              note: '  Ini daun cabai di samping bedengan  ',
            ),
          );
      expect(insertRes.isSuccess, isTrue);
      final FeedbackEntry first =
          (insertRes as Success<FeedbackEntry, Failure>).value;
      expect(first.scanId, scan.id);
      expect(first.correctLabel, feedbackLabelNotTomato);
      expect(first.note, 'Ini daun cabai di samping bedengan');

      final ScanDetail? updatedScan = ((await scanRepo.getScanDetail(
        scan.id,
      )) as Success<ScanDetail?, Failure>).value;
      expect(updatedScan?.scan.isCorrected, isTrue);

      // Edit existing feedback -> updates same row instead of inserting duplicate.
      final Result<FeedbackEntry, Failure> updateRes = await feedbackRepo
          .saveFeedback(
            const SaveFeedbackRequest(
              scanId: 1,
              correctLabel: 'septoria_spot',
              note: '   ',
            ),
          );
      expect(updateRes.isSuccess, isTrue);
      final FeedbackEntry edited =
          (updateRes as Success<FeedbackEntry, Failure>).value;
      expect(edited.id, first.id);
      expect(edited.correctLabel, 'septoria_spot');
      expect(edited.note, isNull);

      final List<FeedbackRow> allRows = await db
          .select(db.feedbackEntries)
          .get();
      expect(allRows.length, 1);
    });

    test('validates label whitelist and 500-character note limit', () async {
      final ScanRecord scan = await _seedScan(
        scanRepo,
        classId: 'healthy',
        score: 0.92,
        createdAt: DateTime.utc(2026, 12, 5, 9, 0),
      );

      final Result<FeedbackEntry, Failure> badLabel = await feedbackRepo
          .saveFeedback(
            SaveFeedbackRequest(scanId: scan.id, correctLabel: 'invalid_label'),
          );
      expect(badLabel.isFailure, isTrue);

      final Result<FeedbackEntry, Failure> longNote = await feedbackRepo
          .saveFeedback(
            SaveFeedbackRequest(
              scanId: scan.id,
              correctLabel: feedbackLabelUnknown,
              note: 'a' * (feedbackNoteMaxLength + 1),
            ),
          );
      expect(longNote.isFailure, isTrue);
    });

    test('getExportItems returns only scans that have feedback', () async {
      final ScanRecord scanWithFeedback = await _seedScan(
        scanRepo,
        classId: 'early_blight',
        score: 0.81,
        createdAt: DateTime.utc(2026, 12, 5, 9, 0),
      );
      await _seedScan(
        scanRepo,
        classId: 'healthy',
        score: 0.95,
        createdAt: DateTime.utc(2026, 12, 5, 10, 0),
      );

      await feedbackRepo.saveFeedback(
        SaveFeedbackRequest(
          scanId: scanWithFeedback.id,
          correctLabel: 'target_spot',
          note: 'Bercak konsentris',
        ),
      );

      final Result<List<FeedbackExportItem>, Failure> itemsRes =
          await feedbackRepo.getExportItems();
      expect(itemsRes.isSuccess, isTrue);
      final List<FeedbackExportItem> items =
          (itemsRes as Success<List<FeedbackExportItem>, Failure>).value;
      expect(items.length, 1);
      expect(items.first.scanUuid, scanWithFeedback.uuid);
      expect(items.first.correctLabel, 'target_spot');
      expect(items.first.note, 'Bercak konsentris');
      expect(items.first.detections.length, 1);
      expect(await File(items.first.resolvedImagePath).exists(), isTrue);
    });
  });
}
