import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/errors/failure.dart';
import '../../../core/errors/result.dart';
import '../domain/adaptive_model_repository.dart';
import '../domain/model_descriptor.dart';
import 'model_package_validator.dart';

/// Local storage implementation of [ModelCatalogRepository] (`Phase 7.4`).
class LocalModelCatalogRepository implements ModelCatalogRepository {
  /// Creates a [LocalModelCatalogRepository].
  LocalModelCatalogRepository({
    AssetBundle? bundle,
    Future<Directory> Function()? documentsDirProvider,
    Future<SharedPreferences> Function()? prefsProvider,
    http.Client? httpClient,
  }) : _bundle = bundle ?? rootBundle,
       _docsDirProvider =
           documentsDirProvider ?? getApplicationDocumentsDirectory,
       _prefsProvider = prefsProvider ?? SharedPreferences.getInstance,
       _httpClient = httpClient ?? http.Client();

  /// Asset path containing the bundled default model catalog.
  static const String defaultCatalogAsset = 'assets/config/models.json';
  static const String _activeModelPrefKey = 'adaptive_active_model_id';

  final AssetBundle _bundle;
  final Future<Directory> Function() _docsDirProvider;
  final Future<SharedPreferences> Function() _prefsProvider;
  final http.Client _httpClient;

  ModelCatalogState? _memoryFallback;

  @override
  Future<Result<ModelCatalogState, Failure>> loadCatalog() async {
    try {
      final List<ModelDescriptor> bundled = await _readBundledModels();
      final Directory? docsDir = await _tryGetDocsDir();
      final SharedPreferences? prefs = await _tryGetPrefs();

      if (docsDir == null) {
        _memoryFallback ??= ModelCatalogState(
          activeModelId: bundled.first.modelId,
          models: bundled,
        );
        return Success<ModelCatalogState, Failure>(_memoryFallback!);
      }

      final Directory modelsRoot = Directory('${docsDir.path}/models');
      await modelsRoot.create(recursive: true);
      final File catalogFile = File('${modelsRoot.path}/models.json');

      List<ModelDescriptor> catalogModels = bundled;
      if (await catalogFile.exists()) {
        final String raw = await catalogFile.readAsString();
        final Map<String, dynamic> parsed =
            jsonDecode(raw) as Map<String, dynamic>;
        final List<ModelDescriptor> stored = _parseModelList(parsed);
        if (stored.isNotEmpty) {
          catalogModels = _mergeBundledDefaults(stored, bundled);
        }
      }

      final List<ModelDescriptor> materialized = <ModelDescriptor>[];
      for (final ModelDescriptor model in catalogModels) {
        materialized.add(await _ensureBundledBinaryCopied(model, modelsRoot));
      }

      final String activeId = _resolveActiveId(
        materialized,
        prefs?.getString(_activeModelPrefKey),
      );
      final ModelCatalogState state = ModelCatalogState(
        activeModelId: activeId,
        models: materialized,
      );
      await _persistCatalog(catalogFile, prefs, state);
      return Success<ModelCatalogState, Failure>(state);
    } catch (error) {
      return Err<ModelCatalogState, Failure>(
        ModelLoadFailure('Gagal memuat daftar model lokal.', error),
      );
    }
  }

