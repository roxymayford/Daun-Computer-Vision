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
import 'package:tomasick/features/history/data/drift_scan_repository.dart';
import 'package:tomasick/features/history/domain/history_formatters.dart';
import 'package:tomasick/features/history/domain/scan_record.dart';
import 'package:tomasick/features/result/domain/still_scan_input.dart';

Uint8List _sampleJpegBytes() {
  final img.Image canvas = img.Image(width: 400, height: 300);
  img.fill(canvas, color: img.ColorRgb8(72, 140, 62));
  return Uint8List.fromList(img.encodeJpg(canvas, quality: 85));
}

Detection _sampleDetection(String classId, double score) {
  return Detection(
    classId: classId,
    score: score,
    box: const BoxRect(left: 40, top: 30, right: 200, bottom: 180),
    normalizedBox: const NormalizedBox(
      left: 0.1,
      top: 0.1,
      right: 0.5,
      bottom: 0.6,
    ),
  );
}

void main() {
  late Directory tempDir;
  late AppDatabase db;
  late ImageStore imageStore;
  late DriftScanRepository repository;
  late Uint8List imageBytes;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('tomasick_repo_');
    db = AppDatabase.forTesting(NativeDatabase.memory());
    imageStore = ImageStore(baseDirectoryProvider: () async => tempDir);
    repository = DriftScanRepository(db: db, imageStore: imageStore);
    imageBytes = _sampleJpegBytes();
  });

  tearDown(() async {
    await db.close();
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  group(
    'DriftScanRepository (T4.3, FR-16..18, TC-06, TC-13, TC-18, TC-19)',
    () {
      test('TC-06: saves confident and uncertain scans with detections and media files', () async {
        final Result<ScanRecord, Failure> res1 = await repository.saveScan(
          SaveScanRequest(
            imageBytes: imageBytes,
            source: ScanSource.capture,
            summary: const ScanSummary(
              tier: ConfidenceTier.confident,
              primaryClassId: 'early_blight',
              primaryScore: 0.87,
              candidates: <CandidateScore>[
                CandidateScore(classId: 'early_blight', score: 0.87),
              ],
            ),
            detections: <Detection>[_sampleDetection('early_blight', 0.87)],
            modelVersion: 'yolo26n-E4_merged_640-e2e-w8a32-2026-12-05',
            createdAt: DateTime.utc(2026, 12, 5, 8, 0),
          ),
        );
        expect(res1.isSuccess, isTrue);
        final ScanRecord saved1 = (res1 as Success<ScanRecord, Failure>).value;
        expect(saved1.tier, ConfidenceTier.confident);
        expect(saved1.source, ScanSource.capture);
        expect(await File(saved1.resolvedImagePath).exists(), isTrue);
        expect(await File(saved1.resolvedThumbPath).exists(), isTrue);

        final Result<ScanRecord, Failure> res2 = await repository.saveScan(
          SaveScanRequest(
            imageBytes: imageBytes,
            source: ScanSource.gallery,
            summary: const ScanSummary(
              tier: ConfidenceTier.uncertain,
              primaryClassId: 'target_spot',
              primaryScore: 0.54,
              candidates: <CandidateScore>[
                CandidateScore(classId: 'target_spot', score: 0.54),
                CandidateScore(classId: 'early_blight', score: 0.42),
              ],
            ),
            detections: <Detection>[
              _sampleDetection('target_spot', 0.54),
              _sampleDetection('early_blight', 0.42),
            ],
            modelVersion: 'yolo26n-E4_merged_640-e2e-w8a32-2026-12-05',
            createdAt: DateTime.utc(2026, 12, 5, 9, 0),
          ),
        );
        expect(res2.isSuccess, isTrue);
        final ScanRecord saved2 = (res2 as Success<ScanRecord, Failure>).value;

        final Result<ScanDetail?, Failure> detailRes = await repository
            .getScanDetail(saved2.id);
        expect(detailRes.isSuccess, isTrue);
        final ScanDetail? detail =
            (detailRes as Success<ScanDetail?, Failure>).value;
        expect(detail, isNotNull);
        expect(detail!.detections.length, 2);
        expect(detail.scan.candidates.length, 2);
        expect(detail.scan.source, ScanSource.gallery);
      });

      test(
        'TC-13: rejects ConfidenceTier.notDetected and writes nothing',
        () async {
          final Result<ScanRecord, Failure> res = await repository.saveScan(
            SaveScanRequest(
              imageBytes: imageBytes,
              source: ScanSource.capture,
              summary: const ScanSummary(
                tier: ConfidenceTier.notDetected,
                primaryClassId: null,
                primaryScore: null,
                candidates: <CandidateScore>[],
              ),
              detections: const <Detection>[],
              modelVersion: 'yolo26n-E4_merged_640-e2e-w8a32-2026-12-05',
            ),
          );

          expect(res.isFailure, isTrue);
          final List<ScanRecord> rows =
              ((await repository.getScans())
                      as Success<List<ScanRecord>, Failure>)
                  .value;
          expect(rows, isEmpty);
          expect(await db.scanDao.getTotalImageBytes(), 0);
        },
      );

      test(
        'TC-18: filters 5 entries by early_blight ordered newest-first',
        () async {
          final List<(String, int, ConfidenceTier)> fixtures =
              <(String, int, ConfidenceTier)>[
                ('early_blight', 1000, ConfidenceTier.confident),
                ('healthy', 2000, ConfidenceTier.confident),
                ('septoria_spot', 3000, ConfidenceTier.confident),
                ('early_blight', 4000, ConfidenceTier.confident),
                ('late_blight', 5000, ConfidenceTier.uncertain),
              ];

          for (final (String classId, int ts, ConfidenceTier tier)
              in fixtures) {
            await repository.saveScan(
              SaveScanRequest(
                imageBytes: imageBytes,
                source: ScanSource.capture,
                summary: ScanSummary(
                  tier: tier,
                  primaryClassId: classId,
                  primaryScore: tier == ConfidenceTier.confident ? 0.85 : 0.52,
                  candidates: <CandidateScore>[
                    CandidateScore(
                      classId: classId,
                      score: tier == ConfidenceTier.confident ? 0.85 : 0.52,
                    ),
                  ],
                ),
                detections: <Detection>[_sampleDetection(classId, 0.85)],
                modelVersion: 'v1',
                createdAt: DateTime.fromMillisecondsSinceEpoch(ts, isUtc: true),
              ),
            );
          }

          final List<ScanRecord> filtered = ((await repository.getScans(
            classId: 'early_blight',
          )) as Success<List<ScanRecord>, Failure>).value;
          expect(filtered.length, 2);
          expect(filtered[0].createdAt.millisecondsSinceEpoch, 4000);
          expect(filtered[1].createdAt.millisecondsSinceEpoch, 1000);
        },
      );

      test('TC-19: deletes single entry + files, then deletes all clearing storage to 0', () async {
        final ScanRecord r1 = ((await repository.saveScan(
          SaveScanRequest(
            imageBytes: imageBytes,
            source: ScanSource.capture,
            summary: const ScanSummary(
              tier: ConfidenceTier.confident,
              primaryClassId: 'healthy',
              primaryScore: 0.91,
              candidates: <CandidateScore>[
                CandidateScore(classId: 'healthy', score: 0.91),
              ],
            ),
            detections: <Detection>[_sampleDetection('healthy', 0.91)],
            modelVersion: 'v1',
            createdAt: DateTime.utc(2026, 12, 5, 10, 0),
          ),
        )) as Success<ScanRecord, Failure>).value;

        final ScanRecord r2 = ((await repository.saveScan(
          SaveScanRequest(
            imageBytes: imageBytes,
            source: ScanSource.gallery,
            summary: const ScanSummary(
              tier: ConfidenceTier.confident,
              primaryClassId: 'leaf_mold',
              primaryScore: 0.82,
              candidates: <CandidateScore>[
                CandidateScore(classId: 'leaf_mold', score: 0.82),
              ],
            ),
            detections: <Detection>[_sampleDetection('leaf_mold', 0.82)],
            modelVersion: 'v1',
            createdAt: DateTime.utc(2026, 12, 5, 11, 0),
          ),
        )) as Success<ScanRecord, Failure>).value;

        // Also drop a dummy export file to confirm deleteAllScans empties exports/.
        final File exportFile = File(
          ImageStore.resolveAbsolutePath(tempDir.path, 'exports/dummy.zip'),
        );
        await exportFile.parent.create(recursive: true);
        await exportFile.writeAsBytes(<int>[1, 2, 3]);

        final Result<void, Failure> delOne = await repository.deleteScan(r1.id);
        expect(delOne.isSuccess, isTrue);
        expect(await File(r1.resolvedImagePath).exists(), isFalse);
        expect(await File(r1.resolvedThumbPath).exists(), isFalse);
        expect(await File(r2.resolvedImagePath).exists(), isTrue);

        final Result<void, Failure> delAll = await repository.deleteAllScans();
        expect(delAll.isSuccess, isTrue);
        expect(await db.scanDao.getTotalImageBytes(), 0);
        expect(await File(r2.resolvedImagePath).exists(), isFalse);
        expect(await exportFile.exists(), isFalse);
        expect(
          ((await repository.getScans()) as Success<List<ScanRecord>, Failure>)
              .value,
          isEmpty,
        );
      });

      test('cleanupOrphanFiles removes orphan files while keeping DB-referenced media', () async {
        final ScanRecord active = ((await repository.saveScan(
          SaveScanRequest(
            imageBytes: imageBytes,
            source: ScanSource.capture,
            summary: const ScanSummary(
              tier: ConfidenceTier.confident,
              primaryClassId: 'healthy',
              primaryScore: 0.90,
              candidates: <CandidateScore>[
                CandidateScore(classId: 'healthy', score: 0.90),
              ],
            ),
            detections: <Detection>[_sampleDetection('healthy', 0.90)],
            modelVersion: 'v1',
          ),
        )) as Success<ScanRecord, Failure>).value;

        final File orphan = File(
          ImageStore.resolveAbsolutePath(
            tempDir.path,
            'scans/2026/12/orphan-file.jpg',
          ),
        );
        await orphan.parent.create(recursive: true);
        await orphan.writeAsBytes(imageBytes);

        final Result<int, Failure> cleaned = await repository
            .cleanupOrphanFiles();
        expect(cleaned.isSuccess, isTrue);
        expect((cleaned as Success<int, Failure>).value, 1);
        expect(await orphan.exists(), isFalse);
        expect(await File(active.resolvedImagePath).exists(), isTrue);
      });

      test('markHandled, unmarkHandled, and setLocation update scan fields and fail for missing scanId', () async {
        final ScanRecord saved = ((await repository.saveScan(
          SaveScanRequest(
            imageBytes: imageBytes,
            source: ScanSource.capture,
            summary: const ScanSummary(
              tier: ConfidenceTier.confident,
              primaryClassId: 'late_blight',
              primaryScore: 0.91,
              candidates: <CandidateScore>[
                CandidateScore(classId: 'late_blight', score: 0.91),
              ],
            ),
            detections: <Detection>[_sampleDetection('late_blight', 0.91)],
            modelVersion: 'v1',
          ),
        )) as Success<ScanRecord, Failure>).value;

        final DateTime handledAt = DateTime.utc(2026, 12, 5, 12, 30);
        expect(
          (await repository.markHandled(
            saved.id,
            handledAt: handledAt,
          )).isSuccess,
          isTrue,
        );

        final int locId = await db.locationDao.insertLocation(
          name: 'Bedeng A',
          createdAt: 1000,
        );
        expect(
          (await repository.setLocation(saved.id, locId)).isSuccess,
          isTrue,
        );

        var detail = ((await repository.getScanDetail(
          saved.id,
        )) as Success<ScanDetail?, Failure>).value;
        expect(detail?.scan.handledAt, handledAt);
        expect(detail?.scan.isHandled, isTrue);
        expect(detail?.scan.locationId, locId);

        expect((await repository.unmarkHandled(saved.id)).isSuccess, isTrue);
        expect(
          (await repository.setLocation(saved.id, null)).isSuccess,
          isTrue,
        );

        detail = ((await repository.getScanDetail(
          saved.id,
        )) as Success<ScanDetail?, Failure>).value;
        expect(detail?.scan.handledAt, isNull);
        expect(detail?.scan.isHandled, isFalse);
        expect(detail?.scan.locationId, isNull);

        expect((await repository.markHandled(99999)).isFailure, isTrue);
        expect((await repository.unmarkHandled(99999)).isFailure, isTrue);
        expect((await repository.setLocation(99999, null)).isFailure, isTrue);
      });

      test('HistoryStats and formatters compute accurate counts and Indonesian labels', () {
        expect(formatStorageBytes(0), '0 B');
        expect(formatStorageBytes(512), '512 B');
        expect(formatStorageBytes(126976), '124 KB');
        expect(formatStorageBytes(3565158), '3,4 MB');

        final DateTime localSample = DateTime(2026, 12, 5, 9, 5).toUtc();
        expect(formatIndonesianDateTime(localSample), '5 Des 2026, 09:05');

        final HistoryStats stats = HistoryStats.fromScans(<ScanRecord>[
          ScanRecord(
            id: 1,
            uuid: 'a',
            createdAt: DateTime.utc(2026, 12, 5),
            source: ScanSource.capture,
            imagePath: 'scans/2026/12/a.jpg',
            thumbPath: 'thumbs/a.jpg',
            resolvedImagePath: '/tmp/a.jpg',
            resolvedThumbPath: '/tmp/ta.jpg',
            imageBytes: 1000,
            tier: ConfidenceTier.confident,
            primaryClassId: 'healthy',
            primaryScore: 0.9,
            candidates: const <CandidateScore>[],
            modelVersion: 'v1',
            isCorrected: false,
          ),
          ScanRecord(
            id: 2,
            uuid: 'b',
            createdAt: DateTime.utc(2026, 12, 5),
            source: ScanSource.capture,
            imagePath: 'scans/2026/12/b.jpg',
            thumbPath: 'thumbs/b.jpg',
            resolvedImagePath: '/tmp/b.jpg',
            resolvedThumbPath: '/tmp/tb.jpg',
            imageBytes: 2500,
            tier: ConfidenceTier.uncertain,
            primaryClassId: 'healthy',
            primaryScore: 0.5,
            candidates: const <CandidateScore>[],
            modelVersion: 'v1',
            isCorrected: false,
          ),
          ScanRecord(
            id: 3,
            uuid: 'c',
            createdAt: DateTime.utc(2026, 12, 5),
            source: ScanSource.gallery,
            imagePath: 'scans/2026/12/c.jpg',
            thumbPath: 'thumbs/c.jpg',
            resolvedImagePath: '/tmp/c.jpg',
            resolvedThumbPath: '/tmp/tc.jpg',
            imageBytes: 1500,
            tier: ConfidenceTier.confident,
            primaryClassId: 'early_blight',
            primaryScore: 0.85,
            candidates: const <CandidateScore>[],
            modelVersion: 'v1',
            isCorrected: true,
          ),
        ]);

        expect(stats.totalScans, 3);
        expect(stats.healthyCount, 1);
        expect(stats.needsAttentionCount, 2);
        expect(stats.totalBytes, 5000);
        expect(stats.healthyRatio, closeTo(1 / 3, 1e-6));
      });
    },
  );
}
