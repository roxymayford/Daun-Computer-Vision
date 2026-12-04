import 'camera_permission_state.dart';

/// Abstraction over platform camera runtime permissions (`FR-22`, `NFR-02`).
abstract class CameraPermissionRepository {
  /// Reads the current camera permission status without prompting.
  Future<CameraPermissionState> checkStatus();

  /// Requests camera permission from the OS.
  Future<CameraPermissionState> request();

  /// Opens the OS application settings screen.
  Future<bool> openAppSettings();
}
