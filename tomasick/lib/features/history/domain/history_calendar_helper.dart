import 'scan_record.dart';

/// Normalizes [dateTime] to local midnight (`DateTime(year, month, day)`).
DateTime localDayOf(DateTime dateTime) {
  final DateTime local = dateTime.toLocal();
  return DateTime(local.year, local.month, local.day);
}

/// Groups [scans] by their local calendar day while preserving input order
/// (newest-first when fed from [allHistoryScansProvider]).
Map<DateTime, List<ScanRecord>> groupScansByLocalDay(List<ScanRecord> scans) {
  final Map<DateTime, List<ScanRecord>> grouped =
      <DateTime, List<ScanRecord>>{};
  for (final ScanRecord scan in scans) {
    final DateTime day = localDayOf(scan.createdAt);
    grouped.putIfAbsent(day, () => <ScanRecord>[]).add(scan);
  }
  return grouped;
}

/// Returns the initial visible month (`DateTime(year, month)`) for the scan
/// calendar: the month of the newest scan, or [nowLocal]'s month when empty.
DateTime initialCalendarMonth(List<ScanRecord> scans, DateTime nowLocal) {
  if (scans.isEmpty) {
    final DateTime localNow = nowLocal.toLocal();
    return DateTime(localNow.year, localNow.month);
  }
  DateTime latest = scans.first.createdAt;
  for (int i = 1; i < scans.length; i++) {
    final DateTime candidate = scans[i].createdAt;
    if (candidate.isAfter(latest)) {
      latest = candidate;
    }
  }
  final DateTime localLatest = latest.toLocal();
  return DateTime(localLatest.year, localLatest.month);
}

/// Builds a Monday-first calendar grid for [year]/[month] padded with `null`
/// cells to complete 7-column weeks.
List<DateTime?> buildMonthGridCells(int year, int month) {
  final DateTime firstDay = DateTime(year, month, 1);
  final int leadingEmpty = firstDay.weekday - DateTime.monday;
  final int daysInMonth = DateTime(year, month + 1, 0).day;

  final List<DateTime?> cells = <DateTime?>[
    for (int i = 0; i < leadingEmpty; i++) null,
    for (int day = 1; day <= daysInMonth; day++) DateTime(year, month, day),
  ];

  final int remainder = cells.length % DateTime.daysPerWeek;
  if (remainder != 0) {
    final int trailingEmpty = DateTime.daysPerWeek - remainder;
    for (int i = 0; i < trailingEmpty; i++) {
      cells.add(null);
    }
  }
  return cells;
}
