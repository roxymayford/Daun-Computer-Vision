import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:tomasick/app/l10n/app_l10n.dart';
import 'package:tomasick/app/router.dart';
import 'package:tomasick/core/detection/confidence_tier.dart';
import 'package:tomasick/core/detection/scan_summary.dart';
import 'package:tomasick/core/errors/failure.dart';
import 'package:tomasick/core/errors/result.dart';
import 'package:tomasick/core/theme/app_theme.dart';
import 'package:tomasick/core/widgets/overlapping_card_motion.dart';
import 'package:tomasick/features/history/data/drift_scan_repository.dart';
import 'package:tomasick/features/history/domain/scan_record.dart';
import 'package:tomasick/features/history/domain/scan_repository.dart';
import 'package:tomasick/features/history/presentation/history_providers.dart';
import 'package:tomasick/features/history/presentation/history_screen.dart';
import 'package:tomasick/features/history/presentation/widgets/history_fanned_photo_carousel.dart';
import 'package:tomasick/features/history/presentation/widgets/history_scan_calendar.dart';
import 'package:tomasick/features/result/domain/still_scan_input.dart';

class _MockScanRepository extends Mock implements ScanRepository {}

ScanRecord _makeRecord({
  required int id,
  required String classId,
  required DateTime createdAt,
  ConfidenceTier tier = ConfidenceTier.confident,
  double score = 0.85,
  int bytes = 10240,
  bool isCorrected = false,
}) {
  return ScanRecord(
    id: id,
    uuid: 'uuid-$id',
    createdAt: createdAt,
    source: ScanSource.capture,
    imagePath: 'scans/2026/12/uuid-$id.jpg',
    thumbPath: 'thumbs/uuid-$id.jpg',
    resolvedImagePath: '/nonexistent/scans/uuid-$id.jpg',
    resolvedThumbPath: '/nonexistent/thumbs/uuid-$id.jpg',
    imageBytes: bytes,
    tier: tier,
    primaryClassId: classId,
    primaryScore: score,
    candidates: <CandidateScore>[
      CandidateScore(classId: classId, score: score),
    ],
    modelVersion: 'yolo26n-E4_merged_640-e2e-w8a32-2026-12-05',
    isCorrected: isCorrected,
  );
}

