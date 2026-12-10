import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/failure.dart';
import '../../../core/errors/result.dart';
import '../domain/adaptive_model_repository.dart';
import '../domain/model_descriptor.dart';
import '../domain/prototype_bank.dart';
import '../domain/prototype_entry.dart';
import '../domain/prototype_math.dart';
import 'local_model_catalog_repository.dart';
import 'local_prototype_bank_repository.dart';

/// Sample photo + user-confirmed leaf box passed when adding a custom class.
class CustomClassSampleInput {
  /// Creates a [CustomClassSampleInput].
  const CustomClassSampleInput({
    required this.imageBytes,
    required this.x1,
    required this.y1,
    required this.x2,
    required this.y2,
    this.embedding,
  });

  /// Raw JPEG/PNG image bytes of the leaf sample.
  final Uint8List imageBytes;

  /// Normalized box left coordinate `[0, 1]`.
  final double x1;

  /// Normalized box top coordinate `[0, 1]`.
  final double y1;

  /// Normalized box right coordinate `[0, 1]`.
  final double x2;

  /// Normalized box bottom coordinate `[0, 1]`.
  final double y2;

  /// Optional embedding precomputed by the active student interpreter.
  final List<double>? embedding;
}

/// Presentation state tracking active model and background model-switch status.
class AdaptiveModelViewState {
  /// Creates an [AdaptiveModelViewState].
  const AdaptiveModelViewState({
    required this.catalog,
    this.switchingToModelId,
    this.statusMessage,
  });

  /// Loaded catalog of bundled and imported models.
  final ModelCatalogState catalog;

  /// Non-null while loading and verifying a new model in the background.
  final String? switchingToModelId;

  /// Optional transient status or error note for UI feedback.
  final String? statusMessage;

  /// Currently active model descriptor (kept live during background swaps).
  ModelDescriptor get activeModel => catalog.activeModel;

  /// Returns a copy with updated background swap fields.
  AdaptiveModelViewState copyWith({
    ModelCatalogState? catalog,
    String? switchingToModelId,
    bool clearSwitching = false,
    String? statusMessage,
    bool clearMessage = false,
  }) {
    return AdaptiveModelViewState(
      catalog: catalog ?? this.catalog,
      switchingToModelId: clearSwitching
          ? null
          : (switchingToModelId ?? this.switchingToModelId),
      statusMessage: clearMessage
          ? null
          : (statusMessage ?? this.statusMessage),
    );
  }
}

/// Provides [ModelCatalogRepository].
final modelCatalogRepositoryProvider = Provider<ModelCatalogRepository>(
  (Ref ref) => LocalModelCatalogRepository(),
);

/// Provides [PrototypeBankRepository].
final prototypeBankRepositoryProvider = Provider<PrototypeBankRepository>(
  (Ref ref) => LocalPrototypeBankRepository(),
);

/// Manages model switching, `.zip` package import, and URL downloads (`Phase 7.4`).
class AdaptiveModelController extends AsyncNotifier<AdaptiveModelViewState> {
  @override
  Future<AdaptiveModelViewState> build() async {
    final ModelCatalogRepository repo = ref.read(
      modelCatalogRepositoryProvider,
    );
    final Result<ModelCatalogState, Failure> res = await repo.loadCatalog();
    return res.when(
      success: (ModelCatalogState catalog) =>
          AdaptiveModelViewState(catalog: catalog),
      failure: (Failure failure) => throw StateError(failure.message),
    );
  }

  /// Switches to [modelId] while keeping the current model active until ready.
  Future<String?> switchModel(String modelId) async {
    final AdaptiveModelViewState? prev = state.asData?.value;
    if (prev == null) return 'Daftar model belum siap.';
    if (prev.activeModel.modelId == modelId) return null;

    state = AsyncValue<AdaptiveModelViewState>.data(
      prev.copyWith(switchingToModelId: modelId, clearMessage: true),
    );

    final ModelCatalogRepository repo = ref.read(
      modelCatalogRepositoryProvider,
    );
    final Result<ModelCatalogState, Failure> res = await repo.switchActiveModel(
      modelId,
    );
    return res.when(
      success: (ModelCatalogState updated) async {
        await ref
            .read(prototypeBankControllerProvider.notifier)
            .onModelSwitched(updated.activeModel);
        state = AsyncValue<AdaptiveModelViewState>.data(
          AdaptiveModelViewState(catalog: updated),
        );
        return null;
      },
      failure: (Failure failure) {
        state = AsyncValue<AdaptiveModelViewState>.data(
          prev.copyWith(clearSwitching: true, statusMessage: failure.message),
        );
        return failure.message;
      },
    );
  }

