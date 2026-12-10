import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:tomasick/features/adaptive_models/domain/prototype_bank.dart';
import 'package:tomasick/features/adaptive_models/domain/prototype_entry.dart';
import 'package:tomasick/features/adaptive_models/domain/prototype_math.dart';
import 'package:tomasick/features/adaptive_models/domain/sha256_util.dart';

void main() {
  group('SHA-256 pure Dart utility', () {
    test('matches standard NIST SHA-256 vectors', () {
      expect(
        sha256Hex(Uint8List(0)),
        'e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855',
      );
      expect(
        sha256Hex(Uint8List.fromList(utf8.encode('abc'))),
        'ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad',
      );
    });
  });

  group('PrototypeMath & PrototypeBank (Phase 7.4)', () {
    test(
      'l2Normalize, cosineSimilarity, and meanEmbedding behave accurately',
      () {
        final List<double> normed = PrototypeMath.l2Normalize(<double>[
          3.0,
          4.0,
        ]);
        expect(normed[0], closeTo(0.6, 1e-6));
        expect(normed[1], closeTo(0.8, 1e-6));

        expect(
          PrototypeMath.cosineSimilarity(
            <double>[1.0, 0.0],
            <double>[0.0, 1.0],
          ),
          closeTo(0.0, 1e-6),
        );
        expect(
          PrototypeMath.cosineSimilarity(
            <double>[2.0, 0.0],
            <double>[5.0, 0.0],
          ),
          closeTo(1.0, 1e-6),
        );

        final List<double> mean = PrototypeMath.meanEmbedding(<List<double>>[
          <double>[1.0, 0.0],
          <double>[0.0, 1.0],
        ]);
        expect(mean[0], closeTo(0.707106, 1e-5));
        expect(mean[1], closeTo(0.707106, 1e-5));
      },
    );

    test(
      'addClass preserves other classes and classify detects unknown below tau',
      () {
        PrototypeBank bank = const PrototypeBank(
          modelId: 'ghostnet100-e6',
          modelVersion: '1.0.0',
          unknownThreshold: 0.70,
        );

        bank = bank.addClass(
          classId: 'bercak_abu',
          displayName: 'Bercak Abu',
          embeddings: <List<double>>[
            <double>[1.0, 0.0, 0.0],
            <double>[1.0, 0.0, 0.0],
          ],
          crops: const <PrototypeCrop>[
            PrototypeCrop(
              imagePath: '/tmp/crop1.jpg',
              x1: 0.1,
              y1: 0.1,
              x2: 0.9,
              y2: 0.9,
            ),
          ],
        );
        final List<double> firstProto = List<double>.from(
          bank.entries['bercak_abu']!.prototype,
        );

        bank = bank.addClass(
          classId: 'kuning_baru',
          displayName: 'Kuning Baru',
          embeddings: <List<double>>[
            <double>[0.0, 1.0, 0.0],
          ],
        );

        expect(bank.entries['bercak_abu']!.prototype, equals(firstProto));

        final PrototypeClassification hit = bank.classify(<double>[
          0.98,
          0.02,
          0.0,
        ]);
        expect(hit.isUnknown, isFalse);
        expect(hit.matchedClassId, 'bercak_abu');

        final PrototypeClassification unknown = bank.classify(<double>[
          0.0,
          0.0,
          1.0,
        ]);
        expect(unknown.isUnknown, isTrue);
        expect(unknown.similarity, lessThan(0.70));
      },
    );

    test(
      'switchModel recomputes crop classes and flags missing-crop classes',
      () async {
        PrototypeBank bank = const PrototypeBank(
          modelId: 'ghostnet100-e6',
          modelVersion: '1.0.0',
        );
        bank = bank
            .addClass(
              classId: 'dengan_crop',
              displayName: 'Dengan Crop',
              embeddings: <List<double>>[
                <double>[1.0, 0.0],
              ],
              crops: const <PrototypeCrop>[
                PrototypeCrop(
                  imagePath: '/tmp/c.jpg',
                  x1: 0.2,
                  y1: 0.2,
                  x2: 0.8,
                  y2: 0.8,
                ),
              ],
            )
            .addClass(
              classId: 'tanpa_crop',
              displayName: 'Tanpa Crop',
              embeddings: <List<double>>[
                <double>[0.0, 1.0],
              ],
            );

        final PrototypeBank switched = await bank.switchModel(
          newModelId: 'resnet18-e6',
          newModelVersion: '2.0.0',
          recomputer: (_) async => <double>[0.6, 0.8],
        );

        expect(switched.modelId, 'resnet18-e6');
        expect(switched.modelVersion, '2.0.0');
        expect(switched.entries['dengan_crop']!.needsRecapture, isFalse);
        expect(
          switched.entries['dengan_crop']!.prototype[0],
          closeTo(0.6, 1e-6),
        );
        expect(switched.entries['tanpa_crop']!.needsRecapture, isTrue);

        final PrototypeBank roundTrip = PrototypeBank.fromJson(
          switched.toJson(),
        );
        expect(roundTrip.modelId, 'resnet18-e6');
        expect(roundTrip.entries['tanpa_crop']!.needsRecapture, isTrue);
      },
    );
  });
}
