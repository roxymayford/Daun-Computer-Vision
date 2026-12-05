import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:tomasick/app/l10n/app_l10n.dart';
import 'package:tomasick/app/nav_branch.dart';
import 'package:tomasick/app/router.dart';
import 'package:tomasick/core/detection/confidence_tier.dart';
import 'package:tomasick/core/detection/scan_summary.dart';
import 'package:tomasick/core/errors/failure.dart';
import 'package:tomasick/core/errors/result.dart';
import 'package:tomasick/core/theme/app_theme.dart';
import 'package:tomasick/core/widgets/overlapping_card_motion.dart';
import 'package:tomasick/features/dashboard/domain/daily_trend.dart';
import 'package:tomasick/features/dashboard/domain/dashboard_summary.dart';
import 'package:tomasick/features/dashboard/presentation/dashboard_providers.dart';
import 'package:tomasick/features/dashboard/presentation/dashboard_screen.dart';
import 'package:tomasick/features/dashboard/presentation/widgets/daily_tip_card.dart';
import 'package:tomasick/features/dashboard/presentation/widgets/dashboard_bento_kpi_row.dart';
import 'package:tomasick/features/dashboard/presentation/widgets/health_summary_card.dart';
import 'package:tomasick/features/dashboard/presentation/widgets/latest_scan_card.dart';
import 'package:tomasick/features/dashboard/presentation/widgets/needs_attention_section.dart';
import 'package:tomasick/features/dashboard/presentation/widgets/quick_actions_card.dart';
import 'package:tomasick/features/dashboard/presentation/widgets/top_diseases_card.dart';
import 'package:tomasick/features/dashboard/presentation/widgets/trend_7d_card.dart';
import 'package:tomasick/features/history/data/drift_scan_repository.dart';
import 'package:tomasick/features/history/domain/scan_record.dart';
import 'package:tomasick/features/history/domain/scan_repository.dart';
import 'package:tomasick/features/locations/data/drift_location_repository.dart';
import 'package:tomasick/features/locations/domain/location_repository.dart';
import 'package:tomasick/features/locations/domain/location_tag.dart';
import 'package:tomasick/features/result/domain/still_scan_input.dart';
import 'package:tomasick/features/scan/domain/camera_permission_repository.dart';
import 'package:tomasick/features/scan/domain/camera_permission_state.dart';
import 'package:tomasick/features/scan/presentation/camera_permission_controller.dart';
import 'package:tomasick/main.dart';

class _FakeScanRepository implements ScanRepository {
  _FakeScanRepository(List<ScanRecord> initial)
    : _items = List<ScanRecord>.of(initial);

  final List<ScanRecord> _items;
  final StreamController<void> _changes = StreamController<void>.broadcast();

  void replaceAll(List<ScanRecord> next) {
    _items
      ..clear()
      ..addAll(next);
    _changes.add(null);
  }

  void dispose() {
    if (!_changes.isClosed) {
      unawaited(_changes.close());
    }
  }

  List<ScanRecord> _sorted() {
    final List<ScanRecord> copy = List<ScanRecord>.of(
      _items,
    )..sort((ScanRecord a, ScanRecord b) => b.createdAt.compareTo(a.createdAt));
    return copy;
  }

  @override
  Stream<List<ScanRecord>> watchScans({String? classId}) async* {
    yield _sorted();
    await for (final void _ in _changes.stream) {
      yield _sorted();
    }
  }

  @override
  Future<Result<List<ScanRecord>, Failure>> getScans({String? classId}) async =>
      Success<List<ScanRecord>, Failure>(_sorted());

  @override
  Future<Result<void, Failure>> markHandled(
    int scanId, {
    DateTime? handledAt,
  }) async {
    final int idx = _items.indexWhere((ScanRecord s) => s.id == scanId);
    if (idx < 0) return const Err<void, Failure>(StorageFailure('Not found'));
    final ScanRecord s = _items[idx];
    _items[idx] = _copyScan(
      s,
      handledAt: (handledAt ?? DateTime.now()).toUtc(),
    );
    _changes.add(null);
    return const Success<void, Failure>(null);
  }

  @override
  Future<Result<void, Failure>> unmarkHandled(int scanId) async {
    final int idx = _items.indexWhere((ScanRecord s) => s.id == scanId);
    if (idx < 0) return const Err<void, Failure>(StorageFailure('Not found'));
    final ScanRecord s = _items[idx];
    _items[idx] = _copyScan(s, handledAt: null);
    _changes.add(null);
    return const Success<void, Failure>(null);
  }

