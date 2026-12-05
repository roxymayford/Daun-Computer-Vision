import '../../../core/errors/failure.dart';
import '../../../core/errors/result.dart';
import 'location_tag.dart';

/// Maximum allowed characters for a location tag name (`DATA-MODEL.md` §1.4).
const int maxLocationNameLength = 40;

/// Repository contract for managing local plant location tags (`FR-29`).
abstract class LocationRepository {
  /// Watches all location tags sorted alphabetically.
  Stream<List<LocationTag>> watchLocations();

  /// Fetches all location tags sorted alphabetically.
  Future<Result<List<LocationTag>, Failure>> getLocations();

  /// Creates a new location tag after trimming and uniqueness validation.
  Future<Result<LocationTag, Failure>> createLocation(String name);

  /// Renames location [id] to [name] after trimming and uniqueness validation.
  Future<Result<void, Failure>> renameLocation(int id, String name);

  /// Deletes location [id]; referencing scans become unassigned (`location_id = NULL`).
  Future<Result<void, Failure>> deleteLocation(int id);
}
