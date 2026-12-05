import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tomasick/core/db/app_database.dart';

void main() {
  late AppDatabase db;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
  });

  tearDown(() async {
    await db.close();
  });

  ScansCompanion buildScan({
    required String uuid,
    required int createdAt,
    String primaryClassId = 'early_blight',
    int imageBytes = 2048,
  }) {
    return ScansCompanion.insert(
      uuid: uuid,
      createdAt: createdAt,
      source: 'capture',
      imagePath: 'scans/2026/12/$uuid.jpg',
      thumbPath: 'thumbs/$uuid.jpg',
      imageBytes: imageBytes,
      tier: 'confident',
      primaryClassId: primaryClassId,
      primaryScore: 0.88,
      candidatesJson: '[{"class_id":"$primaryClassId","score":0.88}]',
      modelVersion: 'yolo26n-E4_merged_640-e2e-w8a32-2026-12-05',
    );
  }

  group('AppDatabase schema v2 (T4.1, T6.3, DATA-MODEL §1)', () {
    test('creates scans, detections, feedback, locations, reminders tables and required indexes', () async {
      final rows = await db
          .customSelect(
            "SELECT type, name, sql FROM sqlite_master WHERE type IN ('table', 'index') ORDER BY name",
          )
          .get();

      final Set<String> tableNames = rows
          .where((r) => r.read<String>('type') == 'table')
          .map((r) => r.read<String>('name'))
          .toSet();
      expect(
        tableNames,
        containsAll(<String>[
          'scans',
          'detections',
          'feedback',
          'locations',
          'reminders',
        ]),
      );

      final Map<String, String> indexes = <String, String>{
        for (final row in rows.where((r) => r.read<String>('type') == 'index'))
          row.read<String>('name'): row.readNullable<String>('sql') ?? '',
      };
      expect(
        indexes.keys,
        containsAll(<String>[
          'idx_scans_created_at',
          'idx_scans_primary_class',
          'idx_scans_location',
          'idx_detections_scan',
          'idx_reminders_fire_at',
        ]),
      );
      expect(indexes['idx_scans_created_at'], contains('created_at DESC'));
    });

    test('orders scans created_at DESC, filters by primaryClassId, and defaults isCorrected=false', () async {
      final int id1 = await db.scanDao.insertScanWithDetections(
        buildScan(
          uuid: 'u-1',
          createdAt: 1000,
          primaryClassId: 'early_blight',
          imageBytes: 100,
        ),
        <DetectionsCompanion>[
          DetectionsCompanion.insert(
            scanId: 0,
            classId: 'early_blight',
            score: 0.88,
            x1: 0.1,
            y1: 0.2,
            x2: 0.5,
            y2: 0.6,
          ),
        ],
      );
      final int id2 = await db.scanDao.insertScanWithDetections(
        buildScan(
          uuid: 'u-2',
          createdAt: 3000,
          primaryClassId: 'healthy',
          imageBytes: 250,
        ),
        const <DetectionsCompanion>[],
      );
      final int id3 = await db.scanDao.insertScanWithDetections(
        buildScan(
          uuid: 'u-3',
          createdAt: 2000,
          primaryClassId: 'early_blight',
          imageBytes: 150,
        ),
        const <DetectionsCompanion>[],
      );

      final List<ScanRow> all = await db.scanDao.getScans();
      expect(all.map((s) => s.id).toList(), <int>[id2, id3, id1]);
      expect(all.every((s) => !s.isCorrected), isTrue);

      final List<ScanRow> filtered = await db.scanDao.getScans(
        classId: 'early_blight',
      );
      expect(filtered.map((s) => s.id).toList(), <int>[id3, id1]);

      expect(await db.scanDao.getTotalImageBytes(), 500);
      expect(await db.scanDao.getAllStoredRelativePaths(), <String>{
        'scans/2026/12/u-1.jpg',
        'thumbs/u-1.jpg',
        'scans/2026/12/u-2.jpg',
        'thumbs/u-2.jpg',
        'scans/2026/12/u-3.jpg',
        'thumbs/u-3.jpg',
      });
    });

    test('cascades deletes from scans to detections and feedback', () async {
      final int scanId = await db.scanDao.insertScanWithDetections(
        buildScan(uuid: 'u-cascade', createdAt: 5000),
        <DetectionsCompanion>[
          DetectionsCompanion.insert(
            scanId: 0,
            classId: 'early_blight',
            score: 0.8,
            x1: 0.1,
            y1: 0.1,
            x2: 0.9,
            y2: 0.9,
          ),
        ],
      );

      await db
          .into(db.feedbackEntries)
          .insert(
            FeedbackEntriesCompanion.insert(
              scanId: scanId,
              createdAt: 5500,
              correctLabel: 'septoria_spot',
              note: const Value('Uji catatan'),
            ),
          );

      expect((await db.scanDao.getScanById(scanId))?.detections.length, 1);

      final int deleted = await db.scanDao.deleteScanById(scanId);
      expect(deleted, 1);

      expect(await db.scanDao.getScanById(scanId), isNull);
      final remainingDetections = await db.select(db.detections).get();
      final remainingFeedback = await db.select(db.feedbackEntries).get();
      expect(remainingDetections, isEmpty);
      expect(remainingFeedback, isEmpty);
    });

    test('enforces UNIQUE on scans.uuid and feedback.scan_id', () async {
      final int scanId = await db.scanDao.insertScanWithDetections(
        buildScan(uuid: 'dup-uuid', createdAt: 1000),
        const <DetectionsCompanion>[],
      );

      await expectLater(
        () => db.scanDao.insertScanWithDetections(
          buildScan(uuid: 'dup-uuid', createdAt: 2000),
          const <DetectionsCompanion>[],
        ),
        throwsA(isA<SqliteException>()),
      );

      await db
          .into(db.feedbackEntries)
          .insert(
            FeedbackEntriesCompanion.insert(
              scanId: scanId,
              createdAt: 1500,
              correctLabel: 'not_tomato',
            ),
          );

      await expectLater(
        () => db
            .into(db.feedbackEntries)
            .insert(
              FeedbackEntriesCompanion.insert(
                scanId: scanId,
                createdAt: 1600,
                correctLabel: 'unknown',
              ),
            ),
        throwsA(isA<SqliteException>()),
      );
    });

    test('supports locations ON DELETE SET NULL, unique names, and reminders cascade/expiry', () async {
      final int locA = await db.locationDao.insertLocation(
        name: 'Bedeng A',
        createdAt: 1000,
      );
      await expectLater(
        () => db.locationDao.insertLocation(name: 'Bedeng A', createdAt: 2000),
        throwsA(isA<SqliteException>()),
      );

      final int scanId = await db.scanDao.insertScanWithDetections(
        buildScan(
          uuid: 'u-loc',
          createdAt: 1000,
          primaryClassId: 'late_blight',
        ),
        const <DetectionsCompanion>[],
      );

      await db.scanDao.updateLocationId(scanId, locA);
      await db.scanDao.updateHandledAt(scanId, 5000);
      var loaded = await db.scanDao.getScanById(scanId);
      expect(loaded?.scan.locationId, locA);
      expect(loaded?.scan.handledAt, 5000);

      await db.locationDao.deleteById(locA);
      loaded = await db.scanDao.getScanById(scanId);
      expect(loaded?.scan.locationId, isNull);

      await db.reminderDao.insertReminder(scanId: scanId, fireAt: 3000);
      await db.reminderDao.insertReminder(scanId: scanId, fireAt: 9000);
      expect((await db.reminderDao.getPending()).length, 2);

      await db.reminderDao.markExpiredDone(4000);
      final pending = await db.reminderDao.getPending();
      expect(pending.length, 1);
      expect(pending.single.fireAt, 9000);

      await db.scanDao.deleteScanById(scanId);
      expect(await db.reminderDao.getForScan(scanId), isEmpty);
    });
  });
}
