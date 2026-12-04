import '../../../core/errors/failure.dart';
import '../../../core/errors/result.dart';
import 'disease_info.dart';

/// Provides offline tomato disease knowledge entries (`FR-12`, `FR-13`, `FR-21`).
abstract class DiseaseRepository {
  /// Returns all 10 condition entries in canonical order.
  Future<Result<List<DiseaseInfo>, Failure>> getAll();

  /// Looks up a single disease entry by [classId].
  Future<Result<DiseaseInfo, Failure>> getByClassId(String classId);
}
