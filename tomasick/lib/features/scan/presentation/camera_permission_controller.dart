import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/permission_handler_camera_repository.dart';
import '../domain/camera_permission_repository.dart';
import '../domain/camera_permission_state.dart';

/// Provides the [CameraPermissionRepository] implementation.
final cameraPermissionRepositoryProvider = Provider<CameraPermissionRepository>(
  (ref) => const PermissionHandlerCameraRepository(),
);

/// Manages camera permission checks, requests, and settings navigation.
class CameraPermissionController extends AsyncNotifier<CameraPermissionState> {
  bool _hasRequestedInSession = false;

  /// Whether camera permission was already requested during this app session.
  bool get hasRequestedInSession => _hasRequestedInSession;

  @override
  Future<CameraPermissionState> build() {
    return ref.watch(cameraPermissionRepositoryProvider).checkStatus();
  }

  /// Re-checks camera permission status (e.g. after returning from OS settings).
  Future<void> refresh() async {
    final CameraPermissionState next = await ref
        .read(cameraPermissionRepositoryProvider)
        .checkStatus();
    state = AsyncData<CameraPermissionState>(next);
  }

  /// Requests camera runtime permission from the user.
  Future<CameraPermissionState> requestPermission() async {
    _hasRequestedInSession = true;
    final CameraPermissionState next = await ref
        .read(cameraPermissionRepositoryProvider)
        .request();
    state = AsyncData<CameraPermissionState>(next);
    return next;
  }

  /// Opens OS application settings so the user can grant camera permission.
  Future<bool> openSettings() {
    return ref.read(cameraPermissionRepositoryProvider).openAppSettings();
  }
}

/// Exposes the current [CameraPermissionState] and actions to `SCR-02`/`SCR-08`.
final cameraPermissionControllerProvider =
    AsyncNotifierProvider<CameraPermissionController, CameraPermissionState>(
      CameraPermissionController.new,
    );
