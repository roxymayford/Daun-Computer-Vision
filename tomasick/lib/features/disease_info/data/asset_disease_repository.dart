import 'package:flutter/services.dart';
import 'package:logging/logging.dart';

import '../../../core/errors/failure.dart';
import '../../../core/errors/result.dart';
import '../../../core/logging/app_logger.dart';
import '../domain/disease_catalog_parser.dart';
import '../domain/disease_info.dart';
import '../domain/disease_repository.dart';

/// [DiseaseRepository] backed by bundled `assets/data/diseases.json` (`FR-13`).
class AssetDiseaseRepository implements DiseaseRepository {
  /// Creates an [AssetDiseaseRepository].
  AssetDiseaseRepository({
    AssetBundle? assetBundle,
    this.assetPath = defaultAssetPath,
  }) : _assetBundle = assetBundle ?? rootBundle;

  /// Default bundled asset path.
  static const String defaultAssetPath = 'assets/data/diseases.json';

  static final Logger _log = AppLogger.scope('disease.repo');

  final AssetBundle _assetBundle;

  /// Asset path loaded by [getAll] and [getByClassId].
  final String assetPath;

  DiseaseCatalog? _cachedCatalog;

  Future<DiseaseCatalog> _loadCatalog() async {
    final DiseaseCatalog? cached = _cachedCatalog;
    if (cached != null) return cached;

    final String rawJson = await _assetBundle.loadString(
      assetPath,
      cache: false,
    );
    final DiseaseCatalog parsed = DiseaseCatalogParser.parse(rawJson);
    _cachedCatalog = parsed;
    return parsed;
  }

  @override
  Future<Result<List<DiseaseInfo>, Failure>> getAll() async {
    try {
      final DiseaseCatalog catalog = await _loadCatalog();
      return Success<List<DiseaseInfo>, Failure>(catalog.diseases);
    } catch (error) {
      _log.severe('Failed to load disease catalog from $assetPath', error);
      return Err<List<DiseaseInfo>, Failure>(
        StorageFailure('Data ensiklopedia penyakit gagal dimuat.', error),
      );
    }
  }

  @override
  Future<Result<DiseaseInfo, Failure>> getByClassId(String classId) async {
    try {
      final DiseaseCatalog catalog = await _loadCatalog();
      for (final DiseaseInfo entry in catalog.diseases) {
        if (entry.classId == classId) {
          return Success<DiseaseInfo, Failure>(entry);
        }
      }
      _log.warning('Missing disease entry for class_id="$classId"');
      return Err<DiseaseInfo, Failure>(
        MissingDiseaseEntryFailure(
          'Entri penyakit untuk "$classId" belum tersedia.',
        ),
      );
    } catch (error) {
      _log.severe('Failed to read disease entry "$classId"', error);
      return Err<DiseaseInfo, Failure>(
        StorageFailure('Data penyakit gagal dimuat.', error),
      );
    }
  }
}
