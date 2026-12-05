import 'dart:io';
import 'dart:isolate';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image/image.dart' as img;
import 'package:path_provider/path_provider.dart';

import '../errors/failure.dart';
import '../errors/result.dart';

/// Metadata of a persisted scan photo and its thumbnail (`DATA-MODEL.md` §1–2).
class StoredScanImages {
  /// Creates a [StoredScanImages].
  const StoredScanImages({
    required this.uuid,
    required this.imagePath,
    required this.thumbPath,
    required this.totalBytes,
  });

  /// Scan UUID matching filenames on disk.
  final String uuid;

  /// Relative path under app documents directory (`scans/yyyy/MM/<uuid>.jpg`).
  final String imagePath;

  /// Relative path under app documents directory (`thumbs/<uuid>.jpg`).
  final String thumbPath;

  /// Combined byte size of stored photo and thumbnail (`FR-18`).
  final int totalBytes;
}

class _EncodedScanImages {
  const _EncodedScanImages({
    required this.photoBytes,
    required this.thumbBytes,
  });

  final Uint8List photoBytes;
  final Uint8List thumbBytes;
}

/// Manages compressed local scan photos, thumbnails, and orphan cleanup
/// inside internal app storage (`DATA-MODEL.md` §2–3, `NFR-08`, `NFR-09`).
class ImageStore {
  /// Creates an [ImageStore] with an optional custom [baseDirectoryProvider].
  ImageStore({Future<Directory> Function()? baseDirectoryProvider})
    : _baseDirectoryProvider =
          baseDirectoryProvider ?? getApplicationDocumentsDirectory;

  /// Maximum longest side for saved full scan photos (`DATA-MODEL.md` §2).
  static const int maxPhotoDimension = 1280;

  /// JPEG quality for saved full scan photos (`DATA-MODEL.md` §2).
  static const int photoJpegQuality = 85;

  /// Maximum longest side for saved thumbnails (`DATA-MODEL.md` §2).
  static const int maxThumbDimension = 256;

  /// JPEG quality for saved thumbnails (`DATA-MODEL.md` §2).
  static const int thumbJpegQuality = 80;

  final Future<Directory> Function() _baseDirectoryProvider;
  String? _cachedBaseDirPath;

  /// Returns and caches the root internal storage directory path.
  Future<String> getBaseDirectoryPath() async {
    final String? cached = _cachedBaseDirPath;
    if (cached != null) return cached;
    final Directory dir = await _baseDirectoryProvider();
    _cachedBaseDirPath = dir.path;
    return dir.path;
  }

  /// Resolves a stored relative path (forward slashes) under [baseDirPath].
  ///
  /// Throws [ArgumentError] if [relativePath] escapes [baseDirPath].
  static String resolveAbsolutePath(String baseDirPath, String relativePath) {
    final String trimmed = relativePath.trim();
    if (trimmed.isEmpty ||
        trimmed.startsWith('/') ||
        trimmed.startsWith('\\')) {
      throw ArgumentError.value(
        relativePath,
        'relativePath',
        'Relative path must not be empty or absolute.',
      );
    }
    final List<String> segments = trimmed
        .split(RegExp(r'[/\\]+'))
        .where((String s) => s.isNotEmpty)
        .toList(growable: false);
    if (segments.isEmpty || segments.any((String s) => s == '.' || s == '..')) {
      throw ArgumentError.value(
        relativePath,
        'relativePath',
        'Relative path contains invalid traversal segment.',
      );
    }
    final String normalizedBase = baseDirPath.endsWith(Platform.pathSeparator)
        ? baseDirPath.substring(0, baseDirPath.length - 1)
        : baseDirPath;
    return <String>[normalizedBase, ...segments].join(Platform.pathSeparator);
  }

