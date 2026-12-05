import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:material_ui/material_ui.dart';
import 'package:tomasick/app/l10n/app_l10n.dart';
import 'package:tomasick/app/nav_branch.dart';
import 'package:tomasick/app/router.dart';
import 'package:tomasick/core/db/app_database.dart';
import 'package:tomasick/core/detection/confidence_tier.dart';
import 'package:tomasick/core/detection/detection.dart';
import 'package:tomasick/core/detection/live_detection.dart';
import 'package:tomasick/core/detection/scan_summary.dart';
import 'package:tomasick/core/errors/failure.dart';
import 'package:tomasick/core/errors/result.dart';
import 'package:tomasick/core/storage/image_store.dart';
import 'package:tomasick/core/theme/app_theme.dart';
import 'package:tomasick/features/history/data/drift_scan_repository.dart';
import 'package:tomasick/features/history/domain/scan_record.dart';
import 'package:tomasick/features/history/domain/scan_repository.dart';
import 'package:tomasick/features/reminders/data/drift_reminder_repository.dart';
import 'package:tomasick/features/reminders/domain/reminder_entry.dart';
import 'package:tomasick/features/reminders/domain/reminder_permission_status.dart';
import 'package:tomasick/features/reminders/domain/reminder_repository.dart';
import 'package:tomasick/features/reminders/domain/reminder_scheduler.dart';
import 'package:tomasick/features/reminders/presentation/reminder_providers.dart';
import 'package:tomasick/features/reminders/presentation/widgets/reminder_offer_card.dart';
import 'package:tomasick/features/result/domain/still_scan_input.dart';
import 'package:tomasick/main.dart';

class _ScheduledCall {
  _ScheduledCall({
    required this.reminderId,
    required this.scanId,
    required this.fireAt,
    required this.title,
    required this.body,
  });

  final int reminderId;
  final int scanId;
  final DateTime fireAt;
  final String title;
  final String body;
}

class _FakeReminderScheduler implements ReminderScheduler {
  _FakeReminderScheduler({
    this.launchScanId,
    this.permissionToReturn = ReminderPermissionStatus.granted,
  });

  int? launchScanId;
  ReminderPermissionStatus permissionToReturn;
  int requestPermissionCount = 0;
  int openSettingsCount = 0;
  int cancelAllCount = 0;
  final List<_ScheduledCall> scheduledCalls = <_ScheduledCall>[];
  final List<int> cancelledIds = <int>[];
  void Function(int scanId)? onTap;

  @override
  Future<void> initialize({
    required void Function(int scanId) onTapScanId,
  }) async {
    onTap = onTapScanId;
  }

  @override
  Future<int?> consumeLaunchScanId() async {
    final int? pending = launchScanId;
    launchScanId = null;
    return pending;
  }

  @override
  Future<ReminderPermissionStatus> requestPermission() async {
    requestPermissionCount++;
    return permissionToReturn;
  }

  @override
  Future<bool> openSettings() async {
    openSettingsCount++;
    return true;
  }

  @override
  Future<void> schedule({
    required int reminderId,
    required int scanId,
    required DateTime fireAt,
    required String title,
    required String body,
  }) async {
    scheduledCalls.add(
      _ScheduledCall(
        reminderId: reminderId,
        scanId: scanId,
        fireAt: fireAt,
        title: title,
        body: body,
      ),
    );
  }

  @override
  Future<void> cancel(int reminderId) async {
    cancelledIds.add(reminderId);
  }

  @override
  Future<void> cancelAll() async {
    cancelAllCount++;
  }
}

class _InMemoryReminderRepository implements ReminderRepository {
  _InMemoryReminderRepository(this.scheduler);

  final _FakeReminderScheduler scheduler;
  final Map<int, List<ReminderEntry>> _byScan = <int, List<ReminderEntry>>{};
  int _nextId = 1;

  @override
  Future<Result<ReminderEntry, Failure>> scheduleReminder({
    required int scanId,
    required Duration delay,
    required String title,
    required String body,
  }) async {
    await cancelForScan(scanId);
    final int id = _nextId++;
    final DateTime fireAt = DateTime.utc(2026, 12, 5, 10).add(delay);
    final ReminderEntry entry = ReminderEntry(
      id: id,
      scanId: scanId,
      fireAt: fireAt,
      done: false,
    );
    _byScan[scanId] = <ReminderEntry>[entry];
    await scheduler.schedule(
      reminderId: id,
      scanId: scanId,
      fireAt: fireAt,
      title: title,
      body: body,
    );
    return Success<ReminderEntry, Failure>(entry);
  }

  @override
  Future<Result<void, Failure>> cancelForScan(int scanId) async {
    final List<ReminderEntry> existing = _byScan.remove(scanId) ?? const [];
    for (final ReminderEntry entry in existing) {
      await scheduler.cancel(entry.id);
    }
    return const Success<void, Failure>(null);
  }

  @override
  Future<Result<void, Failure>> cancelAll() async {
    _byScan.clear();
    await scheduler.cancelAll();
    return const Success<void, Failure>(null);
  }