  @override
  Future<Result<void, Failure>> setLocation(
    int scanId,
    int? locationId,
  ) async => const Success<void, Failure>(null);

  @override
  Future<Result<ScanRecord, Failure>> saveScan(SaveScanRequest request) =>
      throw UnimplementedError();

  @override
  Future<Result<ScanDetail?, Failure>> getScanDetail(int scanId) async =>
      const Success<ScanDetail?, Failure>(null);

  @override
  Stream<ScanDetail?> watchScanDetail(int scanId) =>
      Stream<ScanDetail?>.value(null);

  @override
  Future<Result<void, Failure>> deleteScan(int scanId) async =>
      const Success<void, Failure>(null);

  @override
  Future<Result<void, Failure>> deleteAllScans() async =>
      const Success<void, Failure>(null);

  @override
  Future<Result<int, Failure>> cleanupOrphanFiles() async =>
      const Success<int, Failure>(0);
}

class _FakeLocationRepository implements LocationRepository {
  _FakeLocationRepository(List<LocationTag> initial)
    : _items = List<LocationTag>.of(initial);

  final List<LocationTag> _items;

  @override
  Stream<List<LocationTag>> watchLocations() =>
      Stream<List<LocationTag>>.value(List<LocationTag>.of(_items));

  @override
  Future<Result<List<LocationTag>, Failure>> getLocations() async =>
      Success<List<LocationTag>, Failure>(List<LocationTag>.of(_items));

  @override
  Future<Result<LocationTag, Failure>> createLocation(String name) =>
      throw UnimplementedError();

  @override
  Future<Result<void, Failure>> renameLocation(int id, String name) =>
      throw UnimplementedError();

  @override
  Future<Result<void, Failure>> deleteLocation(int id) =>
      throw UnimplementedError();
}

class _MockPermissionRepo extends Mock implements CameraPermissionRepository {}

ScanRecord _copyScan(ScanRecord s, {required DateTime? handledAt}) {
  return ScanRecord(
    id: s.id,
    uuid: s.uuid,
    createdAt: s.createdAt,
    source: s.source,
    imagePath: s.imagePath,
    thumbPath: s.thumbPath,
    resolvedImagePath: s.resolvedImagePath,
    resolvedThumbPath: s.resolvedThumbPath,
    imageBytes: s.imageBytes,
    tier: s.tier,
    primaryClassId: s.primaryClassId,
    primaryScore: s.primaryScore,
    candidates: s.candidates,
    modelVersion: s.modelVersion,
    isCorrected: s.isCorrected,
    handledAt: handledAt,
    locationId: s.locationId,
  );
}

ScanRecord _scan({
  required int id,
  required String classId,
  required DateTime createdAt,
  ConfidenceTier tier = ConfidenceTier.confident,
  DateTime? handledAt,
  int? locationId,
}) {
  return ScanRecord(
    id: id,
    uuid: 'uuid-$id',
    createdAt: createdAt,
    source: ScanSource.capture,
    imagePath: 'scans/2026/12/uuid-$id.jpg',
    thumbPath: 'thumbs/uuid-$id.jpg',
    resolvedImagePath: '/nonexistent/uuid-$id.jpg',
    resolvedThumbPath: '/nonexistent/t-uuid-$id.jpg',
    imageBytes: 1024,
    tier: tier,
    primaryClassId: classId,
    primaryScore: 0.88,
    candidates: <CandidateScore>[CandidateScore(classId: classId, score: 0.88)],
    modelVersion: 'test',
    isCorrected: false,
    handledAt: handledAt,
    locationId: locationId,
  );
}