  /// Compresses [sourceBytes] to `<= 1280 px` JPEG (q=85, EXIF stripped) plus
  /// a `<= 256 px` thumbnail (q=80) in a background isolate and writes both to disk.
  Future<Result<StoredScanImages, Failure>> saveScanImage({
    required Uint8List sourceBytes,
    required String uuid,
    required DateTime createdAtUtc,
  }) async {
    if (sourceBytes.isEmpty) {
      return const Err<StoredScanImages, Failure>(
        StorageFailure('Berkas gambar kosong dan tidak dapat disimpan.'),
      );
    }
    if (!_isSafeUuid(uuid)) {
      return Err<StoredScanImages, Failure>(
        StorageFailure('Identitas file tidak valid: $uuid'),
      );
    }

    final _EncodedScanImages? encoded;
    try {
      encoded = await Isolate.run(() => _encodePhotoAndThumb(sourceBytes));
    } catch (error) {
      return Err<StoredScanImages, Failure>(
        StorageFailure('Gagal memproses gambar untuk disimpan.', error),
      );
    }
    if (encoded == null) {
      return const Err<StoredScanImages, Failure>(
        StorageFailure('Format gambar tidak dapat dibaca untuk disimpan.'),
      );
    }

    final DateTime utc = createdAtUtc.toUtc();
    final String year = utc.year.toString().padLeft(4, '0');
    final String month = utc.month.toString().padLeft(2, '0');
    final String imageRelPath = 'scans/$year/$month/$uuid.jpg';
    final String thumbRelPath = 'thumbs/$uuid.jpg';

    File? writtenPhoto;
    File? writtenThumb;
    try {
      final String baseDir = await getBaseDirectoryPath();
      writtenPhoto = File(resolveAbsolutePath(baseDir, imageRelPath));
      writtenThumb = File(resolveAbsolutePath(baseDir, thumbRelPath));

      await writtenPhoto.parent.create(recursive: true);
      await writtenPhoto.writeAsBytes(encoded.photoBytes, flush: true);

      await writtenThumb.parent.create(recursive: true);
      await writtenThumb.writeAsBytes(encoded.thumbBytes, flush: true);

      final int totalBytes =
          encoded.photoBytes.length + encoded.thumbBytes.length;
      return Success<StoredScanImages, Failure>(
        StoredScanImages(
          uuid: uuid,
          imagePath: imageRelPath,
          thumbPath: thumbRelPath,
          totalBytes: totalBytes,
        ),
      );
    } catch (error) {
      await _deleteFileQuietly(writtenPhoto);
      await _deleteFileQuietly(writtenThumb);
      return Err<StoredScanImages, Failure>(
        StorageFailure('Gagal menyimpan berkas foto riwayat.', error),
      );
    }
  }

  /// Deletes both photo and thumbnail files for a single scan entry.
  Future<Result<void, Failure>> deleteScanFiles({
    required String imagePath,
    required String thumbPath,
  }) async {
    try {
      final String baseDir = await getBaseDirectoryPath();
      final File photoFile = File(resolveAbsolutePath(baseDir, imagePath));
      final File thumbFile = File(resolveAbsolutePath(baseDir, thumbPath));
      if (await photoFile.exists()) {
        await photoFile.delete();
      }
      if (await thumbFile.exists()) {
        await thumbFile.delete();
      }
      return const Success<void, Failure>(null);
    } catch (error) {
      return Err<void, Failure>(
        StorageFailure('Gagal menghapus berkas foto riwayat.', error),
      );
    }
  }

  /// Clears all contents of `scans/`, `thumbs/`, and `exports/` (`DATA-MODEL.md` §3).
  Future<Result<void, Failure>> clearAllFiles() async {
    try {
      final String baseDir = await getBaseDirectoryPath();
      await Isolate.run(() => _deleteManagedDirectories(baseDir));
      return const Success<void, Failure>(null);
    } catch (error) {
      return Err<void, Failure>(
        StorageFailure('Gagal mengosongkan folder penyimpanan riwayat.', error),
      );
    }
  }

  /// Removes unreferenced files in `scans/` and `thumbs/` inside an isolate
  /// (`DATA-MODEL.md` §2).
  Future<Result<int, Failure>> cleanupOrphanFiles(
    Set<String> referencedRelativePaths,
  ) async {
    try {
      final String baseDir = await getBaseDirectoryPath();
      final Set<String> normalizedRefs = referencedRelativePaths
          .map((String p) => p.replaceAll('\\', '/'))
          .toSet();
      final int deleted = await Isolate.run(
        () => _cleanupOrphansInIsolate(baseDir, normalizedRefs),
      );
      return Success<int, Failure>(deleted);
    } catch (error) {
      return Err<int, Failure>(
        StorageFailure('Gagal membersihkan berkas yatim.', error),
      );
    }
  }

