import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:logging/logging.dart';

import '../../../app/nav_branch.dart';
import '../../../app/router.dart';
import '../../../core/logging/app_logger.dart';
import '../domain/camera_permission_state.dart';
import 'camera_permission_controller.dart';

/// Snapshot of the inputs governing live camera & inference activity.
class ScanLifecycleState {
  /// Creates a [ScanLifecycleState].
  const ScanLifecycleState({
    required this.isScanTabActive,
    required this.isAppResumed,
    required this.isPermissionGranted,
    required this.isRouteCovered,
  });

  /// Whether the Scan branch (`NavBranch.scan`) is currently selected in the bottom shell.
  final bool isScanTabActive;

  /// Whether the app is currently in the foreground (`resumed`).
  final bool isAppResumed;

  /// Whether runtime camera permission has been granted.
  final bool isPermissionGranted;

  /// Whether a sheet or pushed route covers the live camera screen.
  final bool isRouteCovered;

  /// Whether live camera preview and inference should run (`ARCHITECTURE` §6).
  bool get isCameraActive =>
      isScanTabActive && isAppResumed && isPermissionGranted && !isRouteCovered;

  /// Returns a copy with overridden lifecycle flags.
  ScanLifecycleState copyWith({
    bool? isScanTabActive,
    bool? isAppResumed,
    bool? isPermissionGranted,
    bool? isRouteCovered,
  }) {
    return ScanLifecycleState(
      isScanTabActive: isScanTabActive ?? this.isScanTabActive,
      isAppResumed: isAppResumed ?? this.isAppResumed,
      isPermissionGranted: isPermissionGranted ?? this.isPermissionGranted,
      isRouteCovered: isRouteCovered ?? this.isRouteCovered,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is ScanLifecycleState &&
        other.isScanTabActive == isScanTabActive &&
        other.isAppResumed == isAppResumed &&
        other.isPermissionGranted == isPermissionGranted &&
        other.isRouteCovered == isRouteCovered;
  }

  @override
  int get hashCode => Object.hash(
    isScanTabActive,
    isAppResumed,
    isPermissionGranted,
    isRouteCovered,
  );
}

/// Coordinates live camera & YOLO inference start/stop (`FR-03`, `NFR-11`,
/// `TC-03`).
class ScanLifecycleController extends Notifier<ScanLifecycleState> {
  static final Logger _log = AppLogger.scope('scan.lifecycle');

  bool _isAppResumed = true;
  bool _isRouteCovered = false;
  bool? _lastLoggedActive;

  @override
  ScanLifecycleState build() {
    final bool isScanTabActive =
        ref.watch(activeNavBranchProvider) == NavBranch.scan;
    final CameraPermissionState? perm = ref
        .watch(cameraPermissionControllerProvider)
        .value;
    final bool isPermissionGranted = perm == CameraPermissionState.granted;

    final ScanLifecycleState next = ScanLifecycleState(
      isScanTabActive: isScanTabActive,
      isAppResumed: _isAppResumed,
      isPermissionGranted: isPermissionGranted,
      isRouteCovered: _isRouteCovered,
    );
    _logTransition(next);
    return next;
  }

  /// Updates foreground/background state from `AppLifecycleListener`.
  void setAppResumed(bool resumed) {
    if (_isAppResumed == resumed) return;
    _isAppResumed = resumed;
    final ScanLifecycleState next = state.copyWith(isAppResumed: resumed);
    state = next;
    _logTransition(next);
  }

  /// Marks whether a modal sheet or child route currently obscures `SCR-02`.
  void setRouteCovered(bool covered) {
    if (_isRouteCovered == covered) return;
    _isRouteCovered = covered;
    final ScanLifecycleState next = state.copyWith(isRouteCovered: covered);
    state = next;
    _logTransition(next);
  }

  void _logTransition(ScanLifecycleState next) {
    final bool active = next.isCameraActive;
    if (_lastLoggedActive == active) return;
    _lastLoggedActive = active;
    if (active) {
      _log.info('Live camera and inference started');
    } else {
      _log.info(
        'Live camera and inference stopped '
        '(tab=${next.isScanTabActive}, resumed=${next.isAppResumed}, '
        'perm=${next.isPermissionGranted}, covered=${next.isRouteCovered})',
      );
    }
  }
}

/// Provides the live camera lifecycle state for `SCR-02`.
final scanLifecycleControllerProvider =
    NotifierProvider<ScanLifecycleController, ScanLifecycleState>(
      ScanLifecycleController.new,
    );
