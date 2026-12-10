import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';

import '../../../core/errors/failure.dart';
import '../../../core/errors/result.dart';
import '../domain/adaptive_model_repository.dart';
import '../domain/model_descriptor.dart';
import '../domain/sha256_util.dart';

/// Validated binary payload and metadata extracted from a `.zip` model bundle.
class ValidatedModelPackage {
  /// Creates a [ValidatedModelPackage].
  const ValidatedModelPackage({
    required this.manifest,
    required this.modelBytes,
  });

  /// Validated manifest metadata.
  final ModelPackageManifest manifest;

  /// Verified `.tflite` model payload matching [ModelPackageManifest.checksumSha256].
  final Uint8List modelBytes;
}

/// Validates imported `.zip` model bundles (`manifest.json`, SHA-256, and trial pass).
abstract final class ModelPackageValidator {
  /// Default sanity check verifying non-empty `.tflite` payload and input dimension.
  static Future<bool> defaultTrialRunner(
    Uint8List modelBytes,
    ModelPackageManifest manifest,
  ) async {
    return modelBytes.length >= 16 && manifest.inputSize >= 64;
  }

  /// Validates [zipBytes] before installation (`Phase 7.4`).
  static Future<Result<ValidatedModelPackage, Failure>> validate(
    Uint8List zipBytes, {
    ModelTrialRunner? trialRunner,
  }) async {
    if (zipBytes.isEmpty) {
      return const Err<ValidatedModelPackage, Failure>(
        ModelLoadFailure('Paket model ZIP kosong.'),
      );
    }

    final Archive archive;
    try {
      archive = ZipDecoder().decodeBytes(zipBytes);
    } catch (error) {
      return Err<ValidatedModelPackage, Failure>(
        ModelLoadFailure('Berkas ZIP paket model tidak dapat dibuka.', error),
      );
    }

    ArchiveFile? manifestFile;
    for (final ArchiveFile file in archive.files) {
      if (!file.isFile) continue;
      final String normalized = file.name.replaceAll('\\', '/');
      if (normalized == 'manifest.json' ||
          normalized.endsWith('/manifest.json')) {
        manifestFile = file;
        break;
      }
    }

    if (manifestFile == null) {
      return const Err<ValidatedModelPackage, Failure>(
        ModelLoadFailure('Berkas manifest.json tidak ditemukan di dalam ZIP.'),
      );
    }

    final ModelPackageManifest manifest;
    try {
      final Uint8List rawManifest = _readArchiveBytes(manifestFile);
      final Map<String, dynamic> decoded =
          jsonDecode(utf8.decode(rawManifest)) as Map<String, dynamic>;
      manifest = ModelPackageManifest.fromJson(decoded);
    } catch (error) {
      return Err<ValidatedModelPackage, Failure>(
        ModelLoadFailure('Format manifest.json tidak valid.', error),
      );
    }

    if (manifest.runtime != 'litert') {
      return Err<ValidatedModelPackage, Failure>(
        ModelLoadFailure(
          'Runtime "${manifest.runtime}" tidak didukung; wajib "litert".',
        ),
      );
    }

    final String manifestPrefix = _parentPrefix(manifestFile.name);
    final String expectedPath = '$manifestPrefix${manifest.modelFile}';
    ArchiveFile? modelEntry;
    for (final ArchiveFile file in archive.files) {
      if (!file.isFile) continue;
      final String normalized = file.name.replaceAll('\\', '/');
      if (normalized == expectedPath ||
          normalized == manifest.modelFile ||
          normalized.endsWith('/${manifest.modelFile}')) {
        modelEntry = file;
        break;
      }
    }

    if (modelEntry == null) {
      return Err<ValidatedModelPackage, Failure>(
        ModelLoadFailure(
          'File model "${manifest.modelFile}" tidak ditemukan di dalam ZIP.',
        ),
      );
    }

    final Uint8List modelBytes = _readArchiveBytes(modelEntry);
    if (modelBytes.isEmpty) {
      return const Err<ValidatedModelPackage, Failure>(
        ModelLoadFailure('Berkas model di dalam ZIP kosong.'),
      );
    }

    final String actualSha = sha256Hex(modelBytes);
    if (actualSha != manifest.checksumSha256) {
      return Err<ValidatedModelPackage, Failure>(
        ModelLoadFailure(
          'Checksum SHA-256 model tidak cocok (diharapkan ${manifest.checksumSha256}, terbaca $actualSha).',
        ),
      );
    }

    final ModelTrialRunner runner = trialRunner ?? defaultTrialRunner;
    bool trialOk = false;
    try {
      trialOk = await runner(modelBytes, manifest);
    } catch (error) {
      return Err<ValidatedModelPackage, Failure>(
        ModelLoadFailure('Uji inferensi percobaan model gagal.', error),
      );
    }
    if (!trialOk) {
      return const Err<ValidatedModelPackage, Failure>(
        ModelLoadFailure('Model gagal melewati uji inferensi percobaan.'),
      );
    }

    return Success<ValidatedModelPackage, Failure>(
      ValidatedModelPackage(manifest: manifest, modelBytes: modelBytes),
    );
  }

  static Uint8List _readArchiveBytes(ArchiveFile file) {
    final dynamic content = file.content;
    if (content is Uint8List) return content;
    if (content is List<int>) return Uint8List.fromList(content);
    return Uint8List(0);
  }

  static String _parentPrefix(String name) {
    final String normalized = name.replaceAll('\\', '/');
    final int idx = normalized.lastIndexOf('/');
    return idx < 0 ? '' : normalized.substring(0, idx + 1);
  }
}
