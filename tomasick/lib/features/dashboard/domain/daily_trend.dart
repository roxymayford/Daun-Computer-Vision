/// One local calendar day's healthy vs needs-attention scan counts (`FR-27`).
class DailyTrend {
  /// Creates a [DailyTrend] for [localDate] (midnight local date).
  const DailyTrend({
    required this.localDate,
    required this.healthyCount,
    required this.sickCount,
  });

  /// Local calendar date (hour/minute/second zeroed).
  final DateTime localDate;

  /// Number of confident healthy leaf scans on [localDate].
  final int healthyCount;

  /// Number of diseased or uncertain scans on [localDate].
  final int sickCount;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is DailyTrend &&
        other.localDate == localDate &&
        other.healthyCount == healthyCount &&
        other.sickCount == sickCount;
  }

  @override
  int get hashCode => Object.hash(localDate, healthyCount, sickCount);
}
