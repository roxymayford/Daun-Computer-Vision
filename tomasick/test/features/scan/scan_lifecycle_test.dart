import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:tomasick/app/router.dart';
import 'package:tomasick/features/scan/domain/camera_permission_repository.dart';
import 'package:tomasick/features/scan/domain/camera_permission_state.dart';
import 'package:tomasick/features/scan/presentation/camera_permission_controller.dart';
import 'package:tomasick/features/scan/presentation/scan_lifecycle_controller.dart';

class _MockPermissionRepo extends Mock implements CameraPermissionRepository {}

void main() {
  // TC-03 / FR-03 / NFR-11 / ARCHITECTURE §6
  group('TC-03 ScanLifecycleController', () {
    test(
      'isCameraActive is true only when Scan tab active, resumed, permitted, '
      'and uncovered',
      () async {
        final repo = _MockPermissionRepo();
        when(repo.checkStatus)
            .thenAnswer((_) async => CameraPermissionState.granted);

        final container = ProviderContainer(
          overrides: [
            cameraPermissionRepositoryProvider.overrideWithValue(repo),
          ],
        );
        addTearDown(container.dispose);

        await container.read(cameraPermissionControllerProvider.future);
        expect(
          container.read(scanLifecycleControllerProvider).isCameraActive,
          isTrue,
        );

        // Switching to Riwayat tab stops live inference and camera.
        container.read(activeNavBranchProvider.notifier).setBranch(0);
        expect(
          container.read(scanLifecycleControllerProvider).isCameraActive,
          isFalse,
        );

        // Returning to Scan tab resumes live camera.
        container.read(activeNavBranchProvider.notifier).setBranch(1);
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
      },
    );
  });
}
