import 'dart:typed_data';

import '../../../core/errors/failure.dart';
import '../../../core/errors/result.dart';
import 'model_descriptor.dart';
import 'prototype_bank.dart';

/// Callback verifying a candidate `.tflite` file can execute one trial pass.
typedef ModelTrialRunner = Future<bool> Function(
  Uint8List modelBytes,
  ModelPackageManifest manifest,
);

/// Current catalog state loaded from local `models.json`.
class ModelCatalogState {
  /// Creates a [ModelCatalogState].
  const ModelCatalogState({required this.activeModelId, required this.models});

  /// Identifier of the currently active detector model.
  final String activeModelId;

  /// All registered models (bundled defaults plus imported models).
  final List<ModelDescriptor> models;

  /// Active [ModelDescriptor] resolved from [models].
  ModelDescriptor get activeModel => models.firstWhere(
    (ModelDescriptor m) => m.modelId == activeModelId,
    orElse: () => models.first,
  );
}

/// Manages bundled and imported detection models (`Phase 7.4`).
abstract class ModelCatalogRepository {
  /// Ensures bundled models are copied to app storage and loads `models.json`.
  Future<Result<ModelCatalogState, Failure>> loadCatalog();

  /// Switches the active model safely after verifying binary availability.
  Future<Result<ModelCatalogState, Failure>> switchActiveModel(String modelId);

  /// Validates and installs a `.zip` model package from raw bytes.
  Future<Result<ModelCatalogState, Failure>> importModelZip(
    Uint8List zipBytes, {
    ModelTrialRunner? trialRunner,
  });

  /// Downloads a `.zip` model package from [url], validates, and installs it.
  Future<Result<ModelCatalogState, Failure>> downloadModelFromUrl(
    Uri url, {
    ModelTrialRunner? trialRunner,
  });
}

/// Manages persistent versioned custom class prototypes (`Phase 7.4`).
abstract class PrototypeBankRepository {
  /// Loads the local prototype bank from storage (or initializes empty).
  Future<Result<PrototypeBank, Failure>> loadBank({
    required String defaultModelId,
    required String defaultModelVersion,
  });

  /// Persists the updated [bank].
  Future<Result<void, Failure>> saveBank(PrototypeBank bank);

  /// Saves a cropped leaf image on disk and returns its local file path.
  Future<Result<String, Failure>> saveCropBytes(
    String classId,
    int index,
    Uint8List imageBytes,
  );

  /// Reads raw bytes of a saved crop image for prototype recomputation.
  Future<Result<Uint8List, Failure>> readCropBytes(String imagePath);

  /// Exports the prototype bank to a shareable JSON string.
  Future<Result<String, Failure>> exportBankJson(PrototypeBank bank);

  /// Imports and validates a JSON-encoded prototype bank string.
  Future<Result<PrototypeBank, Failure>> importBankJson(String rawJson);
}
