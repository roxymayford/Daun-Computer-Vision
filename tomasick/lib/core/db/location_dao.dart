import 'package:drift/drift.dart';

import 'app_database.dart';
import 'tables.dart';

part 'location_dao.g.dart';

/// Data access object for user-defined garden bed/location tags (`DATA-MODEL.md` §1.4, `FR-29`).
@DriftAccessor(tables: <Type>[Locations])
class LocationDao extends DatabaseAccessor<AppDatabase>
    with _$LocationDaoMixin {
  /// Creates a [LocationDao].
  LocationDao(super.attachedDatabase);

  SimpleSelectStatement<$LocationsTable, LocationRow> _orderedQuery() {
    return select(locations)..orderBy(<OrderingTerm Function($LocationsTable)>[
      ($LocationsTable t) => OrderingTerm(expression: t.name),
      ($LocationsTable t) => OrderingTerm(expression: t.id),
    ]);
  }

  /// Watches all saved locations ordered alphabetically.
  Stream<List<LocationRow>> watchAll() => _orderedQuery().watch();

  /// Fetches all saved locations ordered alphabetically.
  Future<List<LocationRow>> getAll() => _orderedQuery().get();

  /// Fetches one location by [id].
  Future<LocationRow?> getById(int id) {
    return (select(
      locations,
    )..where(($LocationsTable t) => t.id.equals(id))).getSingleOrNull();
  }

  /// Inserts a new location row and returns its primary key.
  Future<int> insertLocation({required String name, required int createdAt}) {
    return into(locations)
        .insert(LocationsCompanion.insert(name: name, createdAt: createdAt));
  }

  /// Renames location [id] to [name].
  Future<int> renameLocation({required int id, required String name}) {
    return (update(locations)..where(($LocationsTable t) => t.id.equals(id)))
        .write(LocationsCompanion(name: Value<String>(name)));
  }

  /// Deletes location [id] (referencing scans become `location_id = NULL`).
  Future<int> deleteById(int id) {
    return (delete(
      locations,
    )..where(($LocationsTable t) => t.id.equals(id))).go();
  }
}
