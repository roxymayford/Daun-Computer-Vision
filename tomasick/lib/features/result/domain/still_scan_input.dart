import 'dart:typed_data';

/// Origin of a still photo submitted for analysis (`DATA-MODEL.md` §1.1).
enum ScanSource {
  /// Captured from the live camera preview (`FR-05`).
  capture,

  /// Picked from the device photo gallery (`FR-06`).
  gallery,
}

/// Navigation payload passed from `SCR-02`/`SCR-08` to `SCR-04` (`FR-05`, `FR-06`).
class StillScanInput {
  /// Creates a [StillScanInput] with a unique request timestamp/identity.
  StillScanInput({
    required this.imageBytes,
    required this.source,
    int? requestId,
  }) : requestId = requestId ?? _nextRequestId++;

  static int _nextRequestId = 1;

  /// Raw encoded image bytes from capture or gallery.
  final Uint8List imageBytes;

  /// Whether the photo came from live capture or gallery.
  final ScanSource source;

  /// Monotonic ID so repeated captures trigger fresh analysis in Riverpod family.
  final int requestId;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is StillScanInput &&
        other.requestId == requestId &&
        other.source == source;
  }

  @override
  int get hashCode => Object.hash(requestId, source);
}
