import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:tomasick/app/l10n/app_l10n.dart';
import 'package:tomasick/core/errors/failure.dart';
import 'package:tomasick/core/errors/result.dart';
import 'package:tomasick/core/theme/app_theme.dart';
import 'package:tomasick/features/feedback/data/drift_feedback_repository.dart';
import 'package:tomasick/features/feedback/domain/feedback_entry.dart';
import 'package:tomasick/features/feedback/domain/feedback_labels.dart';
import 'package:tomasick/features/feedback/domain/feedback_repository.dart';
import 'package:tomasick/features/feedback/presentation/feedback_sheet.dart';

class _MockFeedbackRepository extends Mock implements FeedbackRepository {}

Widget _buildSheetHarness({
  required FeedbackRepository repository,
  required int scanId,
  ValueChanged<bool>? onResult,
}) {
  return ProviderScope(
    overrides: [feedbackRepositoryProvider.overrideWithValue(repository)],
    child: MaterialApp(
      theme: AppTheme.light,
      localizationsDelegates: appLocalizationsDelegates,
      supportedLocales: appSupportedLocales,
      locale: const Locale('id'),
      home: Scaffold(
        body: Builder(
          builder: (BuildContext context) => Center(
            child: FilledButton(
              onPressed: () async {
                final bool saved = await showFeedbackSheet(
                  context,
                  scanId: scanId,
                );
                onResult?.call(saved);
              },
              child: const Text('Buka koreksi'),
            ),
          ),
        ),
      ),
    ),
  );
}

void main() {
  setUpAll(() {
    registerFallbackValue(
      const SaveFeedbackRequest(scanId: 1, correctLabel: 'healthy'),
    );
  });

  // FR-19, TC-20 / SCR-07
  group('SCR-07 FeedbackSheet', () {
    testWidgets(
      'lists all 12 choices, validates empty selection while preserving note, and saves correction',
      (WidgetTester tester) async {
        final _MockFeedbackRepository repo = _MockFeedbackRepository();
        when(() => repo.watchFeedbackForScan(10))
            .thenAnswer((_) => Stream<FeedbackEntry?>.value(null));
        when(() => repo.saveFeedback(any())).thenAnswer(
          (_) async => Success<FeedbackEntry, Failure>(
            FeedbackEntry(
              id: 1,
              scanId: 10,
              createdAt: DateTime.utc(2026, 12, 5),
              correctLabel: feedbackLabelNotTomato,
              note: 'Daun cabai',
              exportedAt: null,
            ),
          ),
        );

        bool? resultSaved;
        await tester.pumpWidget(
          _buildSheetHarness(
            repository: repo,
            scanId: 10,
            onResult: (bool v) => resultSaved = v,
          ),
        );
        await tester.tap(find.text('Buka koreksi'));
        await tester.pumpAndSettle();

        expect(find.text('Koreksi hasil'), findsOneWidget);
        expect(find.text('Bercak bakteri'), findsOneWidget);

        // Enter note before selecting any label.
        final Finder noteField = find.byType(TextFormField);
        await tester.ensureVisible(noteField);
        await tester.enterText(noteField, 'Daun cabai');
        await tester.pump();

        // Tap submit with no label -> shows inline validation error & keeps note text.
        await tester.ensureVisible(find.text('Simpan koreksi'));
        await tester.tap(find.text('Simpan koreksi'));
        await tester.pumpAndSettle();

        expect(
          find.text('Pilih salah satu label terlebih dahulu.'),
          findsOneWidget,
        );
        expect(find.text('Daun cabai'), findsOneWidget);
        verifyNever(() => repo.saveFeedback(any()));

        // Select "Bukan daun tomat" and submit.
        await tester.ensureVisible(find.text('Bukan daun tomat'));
        await tester.tap(find.text('Bukan daun tomat'));
        await tester.pumpAndSettle();

        await tester.ensureVisible(find.text('Simpan koreksi'));
        await tester.tap(find.text('Simpan koreksi'));
        await tester.pumpAndSettle();

        final SaveFeedbackRequest captured =
            verify(() => repo.saveFeedback(captureAny())).captured.single
                as SaveFeedbackRequest;
        expect(captured.scanId, 10);
        expect(captured.correctLabel, feedbackLabelNotTomato);
        expect(captured.note, 'Daun cabai');
        expect(resultSaved, isTrue);
      },
    );

    testWidgets('pre-populates existing feedback label and note when editing', (
      WidgetTester tester,
    ) async {
      final _MockFeedbackRepository repo = _MockFeedbackRepository();
      when(() => repo.watchFeedbackForScan(5)).thenAnswer(
        (_) => Stream<FeedbackEntry?>.value(
          FeedbackEntry(
            id: 3,
            scanId: 5,
            createdAt: DateTime.utc(2026, 12, 5),
            correctLabel: feedbackLabelUnknown,
            note: 'Bercak buram karena hujan',
            exportedAt: null,
          ),
        ),
      );
      when(() => repo.saveFeedback(any())).thenAnswer(
        (_) async => Success<FeedbackEntry, Failure>(
          FeedbackEntry(
            id: 3,
            scanId: 5,
            createdAt: DateTime.utc(2026, 12, 5),
            correctLabel: 'leaf_mold',
            note: 'Bercak buram karena hujan',
            exportedAt: null,
          ),
        ),
      );

      await tester.pumpWidget(_buildSheetHarness(repository: repo, scanId: 5));
      await tester.tap(find.text('Buka koreksi'));
      await tester.pumpAndSettle();

      expect(find.text('Bercak buram karena hujan'), findsOneWidget);
      expect(find.text('Tidak tahu'), findsOneWidget);

      await tester.ensureVisible(find.text('Kapang daun'));
      await tester.tap(find.text('Kapang daun'));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Simpan koreksi'));
      await tester.tap(find.text('Simpan koreksi'));
      await tester.pumpAndSettle();

      final SaveFeedbackRequest captured =
          verify(() => repo.saveFeedback(captureAny())).captured.single
              as SaveFeedbackRequest;
      expect(captured.correctLabel, 'leaf_mold');
      expect(captured.note, 'Bercak buram karena hujan');
    });

    testWidgets('preserves input and shows inline error if saving fails', (
      WidgetTester tester,
    ) async {
      final _MockFeedbackRepository repo = _MockFeedbackRepository();
      when(() => repo.watchFeedbackForScan(8))
          .thenAnswer((_) => Stream<FeedbackEntry?>.value(null));
      when(() => repo.saveFeedback(any())).thenAnswer(
        (_) async =>
            const Err<FeedbackEntry, Failure>(StorageFailure('DB error')),
      );

      await tester.pumpWidget(_buildSheetHarness(repository: repo, scanId: 8));
      await tester.tap(find.text('Buka koreksi'));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Tidak tahu'));
      await tester.tap(find.text('Tidak tahu'));
      await tester.ensureVisible(find.byType(TextFormField));
      await tester.enterText(find.byType(TextFormField), 'Tetap tersimpan');
      await tester.ensureVisible(find.text('Simpan koreksi'));
      await tester.tap(find.text('Simpan koreksi'));
      await tester.pumpAndSettle();

      expect(find.text('Koreksi gagal disimpan. Coba lagi.'), findsOneWidget);
      expect(find.text('Tetap tersimpan'), findsOneWidget);
      expect(find.text('Koreksi hasil'), findsOneWidget);
    });
  });
}
