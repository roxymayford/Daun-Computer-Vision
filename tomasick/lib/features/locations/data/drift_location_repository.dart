import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/db/app_database.dart';
import '../../../core/db/database_provider.dart';
import '../../../core/errors/failure.dart';
import '../../../core/errors/result.dart';
import '../domain/location_repository.dart';
import '../domain/location_tag.dart';

/// [LocationRepository] backed by drift (`AppDatabase.locationDao`).
class DriftLocationRepository implements LocationRepository {
  /// Creates a [DriftLocationRepository].
  DriftLocationRepository({required this._db, DateTime Function()? nowProvider})
    : _nowProvider = nowProvider ?? (() => DateTime.now().toUtc());

  final AppDatabase _db;
  final DateTime Function() _nowProvider;

  @override
  Stream<List<LocationTag>> watchLocations() {
    return _db.locationDao.watchAll().map(
      (List<LocationRow> rows) => rows.map(_mapRow).toList(growable: false),
    );
  }

  @override
  Future<Result<List<LocationTag>, Failure>> getLocations() async {
    try {
      final List<LocationRow> rows = await _db.locationDao.getAll();
      return Success<List<LocationTag>, Failure>(
        rows.map(_mapRow).toList(growable: false),
      );
    } catch (error) {
      return Err<List<LocationTag>, Failure>(
        StorageFailure('Daftar lokasi gagal dimuat.', error),
      );
    }
  }

  @override
  Future<Result<LocationTag, Failure>> createLocation(String name) async {
    final String? validationError = _validateName(name);
    if (validationError != null) {
      return Err<LocationTag, Failure>(StorageFailure(validationError));
    }
    final String trimmed = name.trim();
    final DateTime createdAt = _nowProvider().toUtc();

    try {
      final bool duplicate = await _hasCaseInsensitiveDuplicate(trimmed);
      if (duplicate) {
        return const Err<LocationTag, Failure>(
          StorageFailure('Nama lokasi sudah dipakai.'),
        );
      }

      final int id = await _db.locationDao.insertLocation(
        name: trimmed,
        createdAt: createdAt.millisecondsSinceEpoch,
      );
      return Success<LocationTag, Failure>(
        LocationTag(id: id, name: trimmed, createdAt: createdAt),
      );
    } on SqliteException catch (error) {
      return Err<LocationTag, Failure>(
        StorageFailure('Nama lokasi sudah dipakai.', error),
      );
    } catch (error) {
      return Err<LocationTag, Failure>(
        StorageFailure('Lokasi baru gagal disimpan.', error),
      );
    }
  }

  @override
  Future<Result<void, Failure>> renameLocation(int id, String name) async {
    final String? validationError = _validateName(name);
    if (validationError != null) {
      return Err<void, Failure>(StorageFailure(validationError));
    }
    final String trimmed = name.trim();

    try {
      final bool duplicate = await _hasCaseInsensitiveDuplicate(
        trimmed,
        excludingId: id,
      );
      if (duplicate) {
        return const Err<void, Failure>(
          StorageFailure('Nama lokasi sudah dipakai.'),
        );
      }

      final int updated = await _db.locationDao.renameLocation(
        id: id,
        name: trimmed,
      );
      if (updated == 0) {
        return const Err<void, Failure>(
          StorageFailure('Lokasi yang akan diubah tidak ditemukan.'),
        );
      }
      return const Success<void, Failure>(null);
    } on SqliteException catch (error) {
      return Err<void, Failure>(
        StorageFailure('Nama lokasi sudah dipakai.', error),
      );
    } catch (error) {
      return Err<void, Failure>(
        StorageFailure('Nama lokasi gagal diubah.', error),
      );
    }
  }

  @override
  Future<Result<void, Failure>> deleteLocation(int id) async {
    try {
      final int deleted = await _db.locationDao.deleteById(id);
      if (deleted == 0) {
        return const Err<void, Failure>(
          StorageFailure('Lokasi yang akan dihapus tidak ditemukan.'),
        );
      }
      return const Success<void, Failure>(null);
    } catch (error) {
      return Err<void, Failure>(StorageFailure('Lokasi gagal dihapus.', error));
    }
  }

  Future<bool> _hasCaseInsensitiveDuplicate(
    String trimmedName, {
    int? excludingId,
  }) async {
    final String target = trimmedName.toLowerCase();
    final List<LocationRow> existing = await _db.locationDao.getAll();
    return existing.any(
      (LocationRow row) =>
          row.id != excludingId && row.name.trim().toLowerCase() == target,
    );
  }

  String? _validateName(String raw) {
    final String trimmed = raw.trim();
    if (trimmed.isEmpty) {
      return 'Nama lokasi tidak boleh kosong.';
    }
    if (trimmed.length > maxLocationNameLength) {
      return 'Nama lokasi maksimal $maxLocationNameLength karakter.';
    }
    return null;
  }

  static LocationTag _mapRow(LocationRow row) {
    return LocationTag(
      id: row.id,
      name: row.name,
      createdAt: DateTime.fromMillisecondsSinceEpoch(
        row.createdAt,
        isUtc: true,
      ),
    );
  }
}

/// Provides the app-wide [LocationRepository] (`FR-29`).
final locationRepositoryProvider = Provider<LocationRepository>((Ref ref) {
  return DriftLocationRepository(db: ref.watch(appDatabaseProvider));
});
