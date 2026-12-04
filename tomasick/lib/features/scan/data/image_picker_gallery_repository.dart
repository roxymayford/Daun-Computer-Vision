import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:logging/logging.dart';

import '../../../core/errors/failure.dart';
import '../../../core/errors/result.dart';
import '../../../core/logging/app_logger.dart';
import '../domain/gallery_image_picker.dart';

/// [GalleryImagePicker] backed by `image_picker` / Android Photo Picker (`ADR-10`).
class ImagePickerGalleryRepository implements GalleryImagePicker {
  /// Creates an [ImagePickerGalleryRepository].
  ImagePickerGalleryRepository({ImagePicker? picker})
    : _picker = picker ?? ImagePicker();

  static final Logger _log = AppLogger.scope('scan.gallery');

  final ImagePicker _picker;

  @override
  Future<Result<Uint8List?, Failure>> pickImageBytes() async {
    try {
      final XFile? file = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1600,
        maxHeight: 1600,
        imageQuality: 90,
      );
      if (file == null) {
        return const Success<Uint8List?, Failure>(null);
      }

      final Uint8List bytes = await file.readAsBytes();
      if (bytes.isEmpty) {
        return const Err<Uint8List?, Failure>(
          ImageDecodeFailure('Berkas foto yang dipilih kosong.'),
        );
      }

      return Success<Uint8List?, Failure>(bytes);
    } catch (error) {
      _log.warning('Gallery pick failed', error);
      return Err<Uint8List?, Failure>(
        ImageDecodeFailure('Foto dari galeri gagal dibaca.', error),
      );
    }
  }
}

/// Provides [GalleryImagePicker] for `SCR-02` and `SCR-08`.
final galleryImagePickerProvider = Provider<GalleryImagePicker>(
  (ref) => ImagePickerGalleryRepository(),
);
