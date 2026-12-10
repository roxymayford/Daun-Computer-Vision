import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';

import '../../../core/errors/failure.dart';
import '../../../core/errors/result.dart';
import '../domain/adaptive_model_repository.dart';
import '../domain/prototype_bank.dart';

/// Local JSON + crop-file implementation of [PrototypeBankRepository].
class LocalPrototypeBankRepository implements PrototypeBankRepository {
  /// Creates a [LocalPrototypeBankRepository].
  LocalPrototypeBankRepository({
    Future<Directory> Function()? documentsDirProvider,
  }) : _docsDirProvider =
           documentsDirProvider ?? getApplicationDocumentsDirectory;

  final Future<Directory> Function() _docsDirProvider;

  PrototypeBank? _memoryBank;
  final Map<String, Uint8List> _memoryCrops = <String, Uint8List>{};

  @override
  Future<Result<PrototypeBank, Failure>> loadBank({
    required String defaultModelId,
    required String defaultModelVersion,
  }) async {
    try {
      final Directory? docsDir = await _tryGetDocsDir();
      if (docsDir == null) {
        _memoryBank ??= PrototypeBank(
          modelId: defaultModelId,
          modelVersion: defaultModelVersion,
        );
        return Success<PrototypeBank, Failure>(_memoryBank!);
      }

      final File bankFile = File(
        '${docsDir.path}/prototypes/prototype_bank.json',
      );
      if (!await bankFile.exists()) {
        return Success<PrototypeBank, Failure>(
          PrototypeBank(
            modelId: defaultModelId,
            modelVersion: defaultModelVersion,
          ),
        );
      }

      final String raw = await bankFile.readAsString();
      final Map<String, dynamic> decoded =
          jsonDecode(raw) as Map<String, dynamic>;
      return Success<PrototypeBank, Failure>(PrototypeBank.fromJson(decoded));
    } catch (error) {
      return Err<PrototypeBank, Failure>(
        StorageFailure('Gagal membaca bank prototype dari perangkat.', error),
      );
    }
  }

  @override
  Future<Result<void, Failure>> saveBank(PrototypeBank bank) async {
    try {
      final Directory? docsDir = await _tryGetDocsDir();
      if (docsDir == null) {
        _memoryBank = bank;
        return const Success<void, Failure>(null);
      }

      final Directory dir = Directory('${docsDir.path}/prototypes');
      await dir.create(recursive: true);
      final File bankFile = File('${dir.path}/prototype_bank.json');
      final String encoded = const JsonEncoder.withIndent('  ')
          .convert(bank.toJson());
      await bankFile.writeAsString(encoded, flush: true);
      return const Success<void, Failure>(null);
    } catch (error) {
      return Err<void, Failure>(
        StorageFailure('Gagal menyimpan bank prototype.', error),
      );
    }
  }

  @override
  Future<Result<String, Failure>> saveCropBytes(
    String classId,
    int index,
    Uint8List imageBytes,
  ) async {
    try {
      final String safeSlug = classId.replaceAll(
        RegExp(r'[^a-zA-Z0-9_-]'),
        '_',
      );
      final int ts = DateTime.now().toUtc().millisecondsSinceEpoch;
      final Directory? docsDir = await _tryGetDocsDir();
      if (docsDir == null) {
        final String key = 'memory://crops/${safeSlug}_${index}_$ts.jpg';
        _memoryCrops[key] = imageBytes;
        return Success<String, Failure>(key);
      }

      final Directory cropsDir = Directory('${docsDir.path}/prototypes/crops');
      await cropsDir.create(recursive: true);
      final File cropFile = File(
        '${cropsDir.path}/${safeSlug}_${index}_$ts.jpg',
      );
      await cropFile.writeAsBytes(imageBytes, flush: true);
      return Success<String, Failure>(cropFile.path);
    } catch (error) {
      return Err<String, Failure>(
        StorageFailure('Gagal menyimpan foto contoh prototype.', error),
      );
    }
  }

  @override
  Future<Result<Uint8List, Failure>> readCropBytes(String imagePath) async {
    try {
      if (imagePath.startsWith('memory://')) {
        final Uint8List? bytes = _memoryCrops[imagePath];
        if (bytes == null) {
          return const Err<Uint8List, Failure>(
            StorageFailure('Berkas contoh memori tidak ditemukan.'),
          );
        }
        return Success<Uint8List, Failure>(bytes);
      }

      final File file = File(imagePath);
      if (!await file.exists()) {
        return Err<Uint8List, Failure>(
          StorageFailure('Foto contoh tidak ditemukan: $imagePath'),
        );
      }
      return Success<Uint8List, Failure>(await file.readAsBytes());
    } catch (error) {
      return Err<Uint8List, Failure>(
        StorageFailure('Gagal membaca foto contoh prototype.', error),
      );
    }
  }

  @override
  Future<Result<String, Failure>> exportBankJson(PrototypeBank bank) async {
    try {
      final String encoded = const JsonEncoder.withIndent('  ')
          .convert(bank.toJson());
      return Success<String, Failure>(encoded);
    } catch (error) {
      return Err<String, Failure>(
        StorageFailure('Gagal mengekspor bank prototype.', error),
      );
    }
  }

  @override
  Future<Result<PrototypeBank, Failure>> importBankJson(String rawJson) async {
    try {
      final Map<String, dynamic> decoded =
          jsonDecode(rawJson) as Map<String, dynamic>;
      final PrototypeBank bank = PrototypeBank.fromJson(decoded);
      if (bank.modelId.isEmpty || bank.modelVersion.isEmpty) {
        return const Err<PrototypeBank, Failure>(
          StorageFailure('JSON bank prototype tidak memiliki versi model.'),
        );
      }
      return Success<PrototypeBank, Failure>(bank);
    } catch (error) {
      return Err<PrototypeBank, Failure>(
        StorageFailure('Format JSON bank prototype tidak valid.', error),
      );
    }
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
}
