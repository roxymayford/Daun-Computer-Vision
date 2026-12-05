// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'scan_dao.dart';

// ignore_for_file: type=lint
mixin _$ScanDaoMixin on DatabaseAccessor<AppDatabase> {
  $LocationsTable get locations => attachedDatabase.locations;
  $ScansTable get scans => attachedDatabase.scans;
  $DetectionsTable get detections => attachedDatabase.detections;
  $FeedbackEntriesTable get feedbackEntries => attachedDatabase.feedbackEntries;
  ScanDaoManager get managers => ScanDaoManager(this);
}

class ScanDaoManager {
  final _$ScanDaoMixin _db;
  ScanDaoManager(this._db);
  $$LocationsTableTableManager get locations =>
      $$LocationsTableTableManager(_db.attachedDatabase, _db.locations);
  $$ScansTableTableManager get scans =>
      $$ScansTableTableManager(_db.attachedDatabase, _db.scans);
  $$DetectionsTableTableManager get detections =>
      $$DetectionsTableTableManager(_db.attachedDatabase, _db.detections);
  $$FeedbackEntriesTableTableManager get feedbackEntries =>
      $$FeedbackEntriesTableTableManager(
        _db.attachedDatabase,
        _db.feedbackEntries,
      );
}
