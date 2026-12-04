import 'package:permission_handler/permission_handler.dart' as ph;

import '../domain/camera_permission_repository.dart';
import '../domain/camera_permission_state.dart';

/// Concrete [CameraPermissionRepository] backed by `permission_handler`.
class PermissionHandlerCameraRepository implements CameraPermissionRepository {
  /// Creates a [PermissionHandlerCameraRepository].
  const PermissionHandlerCameraRepository();

  @override
  Future<CameraPermissionState> checkStatus() async {
    final ph.PermissionStatus status = await ph.Permission.camera.status;
    return _mapStatus(status);
  }

  @override
  Future<CameraPermissionState> request() async {
    final ph.PermissionStatus status = await ph.Permission.camera.request();
    return _mapStatus(status);
  }

  @override
  Future<bool> openAppSettings() => ph.openAppSettings();

  CameraPermissionState _mapStatus(ph.PermissionStatus status) {
    if (status.isGranted || status.isLimited) {
      return CameraPermissionState.granted;
    }
    if (status.isPermanentlyDenied || status.isRestricted) {
      return CameraPermissionState.permanentlyDenied;
    }
    return CameraPermissionState.denied;
  }
}
