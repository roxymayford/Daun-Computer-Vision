import 'package:drift/drift.dart';

/// Saved still-scan records (`DATA-MODEL.md` §1.1).
@DataClassName('ScanRow')
@TableIndex(
  name: 'idx_scans_created_at',
  columns: <Object>{IndexedColumn(#createdAt, orderBy: OrderingMode.desc)},
)
@TableIndex(name: 'idx_scans_primary_class', columns: <Object>{#primaryClassId})
@TableIndex(name: 'idx_scans_location', columns: <Object>{#locationId})
class Scans extends Table {
  /// Auto-increment primary key.
  IntColumn get id => integer().autoIncrement()();

  /// Unique UUID v4 also used for local image filenames.
  TextColumn get uuid => text().unique()();

  /// Creation timestamp as UTC epoch milliseconds.
  IntColumn get createdAt => integer()();

  /// Image origin (`capture` or `gallery`).
  TextColumn get source => text()();

  /// Relative path to compressed scan image under app documents directory.
  TextColumn get imagePath => text()();

  /// Relative path to thumbnail image under app documents directory.
  TextColumn get thumbPath => text()();

  /// Combined compressed photo + thumbnail byte count (`FR-18`).
  IntColumn get imageBytes => integer()();

  /// Confidence tier (`confident` or `uncertain`).
  TextColumn get tier => text()();

  /// Primary summarized class ID.
  TextColumn get primaryClassId => text()();

  /// Primary summarized confidence score in `[0.0, 1.0]`.
  RealColumn get primaryScore => real()();

  /// JSON array of up to 2 `{class_id, score}` candidates.
  TextColumn get candidatesJson => text()();

  /// Model version string read from `app_config.json`.
  TextColumn get modelVersion => text()();

  /// Whether user feedback has corrected/flagged this scan (`FR-19`).
  BoolColumn get isCorrected => boolean().withDefault(const Constant(false))();

  /// UTC epoch milliseconds when a high-severity scan was marked handled (`FR-26`).
  IntColumn get handledAt => integer().nullable()();

  /// Optional bed/location tag (`FR-29`, `ON DELETE SET NULL`).
  IntColumn get locationId => integer().nullable().references(
    Locations,
    #id,
    onDelete: KeyAction.setNull,
  )();
}

/// Stored normalized bounding boxes for a saved scan (`DATA-MODEL.md` §1.2).
@DataClassName('DetectionRow')
@TableIndex(name: 'idx_detections_scan', columns: <Object>{#scanId})
class Detections extends Table {
  /// Auto-increment primary key.
  IntColumn get id => integer().autoIncrement()();

  /// Owning scan ID (`ON DELETE CASCADE`).
  IntColumn get scanId =>
      integer().references(Scans, #id, onDelete: KeyAction.cascade)();

  /// Canonical class ID.
  TextColumn get classId => text()();

  /// Detection confidence score in `[0.0, 1.0]`.
  RealColumn get score => real()();

  /// Normalized left edge `[0.0, 1.0]` relative to stored image.
  RealColumn get x1 => real()();

  /// Normalized top edge `[0.0, 1.0]` relative to stored image.
  RealColumn get y1 => real()();

  /// Normalized right edge `[0.0, 1.0]` relative to stored image.
  RealColumn get x2 => real()();

  /// Normalized bottom edge `[0.0, 1.0]` relative to stored image.
  RealColumn get y2 => real()();
}

/// User correction feedback attached to a saved scan (`DATA-MODEL.md` §1.3).
@DataClassName('FeedbackRow')
class FeedbackEntries extends Table {
  @override
  String get tableName => 'feedback';

  /// Auto-increment primary key.
  IntColumn get id => integer().autoIncrement()();

  /// Owning scan ID (`UNIQUE`, `ON DELETE CASCADE`).
  IntColumn get scanId =>
      integer().unique().references(Scans, #id, onDelete: KeyAction.cascade)();

  /// Creation/update timestamp as UTC epoch milliseconds.
  IntColumn get createdAt => integer()();

  /// Selected label (`10 classes` | `not_tomato` | `unknown`).
  TextColumn get correctLabel => text()();

  /// Optional user note (max 500 characters).
  TextColumn get note => text().nullable()();

  /// Last export timestamp as UTC epoch milliseconds, if exported.
  IntColumn get exportedAt => integer().nullable()();
}

/// User-defined garden beds or locations (`DATA-MODEL.md` §1.4, `FR-29`).
@DataClassName('LocationRow')
class Locations extends Table {
  /// Auto-increment primary key.
  IntColumn get id => integer().autoIncrement()();

  /// Unique display name (1..40 characters).
  TextColumn get name => text().withLength(min: 1, max: 40).unique()();

  /// Creation timestamp as UTC epoch milliseconds.
  IntColumn get createdAt => integer()();
}

/// Local follow-up reminder schedules (`DATA-MODEL.md` §1.5, `FR-30`).
@DataClassName('ReminderRow')
@TableIndex(name: 'idx_reminders_fire_at', columns: <Object>{#fireAt})
class Reminders extends Table {
  /// Auto-increment primary key.
  IntColumn get id => integer().autoIncrement()();

  /// Owning scan ID (`ON DELETE CASCADE`).
  IntColumn get scanId =>
      integer().references(Scans, #id, onDelete: KeyAction.cascade)();

  /// Scheduled notification timestamp as UTC epoch milliseconds.
  IntColumn get fireAt => integer()();

  /// Whether the reminder has fired, expired, or been cancelled.
  BoolColumn get done => boolean().withDefault(const Constant(false))();
}
