import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tomasick/core/errors/failure.dart';
import 'package:tomasick/core/errors/result.dart';
import 'package:tomasick/features/adaptive_models/data/model_package_validator.dart';
import 'package:tomasick/features/adaptive_models/domain/sha256_util.dart';

Uint8List _buildZipBundle({
  required Map<String, dynamic>? manifest,
  Uint8List? modelBytes,
  String modelFileName = 'student.tflite',
}) {
  final Archive archive = Archive();
  if (manifest != null) {
    final List<int> mBytes = utf8.encode(jsonEncode(manifest));
    archive.addFile(ArchiveFile('manifest.json', mBytes.length, mBytes));
  }
  if (modelBytes != null) {
    archive.addFile(ArchiveFile(modelFileName, modelBytes.length, modelBytes));
  }
  return Uint8List.fromList(ZipEncoder().encode(archive));
}

void main() {
  group('ModelPackageValidator (Phase 7.4)', () {
    final Uint8List fakeTflite = Uint8List.fromList(
      List<int>.generate(64, (int i) => i + 1),
    );
    final String validSha = sha256Hex(fakeTflite);

    test('accepts valid zip bundle with matching SHA-256 and passing trial inference', () async {
      final Uint8List zip = _buildZipBundle(
        manifest: <String, dynamic>{
          'model_id': 'ghostnet100-e6',
          'name': 'GhostNet-1.0 Adaptif',
          'version': '1.2.0',
          'runtime': 'litert',
          'input_size': 640,
          'supports_custom_classes': true,
          'model_file': 'student.tflite',
          'checksum_sha256': validSha,
          'base_classes': <String>['healthy', 'early_blight'],
        },
        modelBytes: fakeTflite,
      );

      final Result<ValidatedModelPackage, Failure> res =
          await ModelPackageValidator.validate(
            zip,
            trialRunner: (bytes, manifest) async =>
                bytes.length == fakeTflite.length && manifest.inputSize == 640,
          );

      expect(res.isSuccess, isTrue);
      final ValidatedModelPackage pkg =
          (res as Success<ValidatedModelPackage, Failure>).value;
      expect(pkg.manifest.modelId, 'ghostnet100-e6');
      expect(pkg.modelBytes.length, fakeTflite.length);
    });

    test('rejects bundle with mismatched SHA-256 checksum', () async {
      final Uint8List zip = _buildZipBundle(
        manifest: <String, dynamic>{
          'model_id': 'ghostnet100-e6',
          'name': 'GhostNet-1.0',
          'version': '1.0.0',
          'runtime': 'litert',
          'input_size': 640,
          'model_file': 'student.tflite',
          'checksum_sha256': '0' * 64,
        },
        modelBytes: fakeTflite,
      );

      final Result<ValidatedModelPackage, Failure> res =
          await ModelPackageValidator.validate(zip);
      expect(res.isFailure, isTrue);
      final Failure err = (res as Err<ValidatedModelPackage, Failure>).failure;
      expect(err, isA<ModelLoadFailure>());
      expect(err.message, contains('Checksum SHA-256'));
    });

    test('rejects bundle missing manifest.json', () async {
      final Uint8List zip = _buildZipBundle(
        manifest: null,
        modelBytes: fakeTflite,
      );
      final Result<ValidatedModelPackage, Failure> res =
          await ModelPackageValidator.validate(zip);
      expect(res.isFailure, isTrue);
      final Failure err = (res as Err<ValidatedModelPackage, Failure>).failure;
      expect(err.message, contains('manifest.json'));
    });

    test('rejects bundle when trial inference returns false', () async {
      final Uint8List zip = _buildZipBundle(
        manifest: <String, dynamic>{
          'model_id': 'ghostnet100-e6',
          'name': 'GhostNet-1.0',
          'version': '1.0.0',
          'runtime': 'litert',
          'input_size': 640,
          'model_file': 'student.tflite',
          'checksum_sha256': validSha,
        },
        modelBytes: fakeTflite,
      );
      final Result<ValidatedModelPackage, Failure> res =
          await ModelPackageValidator.validate(
            zip,
            trialRunner: (_, _) async => false,
          );
      expect(res.isFailure, isTrue);
      final Failure err = (res as Err<ValidatedModelPackage, Failure>).failure;
      expect(err.message, contains('uji inferensi percobaan'));
    });
  });
}
