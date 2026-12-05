import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tomasick/app/l10n/app_l10n.dart';
import 'package:tomasick/app/router.dart';
import 'package:tomasick/core/theme/app_theme.dart';
import 'package:tomasick/core/widgets/app_logo_mark.dart';
import 'package:tomasick/core/widgets/slide_to_start_button.dart';
import 'package:tomasick/features/onboarding/data/shared_preferences_onboarding_repository.dart';
import 'package:tomasick/features/onboarding/presentation/onboarding_controller.dart';
import 'package:tomasick/features/onboarding/presentation/onboarding_screen.dart';
import 'package:tomasick/features/onboarding/presentation/widgets/tomato_onboarding_art.dart';
import 'package:tomasick/features/scan/domain/camera_permission_repository.dart';
import 'package:tomasick/features/scan/domain/camera_permission_state.dart';
import 'package:tomasick/features/scan/presentation/camera_permission_controller.dart';
import 'package:tomasick/main.dart';

class _MockPermissionRepo extends Mock implements CameraPermissionRepository {}

Finder _assetImageFinder(String assetPath) {
  return find.byWidgetPredicate(
    (Widget w) =>
        w is Image &&
        w.image is AssetImage &&
        (w.image as AssetImage).assetName == assetPath,
  );
}

void main() {
  // TC-16 / FR-14 / SCR-01
  group('TC-16 Onboarding flow & persistence', () {
    testWidgets(
      'fresh install shows SCR-01 once, requests camera, saves flag, and skips on restart',
      (WidgetTester tester) async {
        SharedPreferences.setMockInitialValues(<String, Object>{});
        final SharedPreferences prefs = await SharedPreferences.getInstance();
        final _MockPermissionRepo permissionRepo = _MockPermissionRepo();
        when(permissionRepo.checkStatus)
            .thenAnswer((_) async => CameraPermissionState.granted);
        when(permissionRepo.request)
            .thenAnswer((_) async => CameraPermissionState.granted);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              onboardingRepositoryProvider.overrideWithValue(
                SharedPreferencesOnboardingRepository(prefs),
              ),
              cameraPermissionRepositoryProvider.overrideWithValue(
                permissionRepo,
              ),
              scanScreenBuilderProvider.overrideWithValue(
                (_) => const Center(child: Text('Fake Scan Screen')),
              ),
              dashboardScreenBuilderProvider.overrideWithValue(
                (_, _) => const Center(child: Text('Fake Home Screen')),
              ),
            ],
            child: const TomasickApp(),
          ),
        );
        await tester.pumpAndSettle();

        // Slide 1: Offline intro + real tomato photo + AppLogoMark (no TomatoBrandMark).
        expect(
          find.bySemanticsLabel('Periksa daun tomat tanpa internet'),
          findsOneWidget,
        );
        expect(find.byType(AppLogoMark), findsNWidgets(2));
        expect(find.byType(TomatoBrandMark), findsNothing);
        expect(
          _assetImageFinder('assets/images/onboarding_hero_1.jpg'),
          findsOneWidget,
        );
        expect(find.text('Sehat'), findsOneWidget);
        expect(find.text('Bercak kering'), findsOneWidget);
        expect(find.text('Hawar daun'), findsOneWidget);

        await tester.tap(find.text('Lanjut'));
        await tester.pumpAndSettle();

        // Slide 2: Photography framing guidance + real detection photo.
        expect(
          find.bySemanticsLabel('Foto satu daun dengan jelas'),
          findsOneWidget,
        );
        expect(find.byType(AppLogoMark), findsNWidgets(2));
        expect(find.byType(TomatoBrandMark), findsNothing);
        expect(
          _assetImageFinder('assets/images/onboarding_hero_2.jpg'),
          findsOneWidget,
        );
        expect(find.text('Satu daun di bingkai'), findsOneWidget);
        expect(find.text('Jarak 20 sampai 30 cm'), findsOneWidget);

        await tester.tap(find.text('Lanjut'));
        await tester.pumpAndSettle();

        // Slide 3: Disclaimer + real vine tomato photo + Mulai CTA (tap fallback).
        expect(
          find.bySemanticsLabel('Alat bantu pengenalan awal'),
          findsOneWidget,
        );
        expect(find.byType(AppLogoMark), findsNWidgets(2));
        expect(find.byType(TomatoBrandMark), findsNothing);
        expect(
          _assetImageFinder('assets/images/onboarding_hero_3.jpg'),
          findsOneWidget,
        );
        expect(find.text('Perlu diingat'), findsOneWidget);
        expect(find.text('Mulai'), findsOneWidget);

        await tester.tap(find.text('Mulai'));
        await tester.pumpAndSettle();

        verify(permissionRepo.request).called(1);
        expect(
          prefs.getBool(
            SharedPreferencesOnboardingRepository.onboardingDoneKey,
          ),
          isTrue,
        );
        expect(find.text('Fake Home Screen'), findsOneWidget);

        // Simulate app restart cleanly by unmounting then mounting a fresh ProviderScope.
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pumpAndSettle();

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              onboardingRepositoryProvider.overrideWithValue(
                SharedPreferencesOnboardingRepository(prefs),
              ),
              cameraPermissionRepositoryProvider.overrideWithValue(
                permissionRepo,
              ),
              scanScreenBuilderProvider.overrideWithValue(
                (_) => const Center(child: Text('Fake Scan Screen')),
              ),
              dashboardScreenBuilderProvider.overrideWithValue(
                (_, _) => const Center(child: Text('Fake Home Screen')),
              ),
            ],
            child: const TomasickApp(),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Fake Home Screen'), findsOneWidget);
        expect(
          find.bySemanticsLabel('Periksa daun tomat tanpa internet'),
          findsNothing,
        );
      },
    );

    testWidgets(
      'horizontal drag on SlideToStartButton completes slide 3 and navigates to /home',
      (WidgetTester tester) async {
        SharedPreferences.setMockInitialValues(<String, Object>{});
        final SharedPreferences prefs = await SharedPreferences.getInstance();
        final _MockPermissionRepo permissionRepo = _MockPermissionRepo();
        when(permissionRepo.checkStatus)
            .thenAnswer((_) async => CameraPermissionState.denied);
        when(permissionRepo.request)
            .thenAnswer((_) async => CameraPermissionState.denied);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              onboardingRepositoryProvider.overrideWithValue(
                SharedPreferencesOnboardingRepository(prefs),
              ),
              cameraPermissionRepositoryProvider.overrideWithValue(
                permissionRepo,
              ),
              scanScreenBuilderProvider.overrideWithValue(
                (_) => const Center(child: Text('Fake Scan Screen')),
              ),
              dashboardScreenBuilderProvider.overrideWithValue(
                (_, _) => const Center(child: Text('Fake Home Screen')),
              ),
            ],
            child: const TomasickApp(),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Lanjut'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Lanjut'));
        await tester.pumpAndSettle();

        final Finder slider = find.byType(SlideToStartButton);
        expect(slider, findsOneWidget);
        final Offset topLeft = tester.getTopLeft(slider);
        final double width = tester.getSize(slider).width;
        final double centerY = tester.getCenter(slider).dy;

        await tester.dragFrom(
          Offset(topLeft.dx + 24, centerY),
          Offset(width - 32, 0),
        );
        await tester.pumpAndSettle();

        verify(permissionRepo.request).called(1);
        expect(find.text('Fake Home Screen'), findsOneWidget);
      },
    );

    testWidgets(
      'renders all 3 slides without overflow at 1.3x textScaler and disableAnimations',
      (WidgetTester tester) async {
        await tester.pumpWidget(
          ProviderScope(
            child: MaterialApp(
              theme: AppTheme.light,
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: appSupportedLocales,
              locale: const Locale('id'),
              home: MediaQuery(
                data: const MediaQueryData(
                  size: Size(360, 640),
                  textScaler: TextScaler.linear(1.3),
                  disableAnimations: true,
                ),
                child: const OnboardingScreen(),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.bySemanticsLabel('Periksa daun tomat tanpa internet'),
          findsOneWidget,
        );
        expect(find.byType(AppLogoMark), findsNWidgets(2));
        expect(find.byType(TomatoBrandMark), findsNothing);
        expect(
          _assetImageFinder('assets/images/onboarding_hero_1.jpg'),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);

        await tester.tap(find.text('Lanjut'));
        await tester.pumpAndSettle();
        expect(
          find.bySemanticsLabel('Foto satu daun dengan jelas'),
          findsOneWidget,
        );
        expect(find.byType(AppLogoMark), findsNWidgets(2));
        expect(find.byType(TomatoBrandMark), findsNothing);
        expect(
          _assetImageFinder('assets/images/onboarding_hero_2.jpg'),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);

        await tester.tap(find.text('Lanjut'));
        await tester.pumpAndSettle();
        expect(
          find.bySemanticsLabel('Alat bantu pengenalan awal'),
          findsOneWidget,
        );
        expect(find.byType(AppLogoMark), findsNWidgets(2));
        expect(find.byType(TomatoBrandMark), findsNothing);
        expect(
          _assetImageFinder('assets/images/onboarding_hero_3.jpg'),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
      },
    );
  });
}
