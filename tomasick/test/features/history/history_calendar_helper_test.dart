import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:tomasick/core/detection/confidence_tier.dart';
import 'package:tomasick/core/detection/scan_summary.dart';
import 'package:tomasick/features/history/data/drift_scan_repository.dart';
import 'package:tomasick/features/history/domain/history_calendar_helper.dart';
import 'package:tomasick/features/history/domain/history_formatters.dart';
import 'package:tomasick/features/history/domain/scan_record.dart';
import 'package:tomasick/features/history/domain/scan_repository.dart';
import 'package:tomasick/features/history/presentation/history_providers.dart';
import 'package:tomasick/features/result/domain/still_scan_input.dart';

class _MockScanRepository extends Mock implements ScanRepository {}

ScanRecord _scan({
  required int id,
  required DateTime createdAt,
  String classId = 'healthy',
}) {
  return ScanRecord(
    id: id,
    uuid: 'uuid-$id',
    createdAt: createdAt,
    source: ScanSource.capture,
    imagePath: 'scans/uuid-$id.jpg',
    thumbPath: 'thumbs/uuid-$id.jpg',
    resolvedImagePath: '/nonexistent/scans/uuid-$id.jpg',
    resolvedThumbPath: '/nonexistent/thumbs/uuid-$id.jpg',
    imageBytes: 1024,
    tier: ConfidenceTier.confident,
    primaryClassId: classId,
    primaryScore: 0.9,
    candidates: <CandidateScore>[CandidateScore(classId: classId, score: 0.9)],
    modelVersion: 'yolo26n-test',
    isCorrected: false,
  );
}