  /// Imports and validates a `.zip` model package.
  Future<String?> importModelZip(
    Uint8List zipBytes, {
    ModelTrialRunner? trialRunner,
  }) async {
    final AdaptiveModelViewState? prev = state.asData?.value;
    if (prev != null) {
      state = AsyncValue<AdaptiveModelViewState>.data(
        prev.copyWith(switchingToModelId: 'importing', clearMessage: true),
      );
    }

    final Result<ModelCatalogState, Failure> res = await ref
        .read(modelCatalogRepositoryProvider)
        .importModelZip(zipBytes, trialRunner: trialRunner);

    return res.when(
      success: (ModelCatalogState updated) {
        state = AsyncValue<AdaptiveModelViewState>.data(
          AdaptiveModelViewState(catalog: updated),
        );
        return null;
      },
      failure: (Failure failure) {
        if (prev != null) {
          state = AsyncValue<AdaptiveModelViewState>.data(
            prev.copyWith(clearSwitching: true, statusMessage: failure.message),
          );
        }
        return failure.message;
      },
    );
  }

  /// Downloads and validates a `.zip` model package from [url].
  Future<String?> downloadFromUrl(
    Uri url, {
    ModelTrialRunner? trialRunner,
  }) async {
    final AdaptiveModelViewState? prev = state.asData?.value;
    if (prev != null) {
      state = AsyncValue<AdaptiveModelViewState>.data(
        prev.copyWith(switchingToModelId: 'downloading', clearMessage: true),
      );
    }

    final Result<ModelCatalogState, Failure> res = await ref
        .read(modelCatalogRepositoryProvider)
        .downloadModelFromUrl(url, trialRunner: trialRunner);

    return res.when(
      success: (ModelCatalogState updated) {
        state = AsyncValue<AdaptiveModelViewState>.data(
          AdaptiveModelViewState(catalog: updated),
        );
        return null;
      },
      failure: (Failure failure) {
        if (prev != null) {
          state = AsyncValue<AdaptiveModelViewState>.data(
            prev.copyWith(clearSwitching: true, statusMessage: failure.message),
          );
        }
        return failure.message;
      },
    );
  }
}

/// Manages the versioned user prototype bank (`Phase 7.4`).
class PrototypeBankController extends AsyncNotifier<PrototypeBank> {
  @override
  Future<PrototypeBank> build() async {
    final AdaptiveModelViewState? modelState = ref
        .read(adaptiveModelControllerProvider)
        .asData
        ?.value;
    final String modelId = modelState?.activeModel.modelId ?? 'yolo26n-e4';
    final String modelVersion = modelState?.activeModel.version ?? '1.0.0';

    final Result<PrototypeBank, Failure> res = await ref
        .read(prototypeBankRepositoryProvider)
        .loadBank(defaultModelId: modelId, defaultModelVersion: modelVersion);
    return res.when(
      success: (PrototypeBank bank) => bank,
      failure: (Failure failure) => throw StateError(failure.message),
    );
  }

  /// Adds a new custom class from 3–10 photo samples without altering other classes.
  Future<String?> addCustomClass({
    required String displayName,
    required List<CustomClassSampleInput> samples,
  }) async {
    final String trimmed = displayName.trim();
    if (trimmed.isEmpty) {
      return 'Nama kelas wajib diisi.';
    }
    if (samples.length < 3 || samples.length > 10) {
      return 'Siapkan antara 3 sampai 10 foto contoh.';
    }

    final PrototypeBank current =
        state.asData?.value ??
        const PrototypeBank(modelId: 'yolo26n-e4', modelVersion: '1.0.0');
    final PrototypeBankRepository repo = ref.read(
      prototypeBankRepositoryProvider,
    );
    final String slug = _buildClassSlug(trimmed, current.entries.keys);

    final List<List<double>> embeddings = <List<double>>[];
    final List<PrototypeCrop> crops = <PrototypeCrop>[];

    for (int i = 0; i < samples.length; i++) {
      final CustomClassSampleInput sample = samples[i];
      final Result<String, Failure> saved = await repo.saveCropBytes(
        slug,
        i,
        sample.imageBytes,
      );
      if (saved is Err<String, Failure>) {
        return saved.failure.message;
      }
      final String path = (saved as Success<String, Failure>).value;
      crops.add(
        PrototypeCrop(
          imagePath: path,
          x1: sample.x1,
          y1: sample.y1,
          x2: sample.x2,
          y2: sample.y2,
        ),
      );
      embeddings.add(
        sample.embedding ??
            PrototypeMath.computeDeterministicCropEmbedding(
              sample.imageBytes,
              x1: sample.x1,
              y1: sample.y1,
              x2: sample.x2,
              y2: sample.y2,
            ),
      );
    }

    final PrototypeBank updated = current.addClass(
      classId: slug,
      displayName: trimmed,
      embeddings: embeddings,
      crops: crops,
    );
    return _persist(updated);
  }

