import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:image/image.dart' as img;
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:tomasick/app/l10n/app_l10n.dart';
import 'package:tomasick/app/router.dart';
import 'package:tomasick/core/config/app_config.dart';
import 'package:tomasick/core/config/app_config_provider.dart';
import 'package:tomasick/core/detection/confidence_tier.dart';
import 'package:tomasick/core/detection/scan_summary.dart';
import 'package:tomasick/core/errors/failure.dart';
import 'package:tomasick/core/errors/result.dart';
import 'package:tomasick/core/storage/image_store.dart';
import 'package:tomasick/core/theme/app_theme.dart';
import 'package:tomasick/features/disease_info/presentation/disease_detail_screen.dart';
import 'package:tomasick/features/feedback/data/drift_feedback_repository.dart';
import 'package:tomasick/features/feedback/domain/feedback_entry.dart';
import 'package:tomasick/features/feedback/domain/feedback_repository.dart';
import 'package:tomasick/features/history/data/drift_scan_repository.dart';
import 'package:tomasick/features/history/domain/scan_record.dart';
import 'package:tomasick/features/history/domain/scan_repository.dart';
import 'package:tomasick/features/history/presentation/history_detail_screen.dart';
import 'package:tomasick/features/history/presentation/history_screen.dart';
import 'package:tomasick/features/locations/data/drift_location_repository.dart';
import 'package:tomasick/features/locations/domain/location_repository.dart';
import 'package:tomasick/features/locations/domain/location_tag.dart';
import 'package:tomasick/features/result/domain/still_scan_input.dart';
import 'package:tomasick/features/scan/presentation/widgets/detection_box_overlay.dart';

class _MockScanRepository extends Mock implements ScanRepository {}

class _MockFeedbackRepository extends Mock implements FeedbackRepository {}

class _InMemoryLocationRepository implements LocationRepository {
  _InMemoryLocationRepository([List<LocationTag>? initial])
    : _items = List<LocationTag>.of(initial ?? const <LocationTag>[]);

  final List<LocationTag> _items;
  final StreamController<void> _changes = StreamController<void>.broadcast();
  int _nextId = 100;

  void dispose() {
    if (!_changes.isClosed) {
      unawaited(_changes.close());
    }
  }

  @override
  Stream<List<LocationTag>> watchLocations() async* {
    yield List<LocationTag>.of(_items);
    await for (final void _ in _changes.stream) {
      yield List<LocationTag>.of(_items);
    }
  }

  @override
  Future<Result<List<LocationTag>, Failure>> getLocations() async =>
      Success<List<LocationTag>, Failure>(List<LocationTag>.of(_items));

  @override
  Future<Result<LocationTag, Failure>> createLocation(String name) async {
    final LocationTag created = LocationTag(
      id: _nextId++,
      name: name.trim(),
      createdAt: DateTime.utc(2026, 12, 5),
    );
    _items.add(created);
    _changes.add(null);
    return Success<LocationTag, Failure>(created);
  }

  @override
  Future<Result<void, Failure>> renameLocation(int id, String name) async =>
      const Success<void, Failure>(null);

  @override
  Future<Result<void, Failure>> deleteLocation(int id) async =>
      const Success<void, Failure>(null);
}

/// In-memory [ScanRepository] backed by real JPEG files on disk so widget tests
/// can verify `TC-19` UI + filesystem deletion without Drift `FakeAsync` deadlocks.
class _StatefulFakeScanRepository implements ScanRepository {
  _StatefulFakeScanRepository({
    required this.baseDir,
    required List<ScanDetail> initialItems,
  }) : _items = List<ScanDetail>.of(initialItems);

  final Directory baseDir;
  final List<ScanDetail> _items;
  final StreamController<void> _changes = StreamController<void>.broadcast();

  int get totalBytes => _items.fold<int>(
    0,
    (int sum, ScanDetail item) => sum + item.scan.imageBytes,
  );

  void dispose() {
    if (!_changes.isClosed) {
      unawaited(_changes.close());
    }
  }

  List<ScanRecord> _orderedRecords(String? classId) {
    final Iterable<ScanRecord> records = _items.map((ScanDetail d) => d.scan);
    final List<ScanRecord> filtered = classId == null
        ? records.toList(growable: false)
        : records
              .where((ScanRecord r) => r.primaryClassId == classId)
              .toList(growable: false);
    filtered.sort(
      (ScanRecord a, ScanRecord b) => b.createdAt.compareTo(a.createdAt),
    );
    return filtered;
  }

