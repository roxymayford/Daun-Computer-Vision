import 'dart:io';
import 'dart:typed_data';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:tomasick/core/db/app_database.dart';
import 'package:tomasick/core/detection/confidence_tier.dart';
import 'package:tomasick/core/detection/detection.dart';
import 'package:tomasick/core/detection/live_detection.dart';
import 'package:tomasick/core/detection/scan_summary.dart';
import 'package:tomasick/core/errors/failure.dart';
import 'package:tomasick/core/errors/result.dart';
import 'package:tomasick/core/storage/image_store.dart';
import 'package:tomasick/features/history/data/drift_scan_repository.dart';
import 'package:tomasick/features/history/domain/scan_record.dart';
import 'package:tomasick/features/locations/data/drift_location_repository.dart';
import 'package:tomasick/features/locations/domain/location_tag.dart';
import 'package:tomasick/features/result/domain/still_scan_input.dart';

Uint8List _sampleBytes() {
  final img.Image canvas = img.Image(width: 80, height: 80);
  img.fill(canvas, color: img.ColorRgb8(80, 140, 60));
  return Uint8List.fromList(img.encodeJpg(canvas, quality: 80));
}

void main() {
  late Directory tempDir;
  late AppDatabase db;
  late DriftLocationRepository locationRepo;
  late DriftScanRepository scanRepo;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('tomasick_loc_');
    db = AppDatabase.forTesting(NativeDatabase.memory());
    locationRepo = DriftLocationRepository(db: db);
    scanRepo = DriftScanRepository(
      db: db,
      imageStore: ImageStore(baseDirectoryProvider: () async => tempDir),
    );
  });

  tearDown(() async {
    await db.close();
    if (tempDir.existsSync()) {
      tempDir.deleteSync(recursive: true);
    }
  });

  // TC-36 / FR-29
  group('TC-36 DriftLocationRepository', () {
    test('creates, trims, enforces unique & max-length names, renames, and sets scan locationId to null on delete', () async {
      expect((await locationRepo.createLocation('   ')).isFailure, isTrue);
      expect((await locationRepo.createLocation('A' * 41)).isFailure, isTrue);

      final Result<LocationTag, Failure> createdRes = await locationRepo
          .createLocation('  Bedeng A  ');
      expect(createdRes.isSuccess, isTrue);
      final LocationTag bedengA =
          (createdRes as Success<LocationTag, Failure>).value;
      expect(bedengA.name, 'Bedeng A');

      // Case-insensitive uniqueness enforced.
      expect((await locationRepo.createLocation('bedeng a')).isFailure, isTrue);

      final LocationTag pot1 = ((await locationRepo.createLocation(
        'Pot 1',
      )) as Success<LocationTag, Failure>).value;

      final Result<List<LocationTag>, Failure> listRes = await locationRepo
          .getLocations();
      final List<LocationTag> tags =
          (listRes as Success<List<LocationTag>, Failure>).value;
      expect(tags.map((LocationTag t) => t.name).toList(), <String>[
        'Bedeng A',
        'Pot 1',
      ]);

      // Rename validation + success.
      expect(
        (await locationRepo.renameLocation(pot1.id, 'BEDENG A')).isFailure,
        isTrue,
      );
      expect(
        (await locationRepo.renameLocation(pot1.id, 'Rumah Kaca')).isSuccess,
        isTrue,
      );

      // Assign to a scan, then delete location -> scan.locationId becomes null.
      final ScanRecord scan = ((await scanRepo.saveScan(
        SaveScanRequest(
          imageBytes: _sampleBytes(),
          source: ScanSource.capture,
          summary: const ScanSummary(
            tier: ConfidenceTier.confident,
            primaryClassId: 'early_blight',
            primaryScore: 0.86,
            candidates: <CandidateScore>[
              CandidateScore(classId: 'early_blight', score: 0.86),
            ],
          ),
          detections: const <Detection>[
            Detection(
              classId: 'early_blight',
              score: 0.86,
              box: BoxRect(left: 5, top: 5, right: 50, bottom: 50),
              normalizedBox: NormalizedBox(
                left: 0.06,
                top: 0.06,
                right: 0.62,
                bottom: 0.62,
              ),
            ),
          ],
          modelVersion: 'test',
        ),
      )) as Success<ScanRecord, Failure>).value;

      await scanRepo.setLocation(scan.id, pot1.id);
      expect(
        ((await scanRepo.getScanDetail(
          scan.id,
        )) as Success<ScanDetail?, Failure>).value?.scan.locationId,
        pot1.id,
      );

      expect((await locationRepo.deleteLocation(pot1.id)).isSuccess, isTrue);
      expect(
        ((await scanRepo.getScanDetail(
          scan.id,
        )) as Success<ScanDetail?, Failure>).value?.scan.locationId,
        isNull,
      );
    });
  });
}