Widget _buildHistoryHarness({
  required ScanRepository repository,
  required VoidCallback onGoToScan,
  ValueChanged<String>? onOpenDetail,
}) {
  final GoRouter router = GoRouter(
    initialLocation: AppRoutes.history,
    routes: <RouteBase>[
      GoRoute(
        path: AppRoutes.history,
        builder: (_, _) =>
            Scaffold(body: HistoryScreen(onGoToScan: onGoToScan)),
      ),
      GoRoute(
        path: AppRoutes.historyDetailPattern,
        builder: (_, GoRouterState state) {
          final String id = state.pathParameters['id'] ?? '';
          onOpenDetail?.call(id);
          return Scaffold(body: Center(child: Text('Detail $id')));
        },
      ),
    ],
  );

  return ProviderScope(
    overrides: [scanRepositoryProvider.overrideWithValue(repository)],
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
  // TC-18 / FR-17, FR-18 / SCR-06
  group('SCR-06 HistoryScreen', () {
    testWidgets('empty state shows tomato guidance and triggers scan CTA', (
      WidgetTester tester,
    ) async {
      final _MockScanRepository repo = _MockScanRepository();
      when(
        () => repo.watchScans(classId: any(named: 'classId')),
      ).thenAnswer((_) => Stream<List<ScanRecord>>.value(const <ScanRecord>[]));
      bool navigatedToScan = false;

      await tester.pumpWidget(
        _buildHistoryHarness(
          repository: repo,
          onGoToScan: () => navigatedToScan = true,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Belum ada riwayat scan'), findsOneWidget);
      await tester.tap(find.text('Mulai scan daun'));
      await tester.pump();
      expect(navigatedToScan, isTrue);
    });

    testWidgets(
      'TC-18: displays 5 entries newest-first, stats, storage size, corrected badge, and filters by class',
      (WidgetTester tester) async {
        final List<ScanRecord> fixtures = <ScanRecord>[
          _makeRecord(
            id: 5,
            classId: 'late_blight',
            createdAt: DateTime.utc(2026, 12, 5, 14, 0),
            tier: ConfidenceTier.uncertain,
            score: 0.54,
            bytes: 3072,
          ),
          _makeRecord(
            id: 4,
            classId: 'early_blight',
            createdAt: DateTime.utc(2026, 12, 5, 12, 0),
            score: 0.91,
            bytes: 4096,
            isCorrected: true,
          ),
          _makeRecord(
            id: 3,
            classId: 'septoria_spot',
            createdAt: DateTime.utc(2026, 12, 5, 11, 0),
            score: 0.80,
            bytes: 2048,
          ),
          _makeRecord(
            id: 2,
            classId: 'healthy',
            createdAt: DateTime.utc(2026, 12, 5, 10, 0),
            score: 0.95,
            bytes: 3072,
          ),
          _makeRecord(
            id: 1,
            classId: 'early_blight',
            createdAt: DateTime.utc(2026, 12, 5, 9, 0),
            score: 0.78,
            bytes: 3072,
          ),
        ];

        final _MockScanRepository repo = _MockScanRepository();
        when(() => repo.watchScans(classId: any(named: 'classId')))
            .thenAnswer((_) => Stream<List<ScanRecord>>.value(fixtures));

        String? openedId;
        await tester.pumpWidget(
          _buildHistoryHarness(
            repository: repo,
            onGoToScan: () {},
            onOpenDetail: (String id) => openedId = id,
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('1 dari 5 daun tampak sehat'), findsOneWidget);
        expect(find.text('20%'), findsOneWidget);
        expect(find.text('Total scan'), findsOneWidget);
        expect(find.text('5'), findsOneWidget);
        expect(find.text('Perlu penanganan'), findsOneWidget);
        expect(find.text('4'), findsOneWidget);
        expect(find.text('Penyimpanan lokal: 15 KB'), findsOneWidget);

        // Verify newest-first card order in list (scrolling reveals lazily built SliverList items).
        final Finder verticalScrollable = find.byType(Scrollable).first;
        await tester.scrollUntilVisible(
          find.byKey(const ValueKey<int>(4)),
          120,
          scrollable: verticalScrollable,
        );
        await tester.pumpAndSettle();
        expect(find.text('Dikoreksi'), findsOneWidget);
        final double yId5 = tester
            .getTopLeft(find.byKey(const ValueKey<int>(5)))
            .dy;
        final double yId4 = tester
            .getTopLeft(find.byKey(const ValueKey<int>(4)))
            .dy;
        expect(yId5, lessThan(yId4));

        await tester.scrollUntilVisible(
          find.byKey(const ValueKey<int>(3)),
          120,
          scrollable: verticalScrollable,
        );
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey<int>(3)), findsOneWidget);

        // Scroll back up so the filter strip is fully visible, then filter to early_blight (IDs 4 and 1).
        await tester.scrollUntilVisible(
          find.text('Total scan'),
          -200,
          scrollable: verticalScrollable,
        );
        await tester.pumpAndSettle();

        final Finder filterList = find.byType(ListView);
        await tester.tap(
          find.descendant(
            of: filterList,
            matching: find.text('Bercak kering (early blight)'),
          ),
        );
        await tester.pumpAndSettle();

        await tester.scrollUntilVisible(
          find.byKey(const ValueKey<int>(1)),
          120,
          scrollable: verticalScrollable,
        );
        await tester.pumpAndSettle();

        expect(find.byKey(const ValueKey<int>(4)), findsOneWidget);
        expect(find.byKey(const ValueKey<int>(1)), findsOneWidget);
        expect(find.byKey(const ValueKey<int>(5)), findsNothing);
        expect(find.byKey(const ValueKey<int>(3)), findsNothing);
        expect(find.byKey(const ValueKey<int>(2)), findsNothing);
        expect(
          tester.getTopLeft(find.byKey(const ValueKey<int>(4))).dy,
          lessThan(tester.getTopLeft(find.byKey(const ValueKey<int>(1))).dy),
        );

        // Filter to class with 0 scans -> shows filtered-empty state & reset button.
        await tester.scrollUntilVisible(
          filterList,
          -120,
          scrollable: verticalScrollable,
        );
        await tester.pumpAndSettle();
        await tester.tap(
          find.descendant(
            of: filterList,
            matching: find.text('Bercak bakteri'),
          ),
        );
        await tester.pumpAndSettle();
        expect(
          find.text('Belum ada riwayat untuk Bercak bakteri'),
          findsOneWidget,
        );

        await tester.ensureVisible(find.text('Tampilkan semua'));
        await tester.tap(find.text('Tampilkan semua'));
        await tester.pumpAndSettle();

        // Tapping entry navigates to SCR-06a detail route.
        await tester.scrollUntilVisible(
          find.byKey(const ValueKey<int>(5)),
          120,
          scrollable: verticalScrollable,
        );
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey<int>(5)), findsOneWidget);
        await tester.tap(find.byKey(const ValueKey<int>(5)));
        await tester.pumpAndSettle();
        expect(openedId, '5');
      },
    );

    testWidgets(
      'fanned photo carousel fans horizontally, updates counter on next/drag, opens detail, and responds to class filters',
      (WidgetTester tester) async {
        final List<ScanRecord> fixtures = <ScanRecord>[
          _makeRecord(
            id: 5,
            classId: 'late_blight',
            createdAt: DateTime.utc(2026, 12, 5, 14, 0),
            tier: ConfidenceTier.uncertain,
            score: 0.54,
          ),
          _makeRecord(
            id: 4,
            classId: 'early_blight',
            createdAt: DateTime.utc(2026, 12, 5, 12, 0),
            score: 0.91,
          ),
          _makeRecord(
            id: 3,
            classId: 'septoria_spot',
            createdAt: DateTime.utc(2026, 12, 5, 11, 0),
            score: 0.80,
          ),
          _makeRecord(
            id: 2,
            classId: 'healthy',
            createdAt: DateTime.utc(2026, 12, 5, 10, 0),
            score: 0.95,
          ),
          _makeRecord(
            id: 1,
            classId: 'early_blight',
            createdAt: DateTime.utc(2026, 12, 5, 9, 0),
            score: 0.78,
          ),
        ];

        final _MockScanRepository repo = _MockScanRepository();
        when(() => repo.watchScans(classId: any(named: 'classId')))
            .thenAnswer((_) => Stream<List<ScanRecord>>.value(fixtures));

        String? openedId;
        await tester.pumpWidget(
          _buildHistoryHarness(
            repository: repo,
            onGoToScan: () {},
            onOpenDetail: (String id) => openedId = id,
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(HistoryFannedPhotoCarousel), findsOneWidget);
        expect(find.byType(ListView), findsOneWidget);
        expect(find.text('Galeri foto scan'), findsOneWidget);
        expect(find.text('1 / 5'), findsOneWidget);

        await tester.tap(find.byTooltip('Foto berikutnya'));
        await tester.pumpAndSettle();
        expect(find.text('2 / 5'), findsOneWidget);

        await tester.drag(
          find.byKey(const Key('fanned-photo-4')),
          const Offset(-120, 0),
        );
        await tester.pumpAndSettle();
        expect(find.text('3 / 5'), findsOneWidget);

        await tester.tap(find.byKey(const Key('fanned-photo-3')));
        await tester.pumpAndSettle();
        expect(openedId, '3');

        // Return from detail route and filter to early_blight (2 items).
        tester.state<NavigatorState>(find.byType(Navigator)).pop();
        await tester.pumpAndSettle();

        final Finder filterList = find.byType(ListView);
        await tester.ensureVisible(filterList);
        await tester.tap(
          find.descendant(
            of: filterList,
            matching: find.text('Bercak kering (early blight)'),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('1 / 2'), findsOneWidget);
      },
    );

    testWidgets(
      'delete-all dialog cancels cleanly and confirms deleteAllScans',
      (WidgetTester tester) async {
        final StreamController<List<ScanRecord>> controller =
            StreamController<List<ScanRecord>>();
        final _MockScanRepository repo = _MockScanRepository();
        when(() => repo.watchScans(classId: any(named: 'classId')))
            .thenAnswer((_) => controller.stream);
        when(() => repo.deleteAllScans()).thenAnswer((_) async {
          controller.add(const <ScanRecord>[]);
          return const Success<void, Failure>(null);
        });

        await tester.pumpWidget(
          _buildHistoryHarness(repository: repo, onGoToScan: () {}),
        );
        controller.add(<ScanRecord>[
          _makeRecord(
            id: 1,
            classId: 'healthy',
            createdAt: DateTime.utc(2026, 12, 5),
          ),
        ]);
        await tester.pumpAndSettle();

        // Tap delete-all button then cancel.
        await tester.tap(find.byTooltip('Hapus semua riwayat'));
        await tester.pumpAndSettle();
        expect(find.text('Hapus semua riwayat scan?'), findsOneWidget);

        await tester.tap(find.text('Batal'));
        await tester.pumpAndSettle();
        verifyNever(() => repo.deleteAllScans());

        // Tap delete-all button then confirm.
        await tester.tap(find.byTooltip('Hapus semua riwayat'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Hapus semua'));
        await tester.pumpAndSettle();

        verify(() => repo.deleteAllScans()).called(1);
        expect(find.text('Semua riwayat berhasil dihapus.'), findsOneWidget);
        expect(find.text('Belum ada riwayat scan'), findsOneWidget);
        await controller.close();
      },
    );

    testWidgets(
      'disables entry slide and removes all shadows on History screen, enlarges carousel cards, and toggles custom scan calendar with global date filtering',
      (WidgetTester tester) async {
        final List<ScanRecord> fixtures = <ScanRecord>[
          _makeRecord(
            id: 4,
            classId: 'late_blight',
            createdAt: DateTime(2026, 12, 5, 14, 0),
            score: 0.90,
          ),
          _makeRecord(
            id: 3,
            classId: 'healthy',
            createdAt: DateTime(2026, 12, 5, 10, 0),
            score: 0.95,
          ),
          _makeRecord(
            id: 2,
            classId: 'early_blight',
            createdAt: DateTime(2026, 12, 3, 15, 0),
            score: 0.88,
          ),
          _makeRecord(
            id: 1,
            classId: 'septoria_spot',
            createdAt: DateTime(2026, 12, 3, 9, 0),
            score: 0.82,
          ),
        ];

        final _MockScanRepository repo = _MockScanRepository();
        when(() => repo.watchScans(classId: any(named: 'classId')))
            .thenAnswer((_) => Stream<List<ScanRecord>>.value(fixtures));

        await tester.pumpWidget(
          _buildHistoryHarness(repository: repo, onGoToScan: () {}),
        );
        await tester.pumpAndSettle();

        // 1. Entry slide disabled on every OverlappingDeckCard on History.
        final List<OverlappingDeckCard> deckCards = tester
            .widgetList<OverlappingDeckCard>(find.byType(OverlappingDeckCard))
            .toList();
        expect(deckCards, isNotEmpty);
        for (final OverlappingDeckCard card in deckCards) {
          expect(card.enableEntrySlide, isFalse);
        }

        // 2. Zero BoxShadows across HistoryScreen descendants.
        for (final Container container in tester.widgetList<Container>(
          find.descendant(
            of: find.byType(HistoryScreen),
            matching: find.byType(Container),
          ),
        )) {
          final Decoration? dec = container.decoration;
          if (dec is BoxDecoration) {
            expect(dec.boxShadow ?? const <BoxShadow>[], isEmpty);
          }
        }

        // 3. Fanned carousel cards are enlarged to 160x200 dp.
        final Size frontPhotoSize = tester.getSize(
          find.byKey(const Key('fanned-photo-4')),
        );
        expect(frontPhotoSize, const Size(160, 200));

        // 4. Apply a class filter for early_blight (only on Dec 3), then toggle calendar -> calendar ignores class filter and still shows Dec 5 and Dec 3.
        final Finder filterList = find.byType(ListView);
        await tester.ensureVisible(filterList);
        await tester.tap(
          find.descendant(
            of: filterList,
            matching: find.text('Bercak kering (early blight)'),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('1 / 1'), findsOneWidget);

        await tester.ensureVisible(
          find.byKey(const Key('history-gallery-calendar-toggle')),
        );
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(const Key('history-gallery-calendar-toggle')),
        );
        await tester.pumpAndSettle();

        expect(find.text('Kalender scan'), findsOneWidget);
        expect(find.byType(HistoryScanCalendar), findsOneWidget);
        expect(find.text('Desember 2026'), findsOneWidget);
        expect(find.text('Sen'), findsOneWidget);

        // Dec 5 and Dec 3 have scans -> photo stack replaces day number text; Dec 4 has none -> day number visible.
        expect(find.byKey(const Key('calendar-day-2026-12-5')), findsOneWidget);
        expect(find.byKey(const Key('calendar-day-2026-12-3')), findsOneWidget);
        expect(
          find.descendant(
            of: find.byType(HistoryScanCalendar),
            matching: find.text('3'),
          ),
          findsNothing,
        );
        expect(
          find.descendant(
            of: find.byType(HistoryScanCalendar),
            matching: find.text('5'),
          ),
          findsNothing,
        );
        expect(
          find.descendant(
            of: find.byType(HistoryScanCalendar),
            matching: find.text('4'),
          ),
          findsOneWidget,
        );

        // Month navigation arrows shift visible month backward and forward.
        await tester.tap(find.byKey(const Key('calendar-prev-month')));
        await tester.pumpAndSettle();
        expect(find.text('November 2026'), findsOneWidget);
        await tester.tap(find.byKey(const Key('calendar-next-month')));
        await tester.pumpAndSettle();
        expect(find.text('Desember 2026'), findsOneWidget);

        // Tap Dec 5 (which had 0 early_blight scans) -> switches back to gallery, resets class filter, filters both gallery & list to Dec 5 (2 scans).
        await tester.tap(find.byKey(const Key('calendar-day-2026-12-5')));
        await tester.pumpAndSettle();

        expect(find.text('Galeri foto scan'), findsOneWidget);
        expect(find.text('1 / 2'), findsOneWidget);

        // Date chip appears in filter strip; verify Dec 5 items in list after scrolling into view.
        final Finder dateChip = find.descendant(
          of: find.byType(ListView),
          matching: find.text('5 Des 2026'),
        );
        expect(dateChip, findsOneWidget);

        final Finder verticalScrollable = find.byType(Scrollable).first;
        await tester.scrollUntilVisible(
          find.byKey(const ValueKey<int>(3)),
          120,
          scrollable: verticalScrollable,
        );
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey<int>(4)), findsOneWidget);
        expect(find.byKey(const ValueKey<int>(3)), findsOneWidget);
        expect(find.byKey(const ValueKey<int>(2)), findsNothing);
        expect(find.byKey(const ValueKey<int>(1)), findsNothing);

        // Scroll back to date chip and tap to clear date filter -> restores all 4 scans.
        await tester.scrollUntilVisible(
          dateChip,
          -120,
          scrollable: verticalScrollable,
        );
        await tester.pumpAndSettle();
        await tester.tap(dateChip);
        await tester.pumpAndSettle();

        expect(find.text('1 / 4'), findsOneWidget);
      },
    );

    testWidgets(
      'fanned gallery preserves active index when scrolling past overlapping card threshold and toggling sections',
      (WidgetTester tester) async {
        final List<ScanRecord> fixtures = <ScanRecord>[
          for (int id = 6; id >= 1; id--)
            _makeRecord(
              id: id,
              classId: id.isEven ? 'healthy' : 'early_blight',
              createdAt: DateTime(2026, 12, 5, 8 + id, 0),
              score: 0.85,
            ),
        ];

        final _MockScanRepository repo = _MockScanRepository();
        when(() => repo.watchScans(classId: any(named: 'classId')))
            .thenAnswer((_) => Stream<List<ScanRecord>>.value(fixtures));

        await tester.pumpWidget(
          _buildHistoryHarness(repository: repo, onGoToScan: () {}),
        );
        await tester.pumpAndSettle();

        expect(find.text('1 / 6'), findsOneWidget);
        await tester.tap(find.byTooltip('Foto berikutnya'));
        await tester.pumpAndSettle();
        await tester.tap(find.byTooltip('Foto berikutnya'));
        await tester.pumpAndSettle();
        expect(find.text('3 / 6'), findsOneWidget);

        // Scroll far down past top < 48.0 overlapping deck trigger, then back up.
        final Finder verticalScrollable = find.byType(Scrollable).first;
        await tester.scrollUntilVisible(
          find.byKey(const ValueKey<int>(1)),
          180,
          scrollable: verticalScrollable,
        );
        await tester.pumpAndSettle();
        await tester.scrollUntilVisible(
          find.text('Galeri foto scan'),
          -180,
          scrollable: verticalScrollable,
        );
        await tester.pumpAndSettle();

        expect(find.text('3 / 6'), findsOneWidget);

        // Toggle to calendar and back to gallery -> active index stays 3 / 6.
        await tester.tap(
          find.byKey(const Key('history-gallery-calendar-toggle')),
        );
        await tester.pumpAndSettle();
        expect(find.text('Kalender scan'), findsOneWidget);

        await tester.tap(
          find.byKey(const Key('history-gallery-calendar-toggle')),
        );
        await tester.pumpAndSettle();
        expect(find.text('3 / 6'), findsOneWidget);

        final ProviderContainer container = ProviderScope.containerOf(
          tester.element(find.byType(HistoryScreen)),
        );
        expect(container.read(historyGalleryIndexProvider), 2);
      },
    );
  });
}
