import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/failure.dart';
import '../../../core/errors/result.dart';
import '../data/asset_disease_repository.dart';
import '../domain/disease_info.dart';
import '../domain/disease_repository.dart';

/// Provides the offline [DiseaseRepository] (`ARCHITECTURE.md` §3).
final diseaseRepositoryProvider = Provider<DiseaseRepository>(
  (ref) => AssetDiseaseRepository(),
);

/// Loads all 10 entries for `SCR-09` Ensiklopedia.
final diseaseListProvider = FutureProvider<Result<List<DiseaseInfo>, Failure>>(
  (ref) => ref.watch(diseaseRepositoryProvider).getAll(),
);

/// Loads a single disease entry by `classId` for `SCR-05` Info Penyakit.
final diseaseByIdProvider =
    FutureProvider.family<Result<DiseaseInfo, Failure>, String>(
      (ref, String classId) =>
          ref.watch(diseaseRepositoryProvider).getByClassId(classId),
    );