  @override
  Future<Result<ModelCatalogState, Failure>> switchActiveModel(
    String modelId,
  ) async {
    final Result<ModelCatalogState, Failure> currentRes = await loadCatalog();
    if (currentRes is Err<ModelCatalogState, Failure>) {
      return currentRes;
    }
    final ModelCatalogState current =
        (currentRes as Success<ModelCatalogState, Failure>).value;

    final int idx = current.models.indexWhere(
      (ModelDescriptor m) => m.modelId == modelId,
    );
    if (idx < 0) {
      return Err<ModelCatalogState, Failure>(
        ModelLoadFailure('Model "$modelId" tidak terdaftar.'),
      );
    }

    final ModelDescriptor target = current.models[idx];
    if (!target.installed) {
      return Err<ModelCatalogState, Failure>(
        ModelLoadFailure(
          'Model "${target.name}" belum tersedia di perangkat. Import atau unduh terlebih dahulu.',
        ),
      );
    }

    final Directory? docsDir = await _tryGetDocsDir();
    final SharedPreferences? prefs = await _tryGetPrefs();
    if (docsDir != null && target.localPath != null) {
      final File binFile = File(target.localPath!);
      if (!await binFile.exists() || await binFile.length() == 0) {
        return Err<ModelCatalogState, Failure>(
          ModelLoadFailure('Berkas model "${target.name}" hilang atau rusak.'),
        );
      }
    }

    final ModelCatalogState next = ModelCatalogState(
      activeModelId: target.modelId,
      models: current.models,
    );
    if (docsDir == null) {
      _memoryFallback = next;
      return Success<ModelCatalogState, Failure>(next);
    }

    final File catalogFile = File('${docsDir.path}/models/models.json');
    await _persistCatalog(catalogFile, prefs, next);
    return Success<ModelCatalogState, Failure>(next);
  }

  @override
  Future<Result<ModelCatalogState, Failure>> importModelZip(
    Uint8List zipBytes, {
    ModelTrialRunner? trialRunner,
  }) async {
    final Result<ValidatedModelPackage, Failure> validatedRes =
        await ModelPackageValidator.validate(
          zipBytes,
          trialRunner: trialRunner,
        );
    if (validatedRes is Err<ValidatedModelPackage, Failure>) {
      return Err<ModelCatalogState, Failure>(validatedRes.failure);
    }

    final ValidatedModelPackage pkg =
        (validatedRes as Success<ValidatedModelPackage, Failure>).value;
    final Result<ModelCatalogState, Failure> catalogRes = await loadCatalog();
    if (catalogRes is Err<ModelCatalogState, Failure>) {
      return catalogRes;
    }
    final ModelCatalogState current =
        (catalogRes as Success<ModelCatalogState, Failure>).value;

    try {
      final Directory? docsDir = await _tryGetDocsDir();
      final SharedPreferences? prefs = await _tryGetPrefs();
      String installedPath =
          'memory://models/${pkg.manifest.modelId}/model.tflite';

      if (docsDir != null) {
        final Directory modelDir = Directory(
          '${docsDir.path}/models/${pkg.manifest.modelId}',
        );
        await modelDir.create(recursive: true);
        final File outFile = File('${modelDir.path}/model.tflite');
        await outFile.writeAsBytes(pkg.modelBytes, flush: true);
        installedPath = outFile.path;
      }

      final ModelDescriptor updatedEntry = pkg.manifest.toDescriptor(
        localPath: installedPath,
      );
      final List<ModelDescriptor> nextList = List<ModelDescriptor>.from(
        current.models,
      );
      final int existingIdx = nextList.indexWhere(
        (ModelDescriptor m) => m.modelId == updatedEntry.modelId,
      );
      if (existingIdx >= 0) {
        nextList[existingIdx] = updatedEntry;
      } else {
        nextList.add(updatedEntry);
      }

      final ModelCatalogState nextState = ModelCatalogState(
        activeModelId: current.activeModelId,
        models: nextList,
      );
      if (docsDir == null) {
        _memoryFallback = nextState;
      } else {
        await _persistCatalog(
          File('${docsDir.path}/models/models.json'),
          prefs,
          nextState,
        );
      }
      return Success<ModelCatalogState, Failure>(nextState);
    } catch (error) {
      return Err<ModelCatalogState, Failure>(
        StorageFailure('Gagal menyimpan model ke penyimpanan lokal.', error),
      );
    }
  }

