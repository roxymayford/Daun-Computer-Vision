import '../../../core/detection/class_ids.dart';
import '../../../core/detection/confidence_tier.dart';
import '../../history/domain/scan_record.dart';
import 'daily_trend.dart';
import 'scan_severity.dart';

/// Aggregated count for one detected disease class (`FR-25`).
class DiseaseCount {
  /// Creates a [DiseaseCount].
  const DiseaseCount({required this.classId, required this.count});

  /// Canonical disease `class_id`.
  final String classId;

  /// Total confident scan count for [classId].
  final int count;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is DiseaseCount &&
        other.classId == classId &&
        other.count == count;
  }

  @override
  int get hashCode => Object.hash(classId, count);
}

/// Pure-Dart summary driving `SCR-12` sections 1 through 5 (`FR-25..27`).
class DashboardSummary {
  /// Creates a [DashboardSummary].
  const DashboardSummary({
    required this.total,
    required this.healthy,
    required this.sick,
    required this.latest,
    required this.needsAttention,
    required this.trend7d,
    required this.topDiseases,
  });

  /// Empty summary state when there are no scans in scope.
  const DashboardSummary.empty({this.trend7d = const <DailyTrend>[]})
    : total = 0,
      healthy = 0,
      sick = 0,
      latest = null,
      needsAttention = const <ScanRecord>[],
      topDiseases = const <DiseaseCount>[];

  /// Computes dashboard metrics from [scans] using [lookup] and local [now].
  factory DashboardSummary.fromScans(
    List<ScanRecord> scans,
    DiseaseSeverityLookup lookup, {
    required DateTime now,
  }) {
    final DateTime localNow = now.toLocal();
    final DateTime today = DateTime(
      localNow.year,
      localNow.month,
      localNow.day,
    );
    final DateTime windowStart = DateTime(
      today.year,
      today.month,
      today.day - 6,
    );

    final Map<DateTime, ({int healthy, int sick})> countsByDay =
        <DateTime, ({int healthy, int sick})>{};
    final Map<String, int> diseaseCounts = <String, int>{};
    final List<ScanRecord> attention = <ScanRecord>[];

    final List<ScanRecord> sorted = List<ScanRecord>.of(scans)
      ..sort((ScanRecord a, ScanRecord b) {
        final int byTime = b.createdAt.compareTo(a.createdAt);
        return byTime != 0 ? byTime : b.id.compareTo(a.id);
      });

    int healthy = 0;
    for (final ScanRecord scan in sorted) {
      final ScanSeverity severity = severityOf(scan, lookup);
      final bool isHealthy = severity == ScanSeverity.healthy;
      if (isHealthy) {
        healthy++;
      }

      if (severity == ScanSeverity.high && !scan.isHandled) {
        attention.add(scan);
      }

      if (scan.tier == ConfidenceTier.confident &&
          !isHealthyClass(scan.primaryClassId)) {
        diseaseCounts[scan.primaryClassId] =
            (diseaseCounts[scan.primaryClassId] ?? 0) + 1;
      }

      final DateTime localScan = scan.createdAt.toLocal();
      final DateTime dayKey = DateTime(
        localScan.year,
        localScan.month,
        localScan.day,
      );
      if (!dayKey.isBefore(windowStart) && !dayKey.isAfter(today)) {
        final ({int healthy, int sick}) prev =
            countsByDay[dayKey] ?? (healthy: 0, sick: 0);
        countsByDay[dayKey] = (
          healthy: prev.healthy + (isHealthy ? 1 : 0),
          sick: prev.sick + (isHealthy ? 0 : 1),
        );
      }
    }

    final List<DailyTrend> trend = <DailyTrend>[
      for (int offset = 6; offset >= 0; offset--)
        () {
          final DateTime day = DateTime(
            today.year,
            today.month,
            today.day - offset,
          );
          final ({int healthy, int sick}) bucket =
              countsByDay[day] ?? (healthy: 0, sick: 0);
          return DailyTrend(
            localDate: day,
            healthyCount: bucket.healthy,
            sickCount: bucket.sick,
          );
        }(),
    ];

    final List<DiseaseCount> top =
        diseaseCounts.entries
            .map(
              (MapEntry<String, int> entry) =>
                  DiseaseCount(classId: entry.key, count: entry.value),
            )
            .toList(growable: false)
          ..sort((DiseaseCount a, DiseaseCount b) {
            final int byCount = b.count.compareTo(a.count);
            return byCount != 0 ? byCount : a.classId.compareTo(b.classId);
          });

    return DashboardSummary(
      total: sorted.length,
      healthy: healthy,
      sick: sorted.length - healthy,
      latest: sorted.isEmpty ? null : sorted.first,
      needsAttention: List<ScanRecord>.unmodifiable(attention),
      trend7d: List<DailyTrend>.unmodifiable(trend),
      topDiseases: List<DiseaseCount>.unmodifiable(top.take(3)),
    );
  }

  /// Total scan count in the active filter scope.
  final int total;

  /// Confident healthy leaf count.
  final int healthy;

  /// Diseased or uncertain scan count needing review (matches `HistoryStats`).
  final int sick;

  /// Most recent scan in scope, or `null` if none.
  final ScanRecord? latest;

  /// Confident high-severity unhandled scans ordered newest-first.
  final List<ScanRecord> needsAttention;

  /// Exactly 7 daily buckets ordered oldest to today in local device timezone.
  final List<DailyTrend> trend7d;

  /// Up to 3 most frequent confident disease classes.
  final List<DiseaseCount> topDiseases;

  /// Proportion of healthy scans in `[0.0, 1.0]`.
  double get healthyRatio => total == 0 ? 0.0 : healthy / total;
}
