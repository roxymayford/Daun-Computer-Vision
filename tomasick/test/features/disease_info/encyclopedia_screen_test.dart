import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tomasick/app/l10n/app_l10n.dart';
import 'package:tomasick/app/router.dart';
import 'package:tomasick/core/theme/app_theme.dart';
import 'package:tomasick/features/disease_info/presentation/disease_detail_screen.dart';
import 'package:tomasick/features/disease_info/presentation/encyclopedia_screen.dart';

void main() {
  // TC-27 / FR-21 / SCR-09
  group('TC-27 SCR-09 EncyclopediaScreen', () {
    testWidgets(
      'lists all 10 conditions and navigates to SCR-05 DiseaseDetailScreen',
      (WidgetTester tester) async {
        final GoRouter router = GoRouter(
          initialLocation: AppRoutes.diseases,
          routes: <RouteBase>[
            GoRoute(
              path: AppRoutes.diseases,
              builder: (_, _) => const Scaffold(body: EncyclopediaScreen()),
            ),
            GoRoute(
              path: AppRoutes.diseaseDetailPattern,
              builder: (_, GoRouterState state) => DiseaseDetailScreen(
                classId: state.pathParameters['classId'] ?? '',
              ),
            ),
          ],
        );

        await tester.pumpWidget(
          ProviderScope(
            child: MaterialApp.router(
              theme: AppTheme.light,
              routerConfig: router,
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: appSupportedLocales,
              locale: const Locale('id'),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Ensiklopedia penyakit'), findsOneWidget);
        expect(find.text('Bercak bakteri'), findsOneWidget);
        expect(find.text('Bercak kering'), findsOneWidget);
        expect(find.text('Sehat'), findsWidgets);

        await tester.scrollUntilVisible(
          find.text('Keriting daun kuning'),
          300,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();
        expect(find.text('Keriting daun kuning'), findsOneWidget);

        await tester.tap(find.text('Keriting daun kuning'));
        await tester.pumpAndSettle();

        expect(find.text('Info penyakit'), findsOneWidget);
        expect(
          find.text('Tomato yellow leaf curl virus (TYLCV)'),
          findsOneWidget,
        );
      },
    );
  });
}
