import 'package:flutter_test/flutter_test.dart';
import 'package:tomasick/core/detection/confidence_tier.dart';
import 'package:tomasick/core/detection/scan_summary.dart';
import 'package:tomasick/features/dashboard/domain/daily_trend.dart';
import 'package:tomasick/features/dashboard/domain/dashboard_summary.dart';
import 'package:tomasick/features/disease_info/domain/disease_info.dart';
import 'package:tomasick/features/history/domain/scan_record.dart';
import 'package:tomasick/features/result/domain/still_scan_input.dart';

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
    resolvedImagePath: '/tmp/uuid-$id.jpg',
    resolvedThumbPath: '/tmp/t-uuid-$id.jpg',
    imageBytes: 1024,
    tier: tier,
    primaryClassId: classId,
    primaryScore: tier == ConfidenceTier.confident ? 0.88 : 0.49,
    candidates: const <CandidateScore>[],
    modelVersion: 'test-model',
    isCorrected: false,
    handledAt: handledAt,
    locationId: locationId,
  );
}

DiseaseSeverity _lookupSeverity(String classId) {
  return switch (classId) {
    'healthy' => DiseaseSeverity.none,
    'late_blight' ||
    'mosaic_virus' ||
    'yellow_leaf_curl' => DiseaseSeverity.high,
    _ => DiseaseSeverity.medium,
  };
}

void main() {
  // TC-31 / FR-25 / FR-27 / ADR-15
  group('TC-31 DashboardSummary & severityOf', () {
    test('handles empty scan list cleanly with 7 empty local day buckets', () {
      final DateTime now = DateTime(2026, 12, 5, 14, 0);
      final DashboardSummary summary = DashboardSummary.fromScans(
        const <ScanRecord>[],
        _lookupSeverity,
        now: now,
      );

      expect(summary.total, 0);
      expect(summary.healthy, 0);
      expect(summary.sick, 0);
      expect(summary.healthyRatio, 0.0);
      expect(summary.latest, isNull);
      expect(summary.needsAttention, isEmpty);
      expect(summary.topDiseases, isEmpty);
      expect(summary.trend7d.length, 7);
      expect(summary.trend7d.first.localDate, DateTime(2026, 11, 29));
      expect(summary.trend7d.last.localDate, DateTime(2026, 12, 5));
      for (final DailyTrend day in summary.trend7d) {
        expect(day.healthyCount, 0);
        expect(day.sickCount, 0);
      }
    });

    test('computes healthy ratio, uncertain -> sick, needsAttention excluding handled & uncertain, top 3, and local 7d trend', () {
      final DateTime localNow = DateTime(2026, 12, 5, 15, 0);

      final List<ScanRecord> scans = <ScanRecord>[
        // Confident healthy today.
        _scan(
          id: 1,
          classId: 'healthy',
          createdAt: DateTime(2026, 12, 5, 10, 0).toUtc(),
        ),
        // Uncertain healthy MUST be counted as sick ("perlu dicek"), matching HistoryStats.
        _scan(
          id: 2,
          classId: 'healthy',
          createdAt: DateTime(2026, 12, 5, 9, 0).toUtc(),
          tier: ConfidenceTier.uncertain,
        ),
        // Uncertain late_blight must NOT enter needsAttention or topDiseases.
        _scan(
          id: 3,
          classId: 'late_blight',
          createdAt: DateTime(2026, 12, 5, 8, 0).toUtc(),
          tier: ConfidenceTier.uncertain,
        ),
        // Confident high unhandled -> enters needsAttention.
        _scan(
          id: 4,
          classId: 'late_blight',
          createdAt: DateTime(2026, 12, 4, 18, 0).toUtc(),
        ),
        // Confident high ALREADY handled -> excluded from needsAttention, still counted in sick & topDiseases.
        _scan(
          id: 5,
          classId: 'mosaic_virus',
          createdAt: DateTime(2026, 12, 4, 12, 0).toUtc(),
          handledAt: DateTime.utc(2026, 12, 4, 15),
        ),
        // Confident high unhandled newer than id 4 -> newest first in needsAttention.
        _scan(
          id: 6,
          classId: 'yellow_leaf_curl',
          createdAt: DateTime(2026, 12, 5, 11, 30).toUtc(),
        ),
        // Medium diseases for topDiseases ranking.
        _scan(
          id: 7,
          classId: 'early_blight',
          createdAt: DateTime(2026, 12, 2, 14, 0).toUtc(),
        ),
        _scan(
          id: 8,
          classId: 'early_blight',
          createdAt: DateTime(2026, 12, 1, 14, 0).toUtc(),
        ),
        _scan(
          id: 9,
          classId: 'early_blight',
          createdAt: DateTime(2026, 11, 29, 0, 5).toUtc(),
        ),
        _scan(
          id: 10,
          classId: 'septoria_spot',
          createdAt: DateTime(2026, 11, 29, 23, 55).toUtc(),
        ),
        _scan(
          id: 11,
          classId: 'septoria_spot',
          createdAt: DateTime(2026, 11, 30, 8, 0).toUtc(),
        ),
        // Outside 7-day window (8 days ago): counted in total/topDiseases, omitted from 7d trend.
        _scan(
          id: 12,
          classId: 'bacterial_spot',
          createdAt: DateTime(2026, 11, 28, 23, 59).toUtc(),
        ),
      ];

      final DashboardSummary summary = DashboardSummary.fromScans(
        scans,
        _lookupSeverity,
        now: localNow,
      );

      expect(summary.total, 12);
      expect(summary.healthy, 1);
      expect(summary.sick, 11);
      expect(summary.healthyRatio, closeTo(1 / 12, 1e-6));
      expect(summary.latest?.id, 6);

      // needsAttention: only id 6 and id 4 (confident + high + unhandled), newest first.
      expect(summary.needsAttention.map((ScanRecord s) => s.id).toList(), <int>[
        6,
        4,
      ]);

      // topDiseases: early_blight (3), septoria_spot (2), then tie(1): alphabetical bacterial_spot.
      expect(summary.topDiseases, const <DiseaseCount>[
        DiseaseCount(classId: 'early_blight', count: 3),
        DiseaseCount(classId: 'septoria_spot', count: 2),
        DiseaseCount(classId: 'bacterial_spot', count: 1),
      ]);

      // trend7d covers 2026-11-29 .. 2026-12-05 in local timezone.
      expect(summary.trend7d.length, 7);
      // 2026-11-29: id 9 & id 10 (both sick)
      expect(
        summary.trend7d[0],
        DailyTrend(
          localDate: DateTime(2026, 11, 29),
          healthyCount: 0,
          sickCount: 2,
        ),
      );
      // 2026-12-03: empty day present with 0/0
      expect(
        summary.trend7d[4],
        DailyTrend(
          localDate: DateTime(2026, 12, 3),
          healthyCount: 0,
          sickCount: 0,
        ),
      );
      // 2026-12-05: id 1 healthy; id 2, 3, 6 sick
      expect(
        summary.trend7d[6],
        DailyTrend(
          localDate: DateTime(2026, 12, 5),
          healthyCount: 1,
          sickCount: 3,
        ),
      );
    });
  });
}