  static bool _isSafeUuid(String uuid) {
    return uuid.isNotEmpty &&
        !uuid.contains('/') &&
        !uuid.contains('\\') &&
        !uuid.contains('..');
  }

  static Future<void> _deleteFileQuietly(File? file) async {
    if (file == null) return;
    try {
      if (await file.exists()) {
        await file.delete();
      }
    } catch (_) {
      // Best-effort rollback cleanup.
    }
  }
}

_EncodedScanImages? _encodePhotoAndThumb(Uint8List sourceBytes) {
  final img.Image? decoded = img.decodeImage(sourceBytes);
  if (decoded == null || decoded.width <= 0 || decoded.height <= 0) {
    return null;
  }

  img.Image upright = img.bakeOrientation(decoded);
  // Strip all EXIF metadata after baking upright orientation (`DATA-MODEL.md` §2).
  upright.exif = img.ExifData();

  final img.Image photo = _resizeProportional(
    upright,
    ImageStore.maxPhotoDimension,
  )..exif = img.ExifData();

  final img.Image thumb = _resizeProportional(
    photo,
    ImageStore.maxThumbDimension,
  )..exif = img.ExifData();

  final Uint8List photoBytes = Uint8List.fromList(
    img.encodeJpg(photo, quality: ImageStore.photoJpegQuality),
  );
  final Uint8List thumbBytes = Uint8List.fromList(
    img.encodeJpg(thumb, quality: ImageStore.thumbJpegQuality),
  );

  return _EncodedScanImages(photoBytes: photoBytes, thumbBytes: thumbBytes);
}

img.Image _resizeProportional(img.Image source, int maxDimension) {
  final int longest = math.max(source.width, source.height);
  if (longest <= maxDimension) {
    return source;
  }
  final bool landscape = source.width >= source.height;
  return img.copyResize(
    source,
    width: landscape ? maxDimension : null,
    height: landscape ? null : maxDimension,
    interpolation: img.Interpolation.linear,
  );
}

void _deleteManagedDirectories(String baseDirPath) {
  for (final String folder in const <String>['scans', 'thumbs', 'exports']) {
    final Directory dir = Directory(
      ImageStore.resolveAbsolutePath(baseDirPath, folder),
    );
    if (dir.existsSync()) {
      dir.deleteSync(recursive: true);
    }
  }
}

int _cleanupOrphansInIsolate(
  String baseDirPath,
  Set<String> referencedRelativePaths,
) {
  int deletedCount = 0;
  final String normalizedBase = baseDirPath.endsWith(Platform.pathSeparator)
      ? baseDirPath
      : '$baseDirPath${Platform.pathSeparator}';

  for (final String folder in const <String>['scans', 'thumbs']) {
    final Directory dir = Directory(
      ImageStore.resolveAbsolutePath(baseDirPath, folder),
    );
    if (!dir.existsSync()) continue;

    final List<FileSystemEntity> entities = dir.listSync(
      recursive: true,
      followLinks: false,
    );
    for (final FileSystemEntity entity in entities) {
      if (entity is! File) continue;
      final String fullPath = entity.path;
      if (!fullPath.startsWith(normalizedBase)) continue;
      final String relPath = fullPath
          .substring(normalizedBase.length)
          .replaceAll('\\', '/');
      if (!referencedRelativePaths.contains(relPath)) {
        entity.deleteSync();
        deletedCount++;
      }
    }

    _pruneEmptySubdirectories(dir);
  }
  return deletedCount;
}

void _pruneEmptySubdirectories(Directory root) {
  final List<Directory> dirs =
      root
          .listSync(recursive: true, followLinks: false)
          .whereType<Directory>()
          .toList(growable: false)
        ..sort(
          (Directory a, Directory b) => b.path.length.compareTo(a.path.length),
        );
  for (final Directory dir in dirs) {
    if (dir.existsSync() && dir.listSync(followLinks: false).isEmpty) {
      dir.deleteSync();
    }
  }
}

/// Provides the shared [ImageStore] instance (`DATA-MODEL.md` §2).
final imageStoreProvider = Provider<ImageStore>((Ref ref) => ImageStore());