  @override
  Future<Result<ModelCatalogState, Failure>> downloadModelFromUrl(
    Uri url, {
    ModelTrialRunner? trialRunner,
  }) async {
    if (!url.hasScheme || (url.scheme != 'https' && url.scheme != 'http')) {
      return const Err<ModelCatalogState, Failure>(
        ModelLoadFailure('URL harus memakai protokol http atau https.'),
      );
    }
    try {
      final http.Response response = await _httpClient
          .get(url)
          .timeout(const Duration(seconds: 45));
      if (response.statusCode != 200) {
        return Err<ModelCatalogState, Failure>(
          ModelLoadFailure(
            'Unduhan model gagal (HTTP ${response.statusCode}).',
          ),
        );
      }
      return await importModelZip(response.bodyBytes, trialRunner: trialRunner);
    } catch (error) {
      return Err<ModelCatalogState, Failure>(
        ModelLoadFailure(
          'Unduhan paket model gagal. Periksa koneksi internet Anda.',
          error,
        ),
      );
    }
  }

  Future<List<ModelDescriptor>> _readBundledModels() async {
    final String raw = await _bundle.loadString(defaultCatalogAsset);
    final Map<String, dynamic> jsonMap =
        jsonDecode(raw) as Map<String, dynamic>;
    final List<ModelDescriptor> models = _parseModelList(jsonMap);
    if (models.isEmpty) {
      throw const FormatException('assets/config/models.json kosong.');
    }
    return models;
  }

  List<ModelDescriptor> _parseModelList(Map<String, dynamic> map) {
    final List<dynamic> list =
        (map['models'] as List<dynamic>?) ?? const <dynamic>[];
    return list
        .map((dynamic e) => ModelDescriptor.fromJson(e as Map<String, dynamic>))
        .toList(growable: false);
  }

  List<ModelDescriptor> _mergeBundledDefaults(
    List<ModelDescriptor> stored,
    List<ModelDescriptor> bundled,
  ) {
    final Map<String, ModelDescriptor> byId = <String, ModelDescriptor>{
      for (final ModelDescriptor m in stored) m.modelId: m,
    };
    for (final ModelDescriptor def in bundled) {
      byId.putIfAbsent(def.modelId, () => def);
    }
    return byId.values.toList(growable: false);
  }

  Future<ModelDescriptor> _ensureBundledBinaryCopied(
    ModelDescriptor model,
    Directory modelsRoot,
  ) async {
    final String? assetPath = model.bundledAsset;
    if (assetPath == null || assetPath.isEmpty) {
      return model;
    }
    final Directory modelDir = Directory('${modelsRoot.path}/${model.modelId}');
    await modelDir.create(recursive: true);
    final File dest = File('${modelDir.path}/model.tflite');
    if (!await dest.exists() || await dest.length() == 0) {
      final ByteData data = await _bundle.load(assetPath);
      await dest.writeAsBytes(
        data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
        flush: true,
      );
    }
    return model.copyWith(localPath: dest.path, installed: true);
  }

  String _resolveActiveId(List<ModelDescriptor> models, String? candidate) {
    if (candidate != null &&
        models.any(
          (ModelDescriptor m) => m.modelId == candidate && m.installed,
        )) {
      return candidate;
    }
    final ModelDescriptor? firstInstalled = models
        .cast<ModelDescriptor?>()
        .firstWhere((ModelDescriptor? m) => m!.installed, orElse: () => null);
    return firstInstalled?.modelId ?? models.first.modelId;
  }

  Future<void> _persistCatalog(
    File catalogFile,
    SharedPreferences? prefs,
    ModelCatalogState state,
  ) async {
    final String payload = const JsonEncoder.withIndent('  ').convert(
      <String, dynamic>{
        'active_model_id': state.activeModelId,
        'models': state.models.map((ModelDescriptor m) => m.toJson()).toList(),
      },
    );
    await catalogFile.writeAsString(payload, flush: true);
    await prefs?.setString(_activeModelPrefKey, state.activeModelId);
  }

  Future<Directory?> _tryGetDocsDir() async {
    try {
      return await _docsDirProvider();
    } on MissingPluginException {
      return null;
    } on UnimplementedError {
      return null;
    }
  }

  Future<SharedPreferences?> _tryGetPrefs() async {
    try {
      return await _prefsProvider();
    } on MissingPluginException {
      return null;
    } on UnimplementedError {
      return null;
    }
  }
}
