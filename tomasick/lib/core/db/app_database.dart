import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:path_provider/path_provider.dart';

import 'feedback_dao.dart';
import 'location_dao.dart';
import 'reminder_dao.dart';
import 'scan_dao.dart';
import 'schema_versions.dart';
import 'tables.dart';

part 'app_database.g.dart';

/// Local SQLite database backed by drift (`DATA-MODEL.md` §1, `ADR-02`).
@DriftDatabase(
  tables: <Type>[Scans, Detections, FeedbackEntries, Locations, Reminders],
  daos: <Type>[ScanDao, FeedbackDao, LocationDao, ReminderDao],
)
class AppDatabase extends _$AppDatabase {
  /// Opens `tomasick.sqlite` inside internal app documents directory on a background isolate.
  AppDatabase()
    : super(
        driftDatabase(
          name: 'tomasick',
          native: const DriftNativeOptions(
            databaseDirectory: getApplicationDocumentsDirectory,
          ),
        ),
      );

  /// Creates an [AppDatabase] with an explicit [QueryExecutor] for unit tests.
  AppDatabase.forTesting(super.e);

  @override
  int get schemaVersion => 2;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (Migrator m) => m.createAll(),
    onUpgrade: stepByStep(
      from1To2: (Migrator m, Schema2 schema) async {
        // Create locations before adding scans.location_id foreign key.
        await m.createTable(schema.locations);
        await m.createTable(schema.reminders);
        await m.addColumn(schema.scans, schema.scans.handledAt);
        await m.addColumn(schema.scans, schema.scans.locationId);
        await m.createIndex(schema.idxScansLocation);
        await m.createIndex(schema.idxRemindersFireAt);
      },
    ),
    beforeOpen: (OpeningDetails details) async {
      await customStatement('PRAGMA foreign_keys = ON');
    },
  );
}
