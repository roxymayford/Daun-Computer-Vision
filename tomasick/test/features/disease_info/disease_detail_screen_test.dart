import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tomasick/app/l10n/app_l10n.dart';
import 'package:tomasick/core/detection/class_ids.dart';
import 'package:tomasick/core/theme/app_theme.dart';
import 'package:tomasick/features/disease_info/presentation/disease_detail_screen.dart';

void main() {
  // TC-14 / FR-12 / SCR-05
  group('TC-14 SCR-05 DiseaseDetailScreen', () {
    for (final String classId in canonicalClassIds) {
      testWidgets('renders complete sections and sources for $classId', (
        WidgetTester tester,
      ) async {
        await tester.pumpWidget(
          ProviderScope(
            child: MaterialApp(
              theme: AppTheme.light,
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: appSupportedLocales,
              locale: const Locale('id'),
              home: DiseaseDetailScreen(classId: classId),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Info penyakit'), findsOneWidget);
        expect(find.text('Gejala'), findsOneWidget);
        expect(find.text('Penyebab'), findsOneWidget);
        expect(find.text('Penanganan'), findsOneWidget);
        expect(find.text('Pencegahan'), findsOneWidget);
        expect(find.text('Kapan harus ke penyuluh'), findsOneWidget);
        expect(find.text('Sumber rujukan'), findsOneWidget);
        expect(find.text('Data penyakit belum tersedia'), findsNothing);
      });
    }

    testWidgets('shows graceful fallback when class_id is missing', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            theme: AppTheme.light,
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: appSupportedLocales,
            locale: const Locale('id'),
            home: const DiseaseDetailScreen(classId: 'unknown_leaf'),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Data penyakit belum tersedia'), findsOneWidget);
      expect(find.text('Kembali'), findsOneWidget);
    });
  });
}
