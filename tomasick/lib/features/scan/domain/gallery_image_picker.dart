import 'dart:typed_data';

import '../../../../core/errors/failure.dart';
import '../../../../core/errors/result.dart';

/// Selects a still photo from the device gallery without storage permission
/// (`FR-06`, `NFR-02`, `ADR-10`).
abstract class GalleryImagePicker {
  /// Returns `Success(bytes)` when a photo is selected, `Success(null)` when
  /// the user cancels, or `Err(ImageDecodeFailure)` on read error.
  Future<Result<Uint8List?, Failure>> pickImageBytes();
}
