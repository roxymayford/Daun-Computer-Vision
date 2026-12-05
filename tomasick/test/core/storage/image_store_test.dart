import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:tomasick/core/errors/failure.dart';
import 'package:tomasick/core/errors/result.dart';
import 'package:tomasick/core/storage/image_store.dart';

Uint8List _makeLargeJpegWithExif({
  required int width,
  required int height,
  int orientation = 6,
}) {
  final img.Image image = img.Image(width: width, height: height);
  img.fill(image, color: img.ColorRgb8(88, 152, 64));
  image.exif.imageIfd.orientation = orientation;
  image.exif.imageIfd.make = 'TestCam';
  return Uint8List.fromList(img.encodeJpg(image, quality: 92));
}

void main() {
  late Directory tempDir;
  late ImageStore store;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('tomasick_image_store_');
    store = ImageStore(baseDirectoryProvider: () async => tempDir);
  });

  tearDown(() async {
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  group('ImageStore (T4.2, NFR-08, NFR-09, DATA-MODEL §2-3)', () {
    test('compresses photo <= 1280, strips EXIF, saves <= 256 thumb, and counts bytes', () async {
      // Landscape raw pixels with EXIF orientation 6 -> upright 1600x2400 -> 853x1280.
      final Uint8List rawBytes = _makeLargeJpegWithExif(
        width: 2400,
        height: 1600,
        orientation: 6,
      );
      final DateTime created = DateTime.utc(2026, 12, 5, 10, 30);

      final Result<StoredScanImages, Failure> res = await store.saveScanImage(
        sourceBytes: rawBytes,
        uuid: 'uuid-test-1',
        createdAtUtc: created,
      );

      expect(res.isSuccess, isTrue);
      final StoredScanImages saved =
          (res as Success<StoredScanImages, Failure>).value;
      expect(saved.imagePath, 'scans/2026/12/uuid-test-1.jpg');
      expect(saved.thumbPath, 'thumbs/uuid-test-1.jpg');

      final File photoFile = File(
        ImageStore.resolveAbsolutePath(tempDir.path, saved.imagePath),
      );
      final File thumbFile = File(
        ImageStore.resolveAbsolutePath(tempDir.path, saved.thumbPath),
      );
      expect(await photoFile.exists(), isTrue);
      expect(await thumbFile.exists(), isTrue);

      final Uint8List photoBytes = await photoFile.readAsBytes();
      final Uint8List thumbBytes = await thumbFile.readAsBytes();
      expect(saved.totalBytes, photoBytes.length + thumbBytes.length);

      final img.Image? decodedPhoto = img.decodeJpg(photoBytes);
      final img.Image? decodedThumb = img.decodeJpg(thumbBytes);
      expect(decodedPhoto, isNotNull);
      expect(decodedThumb, isNotNull);
      expect(decodedPhoto!.height, 1280);
      expect(decodedPhoto.width, 853);
      expect(decodedThumb!.height, 256);
      expect(decodedThumb.width, 171);

      // EXIF stripped cleanly after orientation baking.
      expect(img.decodeJpgExif(photoBytes)?.imageIfd.make, isNull);
      expect(img.decodeJpgExif(photoBytes)?.imageIfd.orientation, isNull);
      expect(img.decodeJpgExif(thumbBytes)?.imageIfd.make, isNull);
    });

    test('deleteScanFiles removes both files and is idempotent', () async {
      final Uint8List rawBytes = _makeLargeJpegWithExif(
        width: 800,
        height: 600,
        orientation: 1,
      );
      final Result<StoredScanImages, Failure> res = await store.saveScanImage(
        sourceBytes: rawBytes,
        uuid: 'uuid-del-1',
        createdAtUtc: DateTime.utc(2026, 12, 5),
      );
      final StoredScanImages saved =
          (res as Success<StoredScanImages, Failure>).value;

      final Result<void, Failure> del1 = await store.deleteScanFiles(
        imagePath: saved.imagePath,
        thumbPath: saved.thumbPath,
      );
      expect(del1.isSuccess, isTrue);
      expect(
        await File(
          ImageStore.resolveAbsolutePath(tempDir.path, saved.imagePath),
        ).exists(),
        isFalse,
      );
      expect(
        await File(
          ImageStore.resolveAbsolutePath(tempDir.path, saved.thumbPath),
        ).exists(),
        isFalse,
      );

      // Idempotent second call when files are already gone.
      final Result<void, Failure> del2 = await store.deleteScanFiles(
        imagePath: saved.imagePath,
        thumbPath: saved.thumbPath,
      );
      expect(del2.isSuccess, isTrue);
    });

    test(
      'cleanupOrphanFiles removes unreferenced files while keeping active ones',
      () async {
        final Uint8List rawBytes = _makeLargeJpegWithExif(
          width: 400,
          height: 300,
          orientation: 1,
        );
        final StoredScanImages active = (await store.saveScanImage(
          sourceBytes: rawBytes,
          uuid: 'active-uuid',
          createdAtUtc: DateTime.utc(2026, 12, 5),
        ) as Success<StoredScanImages, Failure>).value;

        // Write orphan photo + orphan thumb in an old month directory.
        final File orphanPhoto = File(
          ImageStore.resolveAbsolutePath(
            tempDir.path,
            'scans/2026/11/orphan.jpg',
          ),
        );
        final File orphanThumb = File(
          ImageStore.resolveAbsolutePath(tempDir.path, 'thumbs/orphan.jpg'),
        );
        await orphanPhoto.parent.create(recursive: true);
        await orphanPhoto.writeAsBytes(rawBytes);
        await orphanThumb.parent.create(recursive: true);
        await orphanThumb.writeAsBytes(rawBytes);

        final Result<int, Failure> cleanup = await store.cleanupOrphanFiles(
          <String>{active.imagePath, active.thumbPath},
        );
        expect(cleanup.isSuccess, isTrue);
        expect((cleanup as Success<int, Failure>).value, 2);

        expect(await orphanPhoto.exists(), isFalse);
        expect(await orphanThumb.exists(), isFalse);
        expect(
          await File(
            ImageStore.resolveAbsolutePath(tempDir.path, active.imagePath),
          ).exists(),
          isTrue,
        );
        expect(
          await File(
            ImageStore.resolveAbsolutePath(tempDir.path, active.thumbPath),
          ).exists(),
          isTrue,
        );
      },
    );

    test('clearAllFiles empties scans, thumbs, and exports', () async {
      final Uint8List rawBytes = _makeLargeJpegWithExif(
        width: 300,
        height: 300,
        orientation: 1,
      );
      await store.saveScanImage(
        sourceBytes: rawBytes,
        uuid: 'u-clear',
        createdAtUtc: DateTime.utc(2026, 12, 5),
      );
      final File exportZip = File(
        ImageStore.resolveAbsolutePath(tempDir.path, 'exports/test.zip'),
      );
      await exportZip.parent.create(recursive: true);
      await exportZip.writeAsBytes(<int>[1, 2, 3]);

      final Result<void, Failure> cleared = await store.clearAllFiles();
      expect(cleared.isSuccess, isTrue);
      expect(
        await Directory(ImageStore.resolveAbsolutePath(tempDir.path, 'scans'))
            .exists(),
        isFalse,
      );
      expect(
        await Directory(ImageStore.resolveAbsolutePath(tempDir.path, 'thumbs'))
            .exists(),
        isFalse,
      );
      expect(
        await Directory(ImageStore.resolveAbsolutePath(tempDir.path, 'exports'))
            .exists(),
        isFalse,
      );
    });

    test('returns StorageFailure on invalid image bytes', () async {
      final Result<StoredScanImages, Failure> res = await store.saveScanImage(
        sourceBytes: Uint8List.fromList(<int>[1, 2, 3, 4]),
        uuid: 'bad-img',
        createdAtUtc: DateTime.utc(2026, 12, 5),
      );
      expect(res.isFailure, isTrue);
      expect(
        (res as Err<StoredScanImages, Failure>).failure,
        isA<StorageFailure>(),
      );
    });
  });
}