void main() {
  group('history_calendar_helper', () {
    test('localDayOf strips time component in local timezone', () {
      final DateTime sample = DateTime(2026, 12, 5, 23, 59, 45);
      expect(localDayOf(sample), DateTime(2026, 12, 5));
    });

    test('groupScansByLocalDay groups scans and preserves order per day', () {
      final ScanRecord a = _scan(id: 3, createdAt: DateTime(2026, 12, 5, 18));
      final ScanRecord b = _scan(id: 2, createdAt: DateTime(2026, 12, 5, 9));
      final ScanRecord c = _scan(id: 1, createdAt: DateTime(2026, 12, 3, 12));

      final Map<DateTime, List<ScanRecord>> grouped = groupScansByLocalDay(
        <ScanRecord>[a, b, c],
      );

      expect(grouped.keys.toSet(), <DateTime>{
        DateTime(2026, 12, 5),
        DateTime(2026, 12, 3),
      });
      expect(grouped[DateTime(2026, 12, 5)]!.map((s) => s.id).toList(), <int>[
        3,
        2,
      ]);
      expect(grouped[DateTime(2026, 12, 3)]!.map((s) => s.id).toList(), <int>[
        1,
      ]);
    });

    test('initialCalendarMonth picks newest scan month or now when empty', () {
      final DateTime fallbackNow = DateTime(2026, 11, 10);
      expect(
        initialCalendarMonth(const <ScanRecord>[], fallbackNow),
        DateTime(2026, 11),
      );

      final List<ScanRecord> scans = <ScanRecord>[
        _scan(id: 1, createdAt: DateTime(2026, 10, 15, 8)),
        _scan(id: 2, createdAt: DateTime(2026, 12, 5, 14)),
      ];
      expect(initialCalendarMonth(scans, fallbackNow), DateTime(2026, 12));
    });

    test('buildMonthGridCells aligns Monday-first and pads complete weeks', () {
      // Dec 2026 starts on Tuesday (1 leading null) and has 31 days -> 35 cells.
      final List<DateTime?> dec2026 = buildMonthGridCells(2026, 12);
      expect(dec2026.length, 35);
      expect(dec2026.first, isNull);
      expect(dec2026[1], DateTime(2026, 12, 1));
      expect(dec2026[31], DateTime(2026, 12, 31));
      expect(dec2026.sublist(32), <DateTime?>[null, null, null]);

      // Feb 2021 started on Monday and had 28 days -> exact 28 cells.
      final List<DateTime?> feb2021 = buildMonthGridCells(2021, 2);
      expect(feb2021.length, 28);
      expect(feb2021.first, DateTime(2021, 2, 1));
      expect(feb2021.last, DateTime(2021, 2, 28));

      // Leap Feb 2024 has 29 days starting Thursday (3 leading nulls) -> 35 cells.
      final List<DateTime?> feb2024 = buildMonthGridCells(2024, 2);
      expect(feb2024.length, 35);
      expect(feb2024.whereType<DateTime>().length, 29);
    });

    test('Indonesian calendar formatters emit expected labels', () {
      expect(formatIndonesianMonthYear(2026, 12), 'Desember 2026');
      expect(
        formatIndonesianFullDayMonth(DateTime(2026, 12, 5)),
        '5 Desember 2026',
      );
      expect(
        formatIndonesianShortLocalDate(DateTime(2026, 12, 5)),
        '5 Des 2026',
      );
    });
  });

  group('HistoryFilterNotifier date filter', () {
    test('setDateFilter filters filteredHistoryScansProvider and supports clearing', () async {
      final List<ScanRecord> fixtures = <ScanRecord>[
        _scan(id: 3, createdAt: DateTime(2026, 12, 5, 16)),
        _scan(
          id: 2,
          createdAt: DateTime(2026, 12, 5, 9),
          classId: 'early_blight',
        ),
        _scan(id: 1, createdAt: DateTime(2026, 12, 3, 10)),
      ];
      final _MockScanRepository repo = _MockScanRepository();
      when(() => repo.watchScans(classId: any(named: 'classId')))
          .thenAnswer((_) => Stream<List<ScanRecord>>.value(fixtures));

      final ProviderContainer container = ProviderContainer(
        overrides: [scanRepositoryProvider.overrideWithValue(repo)],
      );
      addTearDown(container.dispose);

      container.listen(allHistoryScansProvider, (_, _) {});
      container.listen(filteredHistoryScansProvider, (_, _) {});
      await container.read(allHistoryScansProvider.future);

      expect(container.read(filteredHistoryScansProvider).value?.length, 3);

      container
          .read(historyFilterProvider.notifier)
          .setDateFilter(DateTime(2026, 12, 5, 22, 15));
      final HistoryFilter filter = container.read(historyFilterProvider);
      expect(filter.hasActiveFilter, isTrue);
      expect(filter.date, DateTime(2026, 12, 5));

      final List<ScanRecord> dec5 = container
          .read(filteredHistoryScansProvider)
          .value!;
      expect(dec5.map((s) => s.id).toList(), <int>[3, 2]);

      // Combined with class filter preserves date.
      container
          .read(historyFilterProvider.notifier)
          .setClassFilter('early_blight');
      final List<ScanRecord> dec5Early = container
          .read(filteredHistoryScansProvider)
          .value!;
      expect(dec5Early.map((s) => s.id).toList(), <int>[2]);

      // Clearing date filter keeps class filter.
      container.read(historyFilterProvider.notifier).setDateFilter(null);
      expect(
        container.read(filteredHistoryScansProvider).value!.map((s) => s.id),
        <int>[2],
      );

      // setDateFilter(resetOthers: true) clears class filter.
      container
          .read(historyFilterProvider.notifier)
          .setDateFilter(DateTime(2026, 12, 3), resetOthers: true);
      expect(container.read(historyFilterProvider).classId, isNull);
      expect(
        container.read(filteredHistoryScansProvider).value!.map((s) => s.id),
        <int>[1],
      );

      container.read(historyFilterProvider.notifier).clear();
      expect(container.read(historyFilterProvider).hasActiveFilter, isFalse);
      expect(container.read(filteredHistoryScansProvider).value?.length, 3);
    });
  });
}