Widget _buildStandaloneDashboard({
  required ScanRepository scanRepo,
  required LocationRepository locationRepo,
}) {
  final GoRouter router = GoRouter(
    initialLocation: AppRoutes.home,
    routes: <RouteBase>[
      GoRoute(
        path: AppRoutes.home,
        builder: (_, _) => const Scaffold(body: DashboardScreen()),
      ),
      GoRoute(
        path: AppRoutes.historyDetailPattern,
        builder: (_, GoRouterState state) =>
            Scaffold(body: Text('Detail ${state.pathParameters['id']}')),
      ),
      GoRoute(
        path: AppRoutes.diseaseDetailPattern,
        builder: (_, GoRouterState state) =>
            Scaffold(body: Text('Disease ${state.pathParameters['classId']}')),
      ),
    ],
  );

  return ProviderScope(
    overrides: [
      scanRepositoryProvider.overrideWithValue(scanRepo),
      locationRepositoryProvider.overrideWithValue(locationRepo),
      dashboardNowProvider.overrideWithValue(() => DateTime(2026, 12, 5, 14)),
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
  // TC-32 & TC-36 / FR-25..29
  group('TC-32 / TC-36 DashboardScreen (SCR-12)', () {
    testWidgets(
      'new-user empty state hides stats while showing DailyTip and Quick Actions',
      (WidgetTester tester) async {
        final _FakeScanRepository scanRepo = _FakeScanRepository(
          const <ScanRecord>[],
        );
        final _FakeLocationRepository locRepo = _FakeLocationRepository(
          const <LocationTag>[],
        );
        addTearDown(scanRepo.dispose);

        await tester.pumpWidget(
          _buildStandaloneDashboard(scanRepo: scanRepo, locationRepo: locRepo),
        );
        await tester.pumpAndSettle();

        expect(find.text('Belum ada scan'), findsOneWidget);
        expect(find.text('Scan daun sekarang'), findsOneWidget);
        expect(find.byType(HealthSummaryCard), findsNothing);
        expect(find.byType(LatestScanCard), findsNothing);
        expect(find.byType(NeedsAttentionSection), findsNothing);
        expect(find.byType(Trend7dCard), findsNothing);
        expect(find.byType(TopDiseasesCard), findsNothing);

        await tester.scrollUntilVisible(find.byType(QuickActionsCard), 200);
        expect(find.byType(DailyTipCard), findsOneWidget);
        expect(find.byType(QuickActionsCard), findsOneWidget);
      },
    );

    testWidgets(
      'renders populated sections, green card when no high severity, marks handled with undo, and updates reactively on stream changes',
      (WidgetTester tester) async {
        final _FakeScanRepository scanRepo = _FakeScanRepository(<ScanRecord>[
          _scan(
            id: 1,
            classId: 'healthy',
            createdAt: DateTime(2026, 12, 5, 10).toUtc(),
          ),
          _scan(
            id: 2,
            classId: 'late_blight',
            createdAt: DateTime(2026, 12, 5, 9).toUtc(),
          ),
        ]);
        final _FakeLocationRepository locRepo = _FakeLocationRepository(
          const <LocationTag>[],
        );
        addTearDown(scanRepo.dispose);

        await tester.pumpWidget(
          _buildStandaloneDashboard(scanRepo: scanRepo, locationRepo: locRepo),
        );
        await tester.pumpAndSettle();

        expect(find.byType(HealthSummaryCard), findsOneWidget);
        expect(find.text('2 scan'), findsOneWidget);
        expect(find.byType(LatestScanCard), findsOneWidget);
        expect(find.byType(NeedsAttentionSection), findsOneWidget);
        expect(find.text('Tandai ditangani'), findsOneWidget);

        // Scroll down slightly so "Tandai ditangani" sits cleanly inside the 800x600 viewport
        // while keeping HealthSummaryCard & NeedsAttentionSection mounted.
        await tester.drag(find.byType(CustomScrollView), const Offset(0, -150));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Tandai ditangani'));
        await tester.pumpAndSettle();

        expect(find.text('Scan ditandai sudah ditangani.'), findsOneWidget);
        expect(find.text('Tidak ada yang perlu ditangani'), findsOneWidget);

        // Tap "Batalkan" -> item returns.
        await tester.tap(find.text('Batalkan'));
        await tester.pumpAndSettle();
        expect(find.text('Tandai ditangani'), findsOneWidget);

        // Stream pushes a 3rd scan -> count updates to 3 without restart.
        scanRepo.replaceAll(<ScanRecord>[
          _scan(
            id: 1,
            classId: 'healthy',
            createdAt: DateTime(2026, 12, 5, 10).toUtc(),
          ),
          _scan(
            id: 2,
            classId: 'late_blight',
            createdAt: DateTime(2026, 12, 5, 9).toUtc(),
          ),
          _scan(
            id: 3,
            classId: 'early_blight',
            createdAt: DateTime(2026, 12, 5, 11).toUtc(),
          ),
        ]);
        await tester.pumpAndSettle();

        expect(find.text('3 scan'), findsOneWidget);
        await tester.scrollUntilVisible(find.byType(TopDiseasesCard), 200);
        expect(find.byType(TopDiseasesCard), findsOneWidget);
      },
    );

    testWidgets(
      'TC-36: location filter chips filter summary counts across sections 1-5',
      (WidgetTester tester) async {
        final _FakeScanRepository scanRepo = _FakeScanRepository(<ScanRecord>[
          _scan(
            id: 1,
            classId: 'healthy',
            createdAt: DateTime(2026, 12, 5, 10).toUtc(),
            locationId: 10,
          ),
          _scan(
            id: 2,
            classId: 'late_blight',
            createdAt: DateTime(2026, 12, 5, 9).toUtc(),
            locationId: 10,
          ),
          _scan(
            id: 3,
            classId: 'early_blight',
            createdAt: DateTime(2026, 12, 5, 8).toUtc(),
            locationId: null,
          ),
        ]);
        final _FakeLocationRepository locRepo = _FakeLocationRepository(
          <LocationTag>[
            LocationTag(
              id: 10,
              name: 'Bedeng A',
              createdAt: DateTime.utc(2026, 12, 5),
            ),
          ],
        );
        addTearDown(scanRepo.dispose);

        await tester.pumpWidget(
          _buildStandaloneDashboard(scanRepo: scanRepo, locationRepo: locRepo),
        );
        await tester.pumpAndSettle();

        expect(find.text('3 scan'), findsOneWidget);
        expect(find.text('Bedeng A'), findsOneWidget);
        expect(find.text('Tanpa lokasi'), findsOneWidget);

        await tester.tap(find.text('Bedeng A'));
        await tester.pumpAndSettle();
        expect(find.text('2 scan'), findsOneWidget);

        await tester.tap(find.text('Tanpa lokasi'));
        await tester.pumpAndSettle();
        expect(find.text('1 scan'), findsOneWidget);
        expect(find.text('Tidak ada yang perlu ditangani'), findsOneWidget);
      },
    );

    testWidgets('Quick Action Scan switches shell to NavBranch.scan', (
      WidgetTester tester,
    ) async {
      final _FakeScanRepository scanRepo = _FakeScanRepository(
        const <ScanRecord>[],
      );
      final _FakeLocationRepository locRepo = _FakeLocationRepository(
        const <LocationTag>[],
      );
      final _MockPermissionRepo permRepo = _MockPermissionRepo();
      when(permRepo.checkStatus)
          .thenAnswer((_) async => CameraPermissionState.denied);
      addTearDown(scanRepo.dispose);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            onboardingDoneProvider.overrideWithValue(true),
            scanRepositoryProvider.overrideWithValue(scanRepo),
            locationRepositoryProvider.overrideWithValue(locRepo),
            cameraPermissionRepositoryProvider.overrideWithValue(permRepo),
            scanScreenBuilderProvider.overrideWithValue(
              (_) => const Center(child: Text('Fake Scan Screen')),
            ),
          ],
          child: const TomasickApp(),
        ),
      );
      await tester.pumpAndSettle();

      final ProviderContainer container = tester.container();
      expect(container.read(activeNavBranchProvider), NavBranch.home);

      final Finder quickScanFinder = find.descendant(
        of: find.byType(QuickActionsCard),
        matching: find.text('Scan'),
      );
      await tester.scrollUntilVisible(
        quickScanFinder,
        250,
        scrollable: find
            .descendant(
              of: find.byType(DashboardScreen),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await tester.ensureVisible(quickScanFinder);
      await tester.pumpAndSettle();
      await tester.tap(quickScanFinder);
      await tester.pumpAndSettle();

      expect(container.read(activeNavBranchProvider), NavBranch.scan);
      expect(find.text('Fake Scan Screen'), findsOneWidget);
    });

    testWidgets(
      'HealthSummaryCard dark Bento donut toggles center focus on breakdown tap',
      (WidgetTester tester) async {
        final DashboardSummary summary = DashboardSummary(
          total: 4,
          healthy: 3,
          sick: 1,
          latest: null,
          needsAttention: const <ScanRecord>[],
          trend7d: const <DailyTrend>[],
          topDiseases: const <DiseaseCount>[],
        );

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light,
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: appSupportedLocales,
            locale: const Locale('id'),
            home: Scaffold(body: HealthSummaryCard(summary: summary)),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Perlu dipantau'), findsOneWidget);
        expect(find.text('4 scan'), findsOneWidget);
        expect(find.text('75%'), findsOneWidget);
        expect(find.text('Daun sehat'), findsOneWidget);

        await tester.tap(find.text('Perlu dicek'));
        await tester.pumpAndSettle();

        expect(find.text('25%'), findsOneWidget);
        expect(find.text('Perlu dicek'), findsNWidgets(2));
      },
    );

    testWidgets(
      'Trend7dCard modern pill bar chart switches modes and shows day breakdown',
      (WidgetTester tester) async {
        final List<DailyTrend> trend = <DailyTrend>[
          for (int i = 0; i < 6; i++)
            DailyTrend(
              localDate: DateTime(2026, 11, 29 + i),
              healthyCount: i == 4 ? 2 : 0,
              sickCount: i == 4 ? 1 : 0,
            ),
          DailyTrend(
            localDate: DateTime(2026, 12, 5),
            healthyCount: 1,
            sickCount: 3,
          ),
        ];

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light,
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: appSupportedLocales,
            locale: const Locale('id'),
            home: Scaffold(body: Trend7dCard(trend7d: trend)),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          tester.widget<Text>(find.byKey(const Key('trend-mode-total'))).data,
          '7',
        );
        expect(find.textContaining('1 sehat, 3 perlu dicek'), findsOneWidget);

        await tester.tap(find.text('Sehat').first);
        await tester.pumpAndSettle();
        expect(
          tester.widget<Text>(find.byKey(const Key('trend-mode-total'))).data,
          '3',
        );

        await tester.tap(find.text('Perlu dicek').first);
        await tester.pumpAndSettle();
        expect(
          tester.widget<Text>(find.byKey(const Key('trend-mode-total'))).data,
          '4',
        );
      },
    );

    testWidgets(
      'DashboardBentoKpiRow renders healthy and attention tiles and triggers callbacks',
      (WidgetTester tester) async {
        bool healthyOpened = false;
        bool attentionOpened = false;
        final DashboardSummary summary = DashboardSummary(
          total: 3,
          healthy: 2,
          sick: 1,
          latest: null,
          needsAttention: <ScanRecord>[
            _scan(
              id: 2,
              classId: 'late_blight',
              createdAt: DateTime.utc(2026, 12, 5),
            ),
          ],
          trend7d: const <DailyTrend>[],
          topDiseases: const <DiseaseCount>[],
        );

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light,
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: appSupportedLocales,
            locale: const Locale('id'),
            home: Scaffold(
              body: DashboardBentoKpiRow(
                summary: summary,
                onOpenHealthy: () => healthyOpened = true,
                onOpenNeedsAttention: () => attentionOpened = true,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Hasil sehat'), findsOneWidget);
        expect(find.text('Risiko tinggi'), findsOneWidget);

        await tester.tap(find.text('Hasil sehat'));
        await tester.pump();
        await tester.tap(find.text('Risiko tinggi'));
        await tester.pump();

        expect(healthyOpened, isTrue);
        expect(attentionOpened, isTrue);
      },
    );

    testWidgets(
      'OverlappingDeckCard uses geometric motion without Opacity/FadeTransition and respects disableAnimations',
      (WidgetTester tester) async {
        await tester.pumpWidget(
          const MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(
                child: OverlappingDeckCard(
                  index: 1,
                  child: SizedBox(height: 120, child: Text('Kartu Bento')),
                ),
              ),
            ),
          ),
        );

        expect(
          find.descendant(
            of: find.byType(OverlappingDeckCard),
            matching: find.byType(Opacity),
          ),
          findsNothing,
        );
        expect(
          find.descendant(
            of: find.byType(OverlappingDeckCard),
            matching: find.byType(FadeTransition),
          ),
          findsNothing,
        );
        expect(
          find.descendant(
            of: find.byType(OverlappingDeckCard),
            matching: find.byType(AnimatedOpacity),
          ),
          findsNothing,
        );
        await tester.pumpAndSettle();
        expect(find.text('Kartu Bento'), findsOneWidget);

        await tester.pumpWidget(
          const MediaQuery(
            data: MediaQueryData(disableAnimations: true),
            child: MaterialApp(
              home: Scaffold(
                body: OverlappingDeckCard(
                  index: 2,
                  child: SizedBox(height: 120, child: Text('Tanpa Animasi')),
                ),
              ),
            ),
          ),
        );

        expect(
          find.descendant(
            of: find.byType(OverlappingDeckCard),
            matching: find.byType(Transform),
          ),
          findsNothing,
        );
        expect(find.text('Tanpa Animasi'), findsOneWidget);
      },
    );
  });
}