  /// Renames an existing custom class in the bank.
  Future<String?> renameClass(String classId, String newDisplayName) async {
    final PrototypeBank? current = state.asData?.value;
    if (current == null) return 'Bank prototype belum siap.';
    if (newDisplayName.trim().isEmpty) return 'Nama kelas tidak boleh kosong.';
    final PrototypeBank updated = current.renameClass(classId, newDisplayName);
    return _persist(updated);
  }

  /// Removes a custom class from the bank.
  Future<String?> removeClass(String classId) async {
    final PrototypeBank? current = state.asData?.value;
    if (current == null) return 'Bank prototype belum siap.';
    final PrototypeBank updated = current.removeClass(classId);
    return _persist(updated);
  }

  /// Recomputes stored crop embeddings when switching to [nextModel].
  Future<void> onModelSwitched(ModelDescriptor nextModel) async {
    final PrototypeBank current = state.asData?.value ?? await future;
    final PrototypeBankRepository repo = ref.read(
      prototypeBankRepositoryProvider,
    );

    final PrototypeBank updated = await current.switchModel(
      newModelId: nextModel.modelId,
      newModelVersion: nextModel.version,
      recomputer: (PrototypeCrop crop) async {
        final Result<Uint8List, Failure> bytesRes = await repo.readCropBytes(
          crop.imagePath,
        );
        return bytesRes.when(
          success: (Uint8List bytes) =>
              PrototypeMath.computeDeterministicCropEmbedding(
                bytes,
                x1: crop.x1,
                y1: crop.y1,
                x2: crop.x2,
                y2: crop.y2,
              ),
          failure: (_) => null,
        );
      },
    );
    await _persist(updated);
  }

  /// Serializes the active prototype bank to JSON for sharing/export.
  Future<Result<String, Failure>> exportJson() async {
    final PrototypeBank bank = state.asData?.value ?? await future;
    return ref.read(prototypeBankRepositoryProvider).exportBankJson(bank);
  }

  /// Imports and replaces the active prototype bank from JSON text.
  Future<String?> importJson(String rawJson) async {
    final PrototypeBankRepository repo = ref.read(
      prototypeBankRepositoryProvider,
    );
    final Result<PrototypeBank, Failure> imported = await repo.importBankJson(
      rawJson,
    );
    return imported.when(
      success: (PrototypeBank bank) => _persist(bank),
      failure: (Failure failure) async => failure.message,
    );
  }

  Future<String?> _persist(PrototypeBank bank) async {
    final Result<void, Failure> saved = await ref
        .read(prototypeBankRepositoryProvider)
        .saveBank(bank);
    return saved.when(
      success: (_) {
        state = AsyncValue<PrototypeBank>.data(bank);
        return null;
      },
      failure: (Failure failure) => failure.message,
    );
  }

  static String _buildClassSlug(String name, Iterable<String> existingKeys) {
    final String base = name
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
        .replaceAll(RegExp(r'^_+|_+$'), '');
    final String prefix = base.isEmpty ? 'kelas_baru' : base;
    String candidate = prefix;
    int suffix = 2;
    final Set<String> used = existingKeys.toSet();
    while (used.contains(candidate)) {
      candidate = '${prefix}_$suffix';
      suffix++;
    }
    return candidate;
  }
}

/// Provider for [AdaptiveModelController].
final adaptiveModelControllerProvider =
    AsyncNotifierProvider<AdaptiveModelController, AdaptiveModelViewState>(
      AdaptiveModelController.new,
    );

/// Provider for [PrototypeBankController].
final prototypeBankControllerProvider =
    AsyncNotifierProvider<PrototypeBankController, PrototypeBank>(
      PrototypeBankController.new,
    );