  ScanDetail? _findDetail(int scanId) {
    for (final ScanDetail detail in _items) {
      if (detail.scan.id == scanId) return detail;
    }
    return null;
  }

  @override
  Stream<List<ScanRecord>> watchScans({String? classId}) async* {
    yield _orderedRecords(classId);
    await for (final void _ in _changes.stream) {
      yield _orderedRecords(classId);
    }
  }

  @override
  Stream<ScanDetail?> watchScanDetail(int scanId) async* {
    yield _findDetail(scanId);
    await for (final void _ in _changes.stream) {
      yield _findDetail(scanId);
    }
  }

  @override
  Future<Result<List<ScanRecord>, Failure>> getScans({String? classId}) async =>
      Success<List<ScanRecord>, Failure>(_orderedRecords(classId));

  @override
  Future<Result<ScanDetail?, Failure>> getScanDetail(int scanId) async =>
      Success<ScanDetail?, Failure>(_findDetail(scanId));

  @override
  Future<Result<void, Failure>> deleteScan(int scanId) async {
    final int index = _items.indexWhere((ScanDetail d) => d.scan.id == scanId);
    if (index < 0) {
      return const Err<void, Failure>(StorageFailure('Not found'));
    }
    final ScanRecord removed = _items.removeAt(index).scan;
    final File photo = File(removed.resolvedImagePath);
    final File thumb = File(removed.resolvedThumbPath);
    if (photo.existsSync()) photo.deleteSync();
    if (thumb.existsSync()) thumb.deleteSync();
    _changes.add(null);
    return const Success<void, Failure>(null);
  }

  @override
  Future<Result<void, Failure>> deleteAllScans() async {
    _items.clear();
    for (final String folder in const <String>['scans', 'thumbs', 'exports']) {
      final Directory dir = Directory(
        ImageStore.resolveAbsolutePath(baseDir.path, folder),
      );
      if (dir.existsSync()) {
        dir.deleteSync(recursive: true);
      }
    }
    _changes.add(null);
    return const Success<void, Failure>(null);
  }

  @override
  Future<Result<ScanRecord, Failure>> saveScan(SaveScanRequest request) {
    throw UnimplementedError();
  }

  @override
  Future<Result<int, Failure>> cleanupOrphanFiles() async =>
      const Success<int, Failure>(0);

  @override
  Future<Result<void, Failure>> markHandled(
    int scanId, {
    DateTime? handledAt,
  }) async {
    return _updateScan(
      scanId,
      (ScanRecord s) => ScanRecord(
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
        handledAt: (handledAt ?? DateTime.now()).toUtc(),
        locationId: s.locationId,
      ),
    );
  }

  @override
  Future<Result<void, Failure>> unmarkHandled(int scanId) async {
    return _updateScan(
      scanId,
      (ScanRecord s) => ScanRecord(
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
        handledAt: null,
        locationId: s.locationId,
      ),
    );
  }

  @override
  Future<Result<void, Failure>> setLocation(int scanId, int? locationId) async {
    return _updateScan(
      scanId,
      (ScanRecord s) => ScanRecord(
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
        handledAt: s.handledAt,
        locationId: locationId,
      ),
    );
  }

  Result<void, Failure> _updateScan(
    int scanId,
    ScanRecord Function(ScanRecord) transform,
  ) {
    final int index = _items.indexWhere((ScanDetail d) => d.scan.id == scanId);
    if (index < 0) {
      return const Err<void, Failure>(StorageFailure('Not found'));
    }
    final ScanDetail current = _items[index];
    _items[index] = ScanDetail(
      scan: transform(current.scan),
      detections: current.detections,
    );
    _changes.add(null);
    return const Success<void, Failure>(null);
  }
}

const AppConfig _testConfig = AppConfig(
  modelAsset: 'assets/models/best.tflite',
  modelVersion: 'yolo26n-E4_merged_640-e2e-w8a32-2026-12-05',
  pluginConfThreshold: 0.35,
  tierConfidentMin: 0.65,
  tierUncertainMin: 0.35,
  liveMaxFps: 10,
  liveStabilizerWindowMs: 1000,
  maxCandidates: 2,
);

