// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'feedback_dao.dart';

// ignore_for_file: type=lint
mixin _$FeedbackDaoMixin on DatabaseAccessor<AppDatabase> {
  $LocationsTable get locations => attachedDatabase.locations;
  $ScansTable get scans => attachedDatabase.scans;
  $DetectionsTable get detections => attachedDatabase.detections;
  $FeedbackEntriesTable get feedbackEntries => attachedDatabase.feedbackEntries;
  FeedbackDaoManager get managers => FeedbackDaoManager(this);
}

class FeedbackDaoManager {
  final _$FeedbackDaoMixin _db;
  FeedbackDaoManager(this._db);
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
