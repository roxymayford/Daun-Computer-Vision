/// Typed failures returned by repositories (ARCHITECTURE §7).
sealed class Failure {
  /// Creates a [Failure] with a human-readable diagnostic [message].
  const Failure(this.message, [this.cause]);

  /// Diagnostic description of what failed.
  final String message;

  /// Optional underlying exception or error object.
  final Object? cause;

  @override
  String toString() => '$runtimeType: $message';
}

/// Model failed to load or compile on LiteRT / plugin.
final class ModelLoadFailure extends Failure {
  /// Creates a [ModelLoadFailure].
  const ModelLoadFailure(super.message, [super.cause]);
}

/// Camera device failed to initialize or is occupied by another app.
final class CameraFailure extends Failure {
  /// Creates a [CameraFailure].
  const CameraFailure(super.message, [super.cause]);
}

/// Camera runtime permission was denied or permanently denied.
final class PermissionDeniedFailure extends Failure {
  /// Creates a [PermissionDeniedFailure].
  const PermissionDeniedFailure(super.message, [super.cause]);
}

/// Still image could not be decoded or read.
final class ImageDecodeFailure extends Failure {
  /// Creates an [ImageDecodeFailure].
  const ImageDecodeFailure(super.message, [super.cause]);
}

/// Database or local filesystem operation failed.
final class StorageFailure extends Failure {
  /// Creates a [StorageFailure].
  const StorageFailure(super.message, [super.cause]);
}

/// Disease entry was not found in bundled disease metadata.
final class MissingDiseaseEntryFailure extends Failure {
  /// Creates a [MissingDiseaseEntryFailure].
  const MissingDiseaseEntryFailure(super.message, [super.cause]);
}

/// Bundled configuration asset failed validation.
final class ConfigFailure extends Failure {
  /// Creates a [ConfigFailure].
  const ConfigFailure(super.message, [super.cause]);
}