  @override
  Future<Result<int, Failure>> reconcileExpired() async =>
      const Success<int, Failure>(0);

  @override
  Future<Result<List<ReminderEntry>, Failure>> getForScan(int scanId) async =>
      Success<List<ReminderEntry>, Failure>(
        List<ReminderEntry>.of(_byScan[scanId] ?? const <ReminderEntry>[]),
      );
}

class _EmptyScanRepository implements ScanRepository {
  @override
  Stream<List<ScanRecord>> watchScans({String? classId}) =>
      Stream<List<ScanRecord>>.value(const <ScanRecord>[]);

  @override
  Future<Result<List<ScanRecord>, Failure>> getScans({String? classId}) async =>
      const Success<List<ScanRecord>, Failure>(<ScanRecord>[]);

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
  Future<Result<void, Failure>> markHandled(
    int scanId, {
    DateTime? handledAt,
  }) async => const Success<void, Failure>(null);

  @override
  Future<Result<void, Failure>> unmarkHandled(int scanId) async =>
      const Success<void, Failure>(null);

  @override
  Future<Result<void, Failure>> setLocation(
    int scanId,
    int? locationId,
  ) async => const Success<void, Failure>(null);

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

Uint8List _sampleJpeg() {
  final img.Image canvas = img.Image(width: 64, height: 64);
  img.fill(canvas, color: img.ColorRgb8(70, 120, 60));
  return Uint8List.fromList(img.encodeJpg(canvas, quality: 75));
}

Future<int> _insertSampleScan(DriftScanRepository scanRepo) async {
  final Result<ScanRecord, Failure> res = await scanRepo.saveScan(
    SaveScanRequest(
      imageBytes: _sampleJpeg(),
      source: ScanSource.capture,
      summary: const ScanSummary(
        tier: ConfidenceTier.confident,
        primaryClassId: 'late_blight',
        primaryScore: 0.9,
        candidates: <CandidateScore>[
          CandidateScore(classId: 'late_blight', score: 0.9),
        ],
      ),
      detections: const <Detection>[
        Detection(
          classId: 'late_blight',
          score: 0.9,
          box: BoxRect(left: 10, top: 10, right: 50, bottom: 50),
          normalizedBox: NormalizedBox(
            left: 0.15,
            top: 0.15,
            right: 0.8,
            bottom: 0.8,
          ),
        ),
      ],
      modelVersion: 'test',
    ),
  );
  return res.when(
    success: (ScanRecord rec) => rec.id,
    failure: (Failure f) => throw StateError(f.message),
  );
}

void main() {
  // TC-37 / FR-30
  group('TC-37 Reminders & Payload', () {
    test('formatReminderPayload and parseReminderPayload handle valid and invalid payloads', () {
      expect(formatReminderPayload(42), 'scan:42');
      expect(parseReminderPayload('scan:42'), 42);
      expect(parseReminderPayload(' 15 '), 15);
      expect(parseReminderPayload(null), isNull);
      expect(parseReminderPayload(''), isNull);
      expect(parseReminderPayload('scan:abc'), isNull);
      expect(parseReminderPayload('scan:-3'), isNull);
    });

    test('DriftReminderRepository schedules, replaces, cancels, and reconciles expired rows', () async {
      final Directory tempDir = await Directory.systemTemp.createTemp('rem_');
      final AppDatabase db = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(() async {
        await db.close();
        if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
      });

      final DriftScanRepository scanRepo = DriftScanRepository(
        db: db,
        imageStore: ImageStore(baseDirectoryProvider: () async => tempDir),
      );
      final int scanId = await _insertSampleScan(scanRepo);

      DateTime nowUtc = DateTime.utc(2026, 12, 5, 10, 0);
      final _FakeReminderScheduler scheduler = _FakeReminderScheduler();
      final DriftReminderRepository repo = DriftReminderRepository(
        db: db,
        scheduler: scheduler,
        nowProvider: () => nowUtc,
      );

      final Result<ReminderEntry, Failure> firstRes = await repo
          .scheduleReminder(
            scanId: scanId,
            delay: const Duration(days: 3),
            title: 'Cek ulang',
            body: 'Periksa tanaman',
          );
      final ReminderEntry first = firstRes.when(
        success: (ReminderEntry e) => e,
        failure: (Failure f) => throw StateError(f.message),
      );
      expect(first.scanId, scanId);
      expect(first.fireAt, DateTime.utc(2026, 12, 8, 10, 0));
      expect(scheduler.scheduledCalls.length, 1);

      // Rescheduling replaces previous reminder and cancels old OS alarm.
      final Result<ReminderEntry, Failure> secondRes = await repo
          .scheduleReminder(
            scanId: scanId,
            delay: const Duration(days: 7),
            title: 'Cek ulang',
            body: 'Periksa tanaman',
          );
      final ReminderEntry second = secondRes.when(
        success: (ReminderEntry e) => e,
        failure: (Failure f) => throw StateError(f.message),
      );
      expect(scheduler.cancelledIds, <int>[first.id]);
      expect(scheduler.scheduledCalls.length, 2);

      // Past-due reminders are marked done during startup reconciliation.
      nowUtc = DateTime.utc(2026, 12, 13, 12, 0);
      final Result<int, Failure> reconciled = await repo.reconcileExpired();
      expect(reconciled.when(success: (int c) => c, failure: (_) => -1), 1);
      final List<ReminderEntry> afterReconcile = (await repo.getForScan(scanId))
          .when(
            success: (List<ReminderEntry> rows) => rows,
            failure: (_) => const <ReminderEntry>[],
          );
      expect(afterReconcile.single.id, second.id);
      expect(afterReconcile.single.done, isTrue);

      // Cancel deletes rows and notifies scheduler.
      await repo.cancelForScan(scanId);
      expect(scheduler.cancelledIds, <int>[first.id, second.id]);
      final List<ReminderEntry> remaining = (await repo.getForScan(scanId))
          .when(
            success: (List<ReminderEntry> rows) => rows,
            failure: (_) => const <ReminderEntry>[],
          );
      expect(remaining, isEmpty);
    });

    testWidgets(
      'ReminderOfferCard schedules on grant, cancels, and offers settings when denied',
      (WidgetTester tester) async {
        const int scanId = 7;
        final _FakeReminderScheduler scheduler = _FakeReminderScheduler(
          permissionToReturn: ReminderPermissionStatus.denied,
        );
        final _InMemoryReminderRepository repo = _InMemoryReminderRepository(
          scheduler,
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              reminderSchedulerProvider.overrideWithValue(scheduler),
              reminderRepositoryProvider.overrideWithValue(repo),
            ],
            child: MaterialApp(
              theme: AppTheme.light,
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: appSupportedLocales,
              locale: const Locale('id'),
              home: Scaffold(
                body: Padding(
                  padding: const EdgeInsets.all(16),
                  child: ReminderOfferCard(
                    scanId: scanId,
                    classId: 'late_blight',
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Permission denied: inline message + settings CTA without loop.
        await tester.tap(find.text('Pasang pengingat'));
        await tester.pumpAndSettle();
        expect(find.text('Notifikasi mati.'), findsOneWidget);
        expect(find.text('Buka pengaturan'), findsOneWidget);
        await tester.tap(find.text('Buka pengaturan'));
        await tester.pumpAndSettle();
        expect(scheduler.openSettingsCount, 1);

        // Permission granted after changing day choice to 7 hari.
        scheduler.permissionToReturn = ReminderPermissionStatus.granted;
        await tester.tap(find.text('7 hari'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Pasang pengingat'));
        await tester.pumpAndSettle();

        expect(
          find.text('Pengingat dipasang untuk 7 hari lagi'),
          findsOneWidget,
        );
        expect(scheduler.scheduledCalls.single.scanId, scanId);

        // Cancel active reminder returns card to setup mode.
        await tester.tap(find.text('Batalkan'));
        await tester.pumpAndSettle();
        expect(find.text('Pasang pengingat'), findsOneWidget);
        expect(scheduler.cancelledIds.length, 1);
      },
    );

    testWidgets(
      'TomasickApp navigates cold-start and warm reminder taps to /home?highlight=scanId',
      (WidgetTester tester) async {
        final _FakeReminderScheduler scheduler = _FakeReminderScheduler(
          launchScanId: 17,
        );
        final StreamController<int> warmTapController =
            StreamController<int>.broadcast();
        addTearDown(warmTapController.close);
        final List<int?> seenHighlights = <int?>[];

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              onboardingDoneProvider.overrideWithValue(true),
              scanRepositoryProvider.overrideWithValue(_EmptyScanRepository()),
              reminderSchedulerProvider.overrideWithValue(scheduler),
              reminderTapStreamProvider.overrideWithValue(
                warmTapController.stream,
              ),
              dashboardScreenBuilderProvider.overrideWithValue((
                BuildContext _,
                int? highlightId,
              ) {
                seenHighlights.add(highlightId);
                return Center(child: Text('Home highlight=$highlightId'));
              }),
              scanScreenBuilderProvider.overrideWithValue(
                (_) => const Center(child: Text('Fake Scan Screen')),
              ),
            ],
            child: const TomasickApp(),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Home highlight=17'), findsOneWidget);

        // Switch to Tentang tab, then fire a warm notification tap for scan 88.
        await tester.tap(find.text('Tentang'));
        await tester.pumpAndSettle();
        final ProviderContainer container = tester.container();
        expect(container.read(activeNavBranchProvider), NavBranch.about);

        warmTapController.add(88);
        await tester.pumpAndSettle();

        expect(container.read(activeNavBranchProvider), NavBranch.home);
        expect(find.text('Home highlight=88'), findsOneWidget);
        expect(seenHighlights, containsAllInOrder(<int?>[17, 88]));
      },
    );
  });
}
