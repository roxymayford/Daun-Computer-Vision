import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift_dev/api/migrations_native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tomasick/core/db/app_database.dart';

import 'generated_migrations/schema.dart';
import 'generated_migrations/schema_v1.dart' as v1;

void main() {
  // TC-33 / DATA-MODEL §6
  group('TC-33 AppDatabase v1 -> v2 migration', () {
    test('preserves existing scans, detections, and feedback with NULL handled_at and location_id', () async {
      final SchemaVerifier verifier = SchemaVerifier(GeneratedHelper());
      final InitializedSchema schema = await verifier.schemaAt(1);
      addTearDown(schema.close);

      final v1.DatabaseAtV1 oldDb = v1.DatabaseAtV1(schema.newConnection());
      final int scan1 = await oldDb.customInsert(
        'INSERT INTO scans (uuid, created_at, source, image_path, thumb_path, image_bytes, tier, primary_class_id, primary_score, candidates_json, model_version, is_corrected) '
        'VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
        variables: <Variable<Object>>[
          Variable.withString('uuid-v1-1'),
          Variable.withInt(1000),
          Variable.withString('capture'),
          Variable.withString('scans/2026/12/uuid-v1-1.jpg'),
          Variable.withString('thumbs/uuid-v1-1.jpg'),
          Variable.withInt(1200),
          Variable.withString('confident'),
          Variable.withString('late_blight'),
          Variable.withReal(0.91),
          Variable.withString('[{"class_id":"late_blight","score":0.91}]'),
          Variable.withString('yolo26n-E4_merged_640-e2e-w8a32-2026-12-05'),
          Variable.withInt(0),
        ],
        updates: {oldDb.scans},
      );
      final int scan2 = await oldDb.customInsert(
        'INSERT INTO scans (uuid, created_at, source, image_path, thumb_path, image_bytes, tier, primary_class_id, primary_score, candidates_json, model_version, is_corrected) '
        'VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
        variables: <Variable<Object>>[
          Variable.withString('uuid-v1-2'),
          Variable.withInt(2000),
          Variable.withString('gallery'),
          Variable.withString('scans/2026/12/uuid-v1-2.jpg'),
          Variable.withString('thumbs/uuid-v1-2.jpg'),
          Variable.withInt(1500),
          Variable.withString('confident'),
          Variable.withString('early_blight'),
          Variable.withReal(0.82),
          Variable.withString('[{"class_id":"early_blight","score":0.82}]'),
          Variable.withString('yolo26n-E4_merged_640-e2e-w8a32-2026-12-05'),
          Variable.withInt(1),
        ],
        updates: {oldDb.scans},
      );
      final int scan3 = await oldDb.customInsert(
        'INSERT INTO scans (uuid, created_at, source, image_path, thumb_path, image_bytes, tier, primary_class_id, primary_score, candidates_json, model_version, is_corrected) '
        'VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
        variables: <Variable<Object>>[
          Variable.withString('uuid-v1-3'),
          Variable.withInt(3000),
          Variable.withString('capture'),
          Variable.withString('scans/2026/12/uuid-v1-3.jpg'),
          Variable.withString('thumbs/uuid-v1-3.jpg'),
          Variable.withInt(900),
          Variable.withString('confident'),
          Variable.withString('healthy'),
          Variable.withReal(0.95),
          Variable.withString('[{"class_id":"healthy","score":0.95}]'),
          Variable.withString('yolo26n-E4_merged_640-e2e-w8a32-2026-12-05'),
          Variable.withInt(0),
        ],
        updates: {oldDb.scans},
      );

      await oldDb.customInsert(
        'INSERT INTO detections (scan_id, class_id, score, x1, y1, x2, y2) '
        'VALUES (?, ?, ?, ?, ?, ?, ?)',
        variables: <Variable<Object>>[
          Variable.withInt(scan1),
          Variable.withString('late_blight'),
          Variable.withReal(0.91),
          Variable.withReal(0.1),
          Variable.withReal(0.2),
          Variable.withReal(0.6),
          Variable.withReal(0.7),
        ],
        updates: {oldDb.detections},
      );
      await oldDb.customInsert(
        'INSERT INTO feedback (scan_id, created_at, correct_label, note) '
        'VALUES (?, ?, ?, ?)',
        variables: <Variable<Object>>[
          Variable.withInt(scan2),
          Variable.withInt(2500),
          Variable.withString('septoria_spot'),
          Variable.withString('Bercak lebih gelap'),
        ],
        updates: {oldDb.feedback},
      );
      await oldDb.close();

      final AppDatabase migratedDb = AppDatabase.forTesting(
        schema.newConnection(),
      );
      addTearDown(migratedDb.close);
      await verifier.migrateAndValidate(migratedDb, 2);

      final List<ScanRow> migratedScans = await migratedDb.scanDao.getScans();
      expect(migratedScans.length, 3);
      expect(migratedScans.map((ScanRow s) => s.id).toList(), <int>[
        scan3,
        scan2,
        scan1,
      ]);
      for (final ScanRow row in migratedScans) {
        expect(row.handledAt, isNull);
        expect(row.locationId, isNull);
      }

      final detail1 = await migratedDb.scanDao.getScanById(scan1);
      expect(detail1?.detections.length, 1);
      expect(detail1?.detections.first.classId, 'late_blight');

      final feedback2 = await migratedDb.feedbackDao.getFeedbackByScanId(scan2);
      expect(feedback2?.correctLabel, 'septoria_spot');
      expect(feedback2?.note, 'Bercak lebih gelap');

      // Verify new v2 tables and foreign keys work after migration.
      final int locId = await migratedDb.locationDao.insertLocation(
        name: 'Bedeng A',
        createdAt: 4000,
      );
      await migratedDb.scanDao.updateLocationId(scan1, locId);
      await migratedDb.scanDao.updateHandledAt(scan1, 4500);
      await migratedDb.reminderDao.insertReminder(scanId: scan2, fireAt: 9000);

      final updated1 = await migratedDb.scanDao.getScanById(scan1);
      expect(updated1?.scan.locationId, locId);
      expect(updated1?.scan.handledAt, 4500);

      // ON DELETE SET NULL on scans.location_id.
      await migratedDb.locationDao.deleteById(locId);
      final afterLocDelete = await migratedDb.scanDao.getScanById(scan1);
      expect(afterLocDelete?.scan.locationId, isNull);

      // ON DELETE CASCADE on reminders.scan_id.
      await migratedDb.scanDao.deleteScanById(scan2);
      expect(await migratedDb.reminderDao.getForScan(scan2), isEmpty);
    });
  });
}
