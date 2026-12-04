import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:tomasick/app/l10n/app_l10n.dart';
import 'package:tomasick/core/theme/app_theme.dart';
import 'package:tomasick/features/scan/domain/camera_permission_repository.dart';
import 'package:tomasick/features/scan/domain/camera_permission_state.dart';
import 'package:tomasick/features/scan/presentation/camera_permission_controller.dart';
import 'package:tomasick/features/scan/presentation/widgets/camera_permission_denied_view.dart';

class _MockCameraPermissionRepository extends Mock
    implements CameraPermissionRepository {}

void main() {
  // T1.5 / FR-22 / SCR-08 / TC-21
  group('T1.5 CameraPermissionController & SCR-08', () {
    test(
      'controller checks, requests, and opens settings via repository',
      () async {
        final repo = _MockCameraPermissionRepository();
        when(repo.checkStatus)
            .thenAnswer((_) async => CameraPermissionState.denied);
        when(repo.request)
            .thenAnswer((_) async => CameraPermissionState.granted);
        when(repo.openAppSettings).thenAnswer((_) async => true);

        final container = ProviderContainer(
          overrides: [
            cameraPermissionRepositoryProvider.overrideWithValue(repo),
          ],
        );
        addTearDown(container.dispose);

        expect(
          await container.read(cameraPermissionControllerProvider.future),
          CameraPermissionState.denied,
        );

        final CameraPermissionState requested = await container
            .read(cameraPermissionControllerProvider.notifier)
            .requestPermission();
        expect(requested, CameraPermissionState.granted);
        expect(
          container.read(cameraPermissionControllerProvider).value,
          CameraPermissionState.granted,
        );

        expect(
          await container
              .read(cameraPermissionControllerProvider.notifier)
              .openSettings(),
          isTrue,
        );
        verify(repo.openAppSettings).called(1);
      },
    );

    testWidgets(
      'SCR-08 shows request button when denied and gallery option stays active',
      (WidgetTester tester) async {
        bool requested = false;
        bool openedSettings = false;
        bool pickedGallery = false;

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light,
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: appSupportedLocales,
            locale: const Locale('id'),
            home: Scaffold(
              body: CameraPermissionDeniedView(
                permissionState: CameraPermissionState.denied,
                onRequestPermission: () => requested = true,
                onOpenSettings: () => openedSettings = true,
                onPickGallery: () => pickedGallery = true,
              ),
            ),
          ),
        );

        expect(find.text('Izinkan kamera'), findsOneWidget);
        expect(find.text('Pilih dari galeri'), findsOneWidget);

        await tester.tap(find.text('Izinkan kamera'));
        expect(requested, isTrue);
        expect(openedSettings, isFalse);

        await tester.tap(find.text('Pilih dari galeri'));
        expect(pickedGallery, isTrue);
      },
    );

    testWidgets('SCR-08 shows Buka pengaturan when permanentlyDenied', (
      WidgetTester tester,
    ) async {
      bool openedSettings = false;
      bool pickedGallery = false;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: appSupportedLocales,
          locale: const Locale('id'),
          home: Scaffold(
            body: CameraPermissionDeniedView(
              permissionState: CameraPermissionState.permanentlyDenied,
              onRequestPermission: () {},
              onOpenSettings: () => openedSettings = true,
              onPickGallery: () => pickedGallery = true,
            ),
          ),
        ),
      );

      expect(find.text('Buka pengaturan'), findsOneWidget);
      expect(find.text('Pilih dari galeri'), findsOneWidget);

      await tester.tap(find.text('Buka pengaturan'));
      expect(openedSettings, isTrue);

      await tester.tap(find.text('Pilih dari galeri'));
      expect(pickedGallery, isTrue);
    });
  });
}