Uint8List _sampleJpeg() {
  final img.Image canvas = img.Image(width: 320, height: 240);
  img.fill(canvas, color: img.ColorRgb8(70, 138, 60));
  return Uint8List.fromList(img.encodeJpg(canvas, quality: 85));
}

Future<void> _pumpUntilFound(WidgetTester tester, Finder finder) async {
  await tester.pump();
  for (int i = 0; i < 60; i++) {
    if (finder.evaluate().isNotEmpty &&
        find.byType(CircularProgressIndicator).evaluate().isEmpty) {
      break;
    }
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 25)),
    );
    await tester.pump();
  }
  await tester.pumpAndSettle();
}

Widget _buildDetailHarness({
  required ScanRepository repository,
  required String initialLocation,
  LocationRepository? locationRepository,
}) {
  final GoRouter router = GoRouter(
    initialLocation: initialLocation,
    routes: <RouteBase>[
      GoRoute(
        path: AppRoutes.history,
        builder: (_, _) => Scaffold(body: HistoryScreen(onGoToScan: () {})),
      ),
      GoRoute(
        path: AppRoutes.historyDetailPattern,
        builder: (_, GoRouterState state) {
          final int? scanId = int.tryParse(state.pathParameters['id'] ?? '');
          return HistoryDetailScreen(scanId: scanId);
        },
      ),
      GoRoute(
        path: AppRoutes.diseaseDetailPattern,
        builder: (_, GoRouterState state) =>
            DiseaseDetailScreen(classId: state.pathParameters['classId'] ?? ''),
      ),
    ],
  );

  final _MockFeedbackRepository feedbackRepo = _MockFeedbackRepository();
  when(() => feedbackRepo.watchFeedbackForScan(any()))
      .thenAnswer((_) => Stream<FeedbackEntry?>.value(null));

  return ProviderScope(
    overrides: [
      appConfigProvider.overrideWith((ref) => _testConfig),
      scanRepositoryProvider.overrideWithValue(repository),
      feedbackRepositoryProvider.overrideWithValue(feedbackRepo),
      if (locationRepository != null)
        locationRepositoryProvider.overrideWithValue(locationRepository),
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
  // FR-17, FR-18, TC-19 / SCR-06a
  group('SCR-06a HistoryDetailScreen', () {
    testWidgets(
      'renders stored image with bounding boxes, corrected badge, and navigates to SCR-05',
      (WidgetTester tester) async {
        final Directory tempDir = Directory.systemTemp.createTempSync(
          'tomasick_detail_',
        );
        addTearDown(() {
          if (tempDir.existsSync()) {
            tempDir.deleteSync(recursive: true);
          }
        });

        final File imgFile = File('${tempDir.path}/leaf.jpg');
        imgFile.writeAsBytesSync(_sampleJpeg());

        final ScanDetail detail = ScanDetail(
          scan: ScanRecord(
            id: 7,
            uuid: 'uuid-7',
            createdAt: DateTime.utc(2026, 12, 5, 10, 15),
            source: ScanSource.capture,
            imagePath: 'scans/2026/12/uuid-7.jpg',
            thumbPath: 'thumbs/uuid-7.jpg',
            resolvedImagePath: imgFile.path,
            resolvedThumbPath: imgFile.path,
            imageBytes: 4096,
            tier: ConfidenceTier.confident,
            primaryClassId: 'early_blight',
            primaryScore: 0.89,
            candidates: const <CandidateScore>[
              CandidateScore(classId: 'early_blight', score: 0.89),
            ],
            modelVersion: _testConfig.modelVersion,
            isCorrected: true,
          ),
          detections: const <StoredDetection>[
            StoredDetection(
              id: 1,
              classId: 'early_blight',
              score: 0.89,
              x1: 0.1,
              y1: 0.1,
              x2: 0.5,
              y2: 0.6,
            ),
            StoredDetection(
              id: 2,
              classId: 'healthy',
              score: 0.71,
              x1: 0.55,
              y1: 0.2,
              x2: 0.9,
              y2: 0.8,
            ),
          ],
        );

        final _MockScanRepository repo = _MockScanRepository();
        when(() => repo.watchScanDetail(7))
            .thenAnswer((_) => Stream<ScanDetail?>.value(detail));

        await tester.pumpWidget(
          _buildDetailHarness(
            repository: repo,
            initialLocation: AppRoutes.historyDetail(7),
          ),
        );
        await _pumpUntilFound(tester, find.byType(DetectionBoxOverlay));

        final DetectionBoxOverlay overlay = tester.widget<DetectionBoxOverlay>(
          find.byType(DetectionBoxOverlay),
        );
        expect(overlay.detections.length, 2);
        expect(find.text('Foto kamera'), findsOneWidget);
        expect(find.text('Dikoreksi'), findsOneWidget);
        expect(find.text('Bercak kering (early blight)'), findsOneWidget);
        expect(find.text('Tingkat keyakinan 89%'), findsOneWidget);

        await tester.ensureVisible(find.text('Lihat penanganan'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Lihat penanganan'));
        await tester.pumpAndSettle();
        expect(find.text('Info penyakit'), findsOneWidget);
        expect(find.text('Gejala'), findsOneWidget);
      },
    );

    testWidgets('renders uncertain candidates and navigates to SCR-05 on tap', (
      WidgetTester tester,
    ) async {
      final ScanDetail detail = ScanDetail(
        scan: ScanRecord(
          id: 9,
          uuid: 'uuid-9',
          createdAt: DateTime.utc(2026, 12, 5, 11, 0),
          source: ScanSource.gallery,
          imagePath: 'scans/2026/12/uuid-9.jpg',
          thumbPath: 'thumbs/uuid-9.jpg',
          resolvedImagePath: '/nonexistent/uuid-9.jpg',
          resolvedThumbPath: '/nonexistent/thumbs-uuid-9.jpg',
          imageBytes: 1024,
          tier: ConfidenceTier.uncertain,
          primaryClassId: 'target_spot',
          primaryScore: 0.54,
          candidates: const <CandidateScore>[
            CandidateScore(classId: 'target_spot', score: 0.54),
            CandidateScore(classId: 'septoria_spot', score: 0.44),
          ],
          modelVersion: _testConfig.modelVersion,
          isCorrected: false,
        ),
        detections: const <StoredDetection>[
          StoredDetection(
            id: 1,
            classId: 'target_spot',
            score: 0.54,
            x1: 0.1,
            y1: 0.1,
            x2: 0.5,
            y2: 0.5,
          ),
        ],
      );

      final _MockScanRepository repo = _MockScanRepository();
      when(() => repo.watchScanDetail(9))
          .thenAnswer((_) => Stream<ScanDetail?>.value(detail));

      await tester.pumpWidget(
        _buildDetailHarness(
          repository: repo,
          initialLocation: AppRoutes.historyDetail(9),
        ),
      );
      await _pumpUntilFound(tester, find.text('Kemungkinan kondisi daun'));

      expect(find.text('Dari galeri'), findsOneWidget);
      expect(find.text('Kemungkinan kondisi daun'), findsOneWidget);
      expect(find.text('Bercak target'), findsOneWidget);
      expect(find.text('Bercak septoria'), findsOneWidget);
      expect(
        find.text('Berkas foto tidak ditemukan di penyimpanan lokal.'),
        findsOneWidget,
      );

      await tester.tap(find.text('Bercak target'));
      await tester.pumpAndSettle();
      expect(find.text('Info penyakit'), findsOneWidget);
      expect(find.text('Target spot'), findsOneWidget);
    });

    testWidgets('shows graceful not-found state for invalid scan ID', (
      WidgetTester tester,
    ) async {
      final _MockScanRepository repo = _MockScanRepository();
      await tester.pumpWidget(
        _buildDetailHarness(
          repository: repo,
          initialLocation: '/history/not-a-number',
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Riwayat tidak ditemukan'), findsOneWidget);
      expect(find.text('Kembali'), findsOneWidget);
    });

    testWidgets(
      'TC-19: deleting one from SCR-06a and all from SCR-06 removes entries and files',
      (WidgetTester tester) async {
        final Directory tempDir = Directory.systemTemp.createTempSync(
          'tomasick_tc19_',
        );
        final Uint8List jpeg = _sampleJpeg();

        ScanDetail makeDetail({
          required int id,
          required String uuid,
          required String classId,
          required double score,
          required ScanSource source,
          required DateTime createdAt,
        }) {
          final String imgRel = 'scans/2026/12/$uuid.jpg';
          final String thumbRel = 'thumbs/$uuid.jpg';
          final File imgFile = File(
            ImageStore.resolveAbsolutePath(tempDir.path, imgRel),
          )..parent.createSync(recursive: true);
          imgFile.writeAsBytesSync(jpeg);
          final File thumbFile = File(
            ImageStore.resolveAbsolutePath(tempDir.path, thumbRel),
          )..parent.createSync(recursive: true);
          thumbFile.writeAsBytesSync(jpeg);

          return ScanDetail(
            scan: ScanRecord(
              id: id,
              uuid: uuid,
              createdAt: createdAt,
              source: source,
              imagePath: imgRel,
              thumbPath: thumbRel,
              resolvedImagePath: imgFile.path,
              resolvedThumbPath: thumbFile.path,
              imageBytes: jpeg.length * 2,
              tier: ConfidenceTier.confident,
              primaryClassId: classId,
              primaryScore: score,
              candidates: <CandidateScore>[
                CandidateScore(classId: classId, score: score),
              ],
              modelVersion: _testConfig.modelVersion,
              isCorrected: false,
            ),
            detections: <StoredDetection>[
              StoredDetection(
                id: id,
                classId: classId,
                score: score,
                x1: 0.1,
                y1: 0.1,
                x2: 0.5,
                y2: 0.5,
              ),
            ],
          );
        }

        final ScanDetail firstSaved = makeDetail(
          id: 1,
          uuid: 'tc19-1',
          classId: 'early_blight',
          score: 0.86,
          source: ScanSource.capture,
          createdAt: DateTime.utc(2026, 12, 5, 9, 0),
        );
        final ScanDetail secondSaved = makeDetail(
          id: 2,
          uuid: 'tc19-2',
          classId: 'healthy',
          score: 0.93,
          source: ScanSource.gallery,
          createdAt: DateTime.utc(2026, 12, 5, 10, 0),
        );

        final _StatefulFakeScanRepository repo = _StatefulFakeScanRepository(
          baseDir: tempDir,
          initialItems: <ScanDetail>[firstSaved, secondSaved],
        );

        addTearDown(() {
          repo.dispose();
          if (tempDir.existsSync()) {
            tempDir.deleteSync(recursive: true);
          }
        });

        await tester.pumpWidget(
          _buildDetailHarness(
            repository: repo,
            initialLocation: AppRoutes.history,
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('1 dari 2 daun tampak sehat'), findsOneWidget);

        // Open newest entry (secondSaved) in SCR-06a (scroll past enlarged gallery card).
        final Finder historyScrollable = find.byType(Scrollable).first;
        await tester.scrollUntilVisible(
          find.byKey(ValueKey<int>(secondSaved.scan.id)),
          120,
          scrollable: historyScrollable,
        );
        await tester.pumpAndSettle();
        expect(find.byKey(ValueKey<int>(secondSaved.scan.id)), findsOneWidget);
        await tester.tap(find.byKey(ValueKey<int>(secondSaved.scan.id)));
        await _pumpUntilFound(tester, find.text('Hapus riwayat'));

        expect(find.text('Hapus riwayat'), findsOneWidget);
        await tester.ensureVisible(find.text('Hapus riwayat'));
        await tester.tap(find.text('Hapus riwayat'));
        await tester.pumpAndSettle();

        expect(find.text('Hapus riwayat scan ini?'), findsOneWidget);
        await tester.tap(find.text('Hapus'));
        await tester.pumpAndSettle();

        // Back on SCR-06 with 1 remaining scan and secondSaved files deleted.
        expect(find.text('0 dari 1 daun tampak sehat'), findsOneWidget);
        final Finder returnScrollable = find.byType(Scrollable).first;
        await tester.scrollUntilVisible(
          find.byKey(ValueKey<int>(firstSaved.scan.id)),
          120,
          scrollable: returnScrollable,
        );
        await tester.pumpAndSettle();
        expect(find.byKey(ValueKey<int>(firstSaved.scan.id)), findsOneWidget);
        expect(find.byKey(ValueKey<int>(secondSaved.scan.id)), findsNothing);
        expect(File(secondSaved.scan.resolvedImagePath).existsSync(), isFalse);
        expect(File(secondSaved.scan.resolvedThumbPath).existsSync(), isFalse);
        expect(File(firstSaved.scan.resolvedImagePath).existsSync(), isTrue);
        expect(repo.totalBytes, firstSaved.scan.imageBytes);

        // Now delete all remaining history from SCR-06.
        await tester.scrollUntilVisible(
          find.byTooltip('Hapus semua riwayat'),
          -200,
          scrollable: returnScrollable,
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byTooltip('Hapus semua riwayat'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Hapus semua'));
        await tester.pumpAndSettle();

        expect(find.text('Belum ada riwayat scan'), findsOneWidget);
        expect(repo.totalBytes, 0);
        expect(File(firstSaved.scan.resolvedImagePath).existsSync(), isFalse);
        expect(File(firstSaved.scan.resolvedThumbPath).existsSync(), isFalse);
        expect(
          Directory(ImageStore.resolveAbsolutePath(tempDir.path, 'scans'))
              .existsSync(),
          isFalse,
        );
        expect(
          Directory(ImageStore.resolveAbsolutePath(tempDir.path, 'thumbs'))
              .existsSync(),
          isFalse,
        );
      },
    );

    testWidgets(
      'T6.6 & T6.8: marks/unmarks high-severity scan handled and assigns location tag via LocationPickerSheet',
      (WidgetTester tester) async {
        final Directory tempDir = Directory.systemTemp.createTempSync(
          'tomasick_handled_loc_',
        );
        final File imgFile = File('${tempDir.path}/leaf.jpg')
          ..writeAsBytesSync(_sampleJpeg());
        final ScanDetail detail = ScanDetail(
          scan: ScanRecord(
            id: 99,
            uuid: 'uuid-99',
            createdAt: DateTime.utc(2026, 12, 5, 11, 0),
            source: ScanSource.capture,
            imagePath: 'scans/2026/12/uuid-99.jpg',
            thumbPath: 'thumbs/uuid-99.jpg',
            resolvedImagePath: imgFile.path,
            resolvedThumbPath: imgFile.path,
            imageBytes: 2048,
            tier: ConfidenceTier.confident,
            primaryClassId: 'late_blight',
            primaryScore: 0.91,
            candidates: const <CandidateScore>[
              CandidateScore(classId: 'late_blight', score: 0.91),
            ],
            modelVersion: _testConfig.modelVersion,
            isCorrected: false,
          ),
          detections: const <StoredDetection>[],
        );

        final _StatefulFakeScanRepository scanRepo =
            _StatefulFakeScanRepository(
              baseDir: tempDir,
              initialItems: <ScanDetail>[detail],
            );
        final _InMemoryLocationRepository locRepo =
            _InMemoryLocationRepository();

        addTearDown(() {
          scanRepo.dispose();
          locRepo.dispose();
          if (tempDir.existsSync()) {
            tempDir.deleteSync(recursive: true);
          }
        });

        await tester.pumpWidget(
          _buildDetailHarness(
            repository: scanRepo,
            locationRepository: locRepo,
            initialLocation: AppRoutes.historyDetail(99),
          ),
        );
        await _pumpUntilFound(tester, find.text('Hawar daun (late blight)'));

        // Assign location via LocationPickerSheet.
        expect(find.text('Tambah lokasi'), findsOneWidget);
        await tester.tap(find.text('Tambah lokasi'));
        await tester.pumpAndSettle();

        await tester.enterText(find.byType(TextField), 'Bedeng B');
        await tester.tap(find.text('Tambah'));
        await tester.pumpAndSettle();
        expect(find.text('Lokasi: Bedeng B'), findsOneWidget);

        // Mark high-severity scan handled -> shows badge & unmark button.
        await tester.ensureVisible(find.text('Tandai sudah ditangani'));
        await tester.tap(find.text('Tandai sudah ditangani'));
        await tester.pumpAndSettle();

        expect(find.textContaining('Sudah ditangani'), findsOneWidget);
        expect(find.text('Batalkan tanda ditangani'), findsOneWidget);

        // Unmark handled -> returns to Tandai sudah ditangani button.
        await tester.ensureVisible(find.text('Batalkan tanda ditangani'));
        await tester.tap(find.text('Batalkan tanda ditangani'));
        await tester.pumpAndSettle();

        expect(find.textContaining('Sudah ditangani'), findsNothing);
        expect(find.text('Tandai sudah ditangani'), findsOneWidget);
      },
    );
  });
}
