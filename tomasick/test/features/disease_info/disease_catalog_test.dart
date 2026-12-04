import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tomasick/core/detection/class_ids.dart';
import 'package:tomasick/core/errors/failure.dart';
import 'package:tomasick/core/errors/result.dart';
import 'package:tomasick/features/disease_info/data/asset_disease_repository.dart';
import 'package:tomasick/features/disease_info/domain/disease_catalog_parser.dart';
import 'package:tomasick/features/disease_info/domain/disease_info.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  // TC-15 / FR-13 / DATA-MODEL §4 & §6
  group('TC-15 Disease catalog & AssetDiseaseRepository', () {
    test('diseases.json matches labels.txt order, has 10 entries with sources, '
        'and avoids em-dashes or en-dashes', () async {
      final String rawJson = await rootBundle.loadString(
        AssetDiseaseRepository.defaultAssetPath,
      );
      final String rawLabels = await rootBundle.loadString(
        'assets/models/labels.txt',
      );

      final List<String> labelIds = rawLabels
          .split('\n')
          .map((String line) => line.trim())
          .where((String line) => line.isNotEmpty)
          .toList(growable: false);

      expect(labelIds, canonicalClassIds);
      expect(rawJson.contains('—'), isFalse);
      expect(rawJson.contains('–'), isFalse);

      final DiseaseCatalog catalog = DiseaseCatalogParser.parse(rawJson);
      expect(catalog.schemaVersion, 1);
      expect(catalog.diseases.length, 10);
      expect(
        catalog.diseases.map((DiseaseInfo d) => d.classId).toList(),
        labelIds,
      );

      for (final DiseaseInfo entry in catalog.diseases) {
        expect(entry.nameId, isNotEmpty);
        expect(entry.nameCommon, isNotEmpty);
        expect(entry.pathogen, isNotEmpty);
        expect(entry.symptoms, isNotEmpty);
        expect(entry.cause, isNotEmpty);
        expect(entry.treatment, isNotEmpty);
        expect(entry.prevention, isNotEmpty);
        expect(entry.seeExpertWhen, isNotEmpty);
        expect(entry.sources, isNotEmpty);
        expect(entry.expertVerified, isFalse);
        if (entry.classId == healthyClassId) {
          expect(entry.severity, DiseaseSeverity.none);
        } else {
          expect(entry.severity, isNot(DiseaseSeverity.none));
        }
      }
    });

    test('rejects unknown schema_version', () {
      const String badJson = '''
      {
        "schema_version": 2,
        "content_version": "2026-12-05",
        "diseases": []
      }
      ''';
      expect(
        () => DiseaseCatalogParser.parse(badJson),
        throwsA(isA<FormatException>()),
      );
    });

    test('AssetDiseaseRepository returns MissingDiseaseEntryFailure for unknown id', () async {
      final AssetDiseaseRepository repo = AssetDiseaseRepository();
      final Result<DiseaseInfo, Failure> result = await repo.getByClassId(
        'not_a_tomato_class',
      );

      expect(result.isFailure, isTrue);
      expect(
        (result as Err<DiseaseInfo, Failure>).failure,
        isA<MissingDiseaseEntryFailure>(),
      );
    });
  });
}
