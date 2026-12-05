import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:tomasick/app/nav_branch.dart';
import 'package:tomasick/app/router.dart';
import 'package:tomasick/features/scan/domain/camera_permission_repository.dart';
import 'package:tomasick/features/scan/domain/camera_permission_state.dart';
import 'package:tomasick/features/scan/presentation/camera_permission_controller.dart';
import 'package:tomasick/features/scan/presentation/scan_lifecycle_controller.dart';

class _MockPermissionRepo extends Mock implements CameraPermissionRepository {}

void main() {
  // TC-03 / TC-30 / FR-03 / NFR-11 / ARCHITECTURE §6
  group('TC-03 / TC-30 ScanLifecycleController', () {
    test('isCameraActive is true only when NavBranch.scan is active, resumed, permitted, '
        'and uncovered', () async {
      final repo = _MockPermissionRepo();
      when(repo.checkStatus)
          .thenAnswer((_) async => CameraPermissionState.granted);

      final container = ProviderContainer(
        overrides: [cameraPermissionRepositoryProvider.overrideWithValue(repo)],
      );
      addTearDown(container.dispose);

      await container.read(cameraPermissionControllerProvider.future);

      // Default branch is NavBranch.home, so camera starts inactive.
      expect(container.read(activeNavBranchProvider), NavBranch.home);
      expect(
        container.read(scanLifecycleControllerProvider).isCameraActive,
        isFalse,
      );

      // Switching to Scan branch activates live camera.
      container
          .read(activeNavBranchProvider.notifier)
          .setBranch(NavBranch.scan);
      expect(
        container.read(scanLifecycleControllerProvider).isCameraActive,
        isTrue,
      );

      // Switching to any other tab stops live inference and camera.
      for (final NavBranch branch in <NavBranch>[
        NavBranch.home,
        NavBranch.history,
        NavBranch.encyclopedia,
        NavBranch.about,
      ]) {
        container.read(activeNavBranchProvider.notifier).setBranch(branch);
        expect(
          container.read(scanLifecycleControllerProvider).isCameraActive,
          isFalse,
        );
      }

      // Returning to Scan branch resumes live camera.
      container
          .read(activeNavBranchProvider.notifier)
          .setBranch(NavBranch.scan);
      expect(
        container.read(scanLifecycleControllerProvider).isCameraActive,
        isTrue,
      );

      // Backgrounding app stops live camera.
      container
          .read(scanLifecycleControllerProvider.notifier)
          .setAppResumed(false);
      expect(
        container.read(scanLifecycleControllerProvider).isCameraActive,
        isFalse,
      );

      // Foregrounding resumes live camera.
      container
          .read(scanLifecycleControllerProvider.notifier)
          .setAppResumed(true);
      expect(
        container.read(scanLifecycleControllerProvider).isCameraActive,
        isTrue,
      );

      // Covering route (e.g. sheet/detail) stops live camera.
      container
          .read(scanLifecycleControllerProvider.notifier)
          .setRouteCovered(true);
      expect(
        container.read(scanLifecycleControllerProvider).isCameraActive,
        isFalse,
      );

      container
          .read(scanLifecycleControllerProvider.notifier)
          .setRouteCovered(false);
      expect(
        container.read(scanLifecycleControllerProvider).isCameraActive,
        isTrue,
      );

      // Revoking camera permission stops live camera.
      when(repo.checkStatus)
          .thenAnswer((_) async => CameraPermissionState.denied);
      await container
          .read(cameraPermissionControllerProvider.notifier)
          .refresh();
      expect(
        container.read(scanLifecycleControllerProvider).isCameraActive,
        isFalse,
      );
    });
  });
}
