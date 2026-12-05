import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tomasick/app/router.dart';
import 'package:tomasick/core/widgets/app_logo_mark.dart';
import 'package:tomasick/features/intro/presentation/intro_reveal_overlay.dart';
import 'package:tomasick/main.dart';

Widget _buildApp({bool showIntro = true}) {
  return ProviderScope(
    overrides: [
      onboardingDoneProvider.overrideWithValue(true),
      dashboardScreenBuilderProvider.overrideWithValue(
        (_, _) => const Center(child: Text('Fake Home Screen')),
      ),
      scanScreenBuilderProvider.overrideWithValue(
        (_) => const Center(child: Text('Fake Scan Screen')),
      ),
    ],
    child: TomasickApp(showIntro: showIntro),
  );
}

void main() {
  group('IntroRevealOverlay', () {
    testWidgets(
      'displays expanding logo-to-title reveal on boot and unmounts after completion',
      (WidgetTester tester) async {
        await tester.pumpWidget(_buildApp());
        await tester.pump();

        expect(find.byType(IntroRevealOverlay), findsOneWidget);
        expect(find.byType(AppLogoMark), findsOneWidget);

        // Confirm intro stays visible past 1100 ms (not too brief).
        await tester.pump(const Duration(milliseconds: 1100));
        expect(find.byType(IntroRevealOverlay), findsOneWidget);

        // Mid-reveal at 1600 ms: expanding pill exposes app title and subtitle.
        await tester.pump(const Duration(milliseconds: 500));
        expect(find.byType(IntroRevealOverlay), findsOneWidget);
        expect(find.text('tomasick'), findsOneWidget);
        expect(find.text('Deteksi daun tomat offline'), findsOneWidget);

        // Settle through exit animation: overlay unmounts to reveal home screen.
        await tester.pumpAndSettle();
        expect(find.byType(IntroRevealOverlay), findsNothing);
        expect(find.text('Fake Home Screen'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'respects disableAnimations and renders immediately before finishing cleanly',
      (WidgetTester tester) async {
        await tester.pumpWidget(
          MediaQuery(
            data: const MediaQueryData(
              size: Size(400, 800),
              disableAnimations: true,
            ),
            child: _buildApp(),
          ),
        );
        await tester.pump();

        expect(find.byType(IntroRevealOverlay), findsOneWidget);
        expect(find.text('tomasick'), findsOneWidget);
        expect(find.text('Deteksi daun tomat offline'), findsOneWidget);

        await tester.pumpAndSettle();
        expect(find.byType(IntroRevealOverlay), findsNothing);
        expect(find.text('Fake Home Screen'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets('renders at 360dp width and 1.3x textScaler without overflow', (
      WidgetTester tester,
    ) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(
            size: Size(360, 640),
            textScaler: TextScaler.linear(1.3),
          ),
          child: _buildApp(),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 1600));

      expect(find.byType(IntroRevealOverlay), findsOneWidget);
      expect(find.text('tomasick'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.pumpAndSettle();
      expect(find.byType(IntroRevealOverlay), findsNothing);
      expect(tester.takeException(), isNull);
    });
  });
}
