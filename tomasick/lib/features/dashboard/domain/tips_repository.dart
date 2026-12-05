import '../../../core/errors/failure.dart';
import '../../../core/errors/result.dart';
import 'daily_tip.dart';

/// Repository contract for offline daily tips (`FR-28`).
abstract class TipsRepository {
  /// Returns all configured daily tips from local assets.
  Future<Result<List<DailyTip>, Failure>> getAll();
}
