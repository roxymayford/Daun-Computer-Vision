import 'dart:typed_data';

/// Bridge allowing [ScanScreen] to request a raw still frame from the active
/// [YoloCameraFeed] (`FR-05`, `ADR-03`).
class ScanCameraHandle {
  Future<Uint8List?> Function()? _captureCallback;

  /// Whether a live camera controller is currently attached.
  bool get isAttached => _captureCallback != null;

  /// Attaches the active capture callback.
  void attach(Future<Uint8List?> Function() callback) {
    _captureCallback = callback;
  }

  /// Detaches when the live camera is inactive or disposed.
  void detach([Future<Uint8List?> Function()? callback]) {
    if (callback == null || identical(_captureCallback, callback)) {
      _captureCallback = null;
    }
  }

  /// Captures a still JPEG without native box overlays, or `null` when detached
  /// or capture fails.
  Future<Uint8List?> capturePhoto() async {
    final Future<Uint8List?> Function()? callback = _captureCallback;
    if (callback == null) return null;
    return callback();
  }
}
