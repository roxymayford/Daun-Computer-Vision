import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:tomasick/app/l10n/app_l10n.dart';
import 'package:tomasick/app/router.dart';
import 'package:tomasick/core/errors/failure.dart';
import 'package:tomasick/core/errors/result.dart';
import 'package:tomasick/core/theme/app_theme.dart';
import 'package:tomasick/features/feedback/data/drift_feedback_repository.dart';
import 'package:tomasick/features/feedback/data/export_service.dart';
import 'package:tomasick/features/feedback/data/file_sharer.dart';
import 'package:tomasick/features/feedback/domain/feedback_entry.dart';
import 'package:tomasick/features/feedback/domain/feedback_repository.dart';
import 'package:tomasick/features/feedback/presentation/export_feedback_screen.dart';

class _MockFeedbackRepository extends Mock implements FeedbackRepository {}

class _MockExportService extends Mock implements ExportService {}

class _MockFileSharer extends Mock implements FileSharer {}

Widget _buildExportHarness({
  required FeedbackRepository feedbackRepository,
  required ExportService exportService,
  required FileSharer fileSharer,
}) {
  final GoRouter router = GoRouter(
    initialLocation: AppRoutes.historyExport,
    routes: <RouteBase>[
      GoRoute(
        path: AppRoutes.historyExport,
        builder: (_, _) => const ExportFeedbackScreen(),
      ),
    ],
  );

  return ProviderScope(
    overrides: [
      feedbackRepositoryProvider.overrideWithValue(feedbackRepository),
      exportServiceProvider.overrideWithValue(exportService),
      fileSharerProvider.overrideWithValue(fileSharer),
    ],
    child: MaterialApp.router(
      theme: AppTheme.light,
      routerConfig: router,
      localizationsDelegates: appLocalizationsDelegates,
      supportedLocales: appSupportedLocales,
      locale: const Locale('id'),
    ),
  );
}

void main() {
  // FR-20, TC-26 / SCR-10
  group('SCR-10 ExportFeedbackScreen', () {
    testWidgets(
      'disables export CTA with explanation when feedback count is 0',
      (WidgetTester tester) async {
        final _MockFeedbackRepository fbRepo = _MockFeedbackRepository();
        final _MockExportService exportService = _MockExportService();
        final _MockFileSharer fileSharer = _MockFileSharer();
        when(fbRepo.watchFeedbackCount).thenAnswer((_) => Stream<int>.value(0));

        await tester.pumpWidget(
          _buildExportHarness(
            feedbackRepository: fbRepo,
            exportService: exportService,
            fileSharer: fileSharer,
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Belum ada data koreksi'), findsOneWidget);
        final FilledButton button = tester.widget<FilledButton>(
          find.byType(FilledButton),
        );
        expect(button.onPressed, isNull);
        verifyNever(
          () => exportService.createFeedbackZip(now: any(named: 'now')),
        );
      },
    );

    testWidgets(
      'creates ZIP, triggers share sheet, and displays ready card on success',
      (WidgetTester tester) async {
        final _MockFeedbackRepository fbRepo = _MockFeedbackRepository();
        final _MockExportService exportService = _MockExportService();
        final _MockFileSharer fileSharer = _MockFileSharer();
        when(fbRepo.watchFeedbackCount).thenAnswer((_) => Stream<int>.value(3));
        when(() => exportService.createFeedbackZip(now: any(named: 'now')))
            .thenAnswer(
              (_) async => const Success<ExportResult, Failure>(
                ExportResult(
                  zipPath: '/tmp/exports/tomasick-feedback-20261205-100000.zip',
                  fileName: 'tomasick-feedback-20261205-100000.zip',
                  itemCount: 3,
                  zipBytes: 24576,
                ),
              ),
            );
        when(
          () => fileSharer.shareFile(
            filePath: any(named: 'filePath'),
            subject: any(named: 'subject'),
            text: any(named: 'text'),
          ),
        ).thenAnswer((_) async => const Success<void, Failure>(null));

        await tester.pumpWidget(
          _buildExportHarness(
            feedbackRepository: fbRepo,
            exportService: exportService,
            fileSharer: fileSharer,
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('3 data koreksi siap diekspor'), findsOneWidget);
        await tester.tap(find.text('Buat ZIP dan bagikan'));
        await tester.pumpAndSettle();

        verify(() => exportService.createFeedbackZip(now: any(named: 'now')))
            .called(1);
        verify(
          () => fileSharer.shareFile(
            filePath: '/tmp/exports/tomasick-feedback-20261205-100000.zip',
            subject: 'Data koreksi daun tomat tomasick',
            text: 'Lampiran berisi 3 data koreksi dan foto untuk evaluasi model tomasick.',
          ),
        ).called(1);
        expect(find.text('Berkas ZIP siap dibagikan'), findsOneWidget);
        expect(
          find.text('tomasick-feedback-20261205-100000.zip (24 KB)'),
          findsOneWidget,
        );
        expect(find.text('Bagikan ulang'), findsOneWidget);
      },
    );

    testWidgets('displays error banner when createFeedbackZip fails', (
      WidgetTester tester,
    ) async {
      final _MockFeedbackRepository fbRepo = _MockFeedbackRepository();
      final _MockExportService exportService = _MockExportService();
      final _MockFileSharer fileSharer = _MockFileSharer();
      when(fbRepo.watchFeedbackCount).thenAnswer((_) => Stream<int>.value(2));
      when(() => exportService.createFeedbackZip(now: any(named: 'now')))
          .thenAnswer(
            (_) async => const Err<ExportResult, Failure>(
              StorageFailure('Gagal menulis ZIP ke penyimpanan.'),
            ),
          );

      await tester.pumpWidget(
        _buildExportHarness(
          feedbackRepository: fbRepo,
          exportService: exportService,
          fileSharer: fileSharer,
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Buat ZIP dan bagikan'));
      await tester.pumpAndSettle();

      expect(find.text('Gagal membuat atau membagikan ZIP'), findsOneWidget);
      expect(find.text('Gagal menulis ZIP ke penyimpanan.'), findsOneWidget);
      verifyNever(
        () => fileSharer.shareFile(
          filePath: any(named: 'filePath'),
          subject: any(named: 'subject'),
          text: any(named: 'text'),
        ),
      );
    });
  });
}
