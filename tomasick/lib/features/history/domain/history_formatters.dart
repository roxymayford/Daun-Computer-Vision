const List<String> _indonesianShortMonths = <String>[
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'Mei',
  'Jun',
  'Jul',
  'Agu',
  'Sep',
  'Okt',
  'Nov',
  'Des',
];

const List<String> _indonesianFullMonths = <String>[
  'Januari',
  'Februari',
  'Maret',
  'April',
  'Mei',
  'Juni',
  'Juli',
  'Agustus',
  'September',
  'Oktober',
  'November',
  'Desember',
];

/// Formats a byte count into readable Indonesian storage units (`0 B`, `512 B`, `124 KB`, `3,4 MB`).
String formatStorageBytes(int bytes) {
  if (bytes <= 0) return '0 B';
  if (bytes < 1024) return '$bytes B';

  const int bytesPerMb = 1024 * 1024;
  const int bytesPerGb = bytesPerMb * 1024;

  if (bytes < bytesPerMb) {
    final int kb = (bytes / 1024).round();
    if (kb < 1024) {
      return '$kb KB';
    }
  }
  if (bytes < bytesPerGb) {
    final String mb = (bytes / bytesPerMb)
        .toStringAsFixed(1)
        .replaceAll('.', ',');
    return '$mb MB';
  }
  final String gb = (bytes / bytesPerGb)
      .toStringAsFixed(1)
      .replaceAll('.', ',');
  return '$gb GB';
}

/// Formats a UTC [DateTime] into concise local Indonesian date/time (`5 Des 2026, 14:30`).
String formatIndonesianDateTime(DateTime utcDateTime) {
  final DateTime local = utcDateTime.toLocal();
  final String month = _indonesianShortMonths[local.month - 1];
  final String hour = local.hour.toString().padLeft(2, '0');
  final String minute = local.minute.toString().padLeft(2, '0');
  return '${local.day} $month ${local.year}, $hour:$minute';
}

const List<String> _indonesianShortWeekdays = <String>[
  'Sen',
  'Sel',
  'Rab',
  'Kam',
  'Jum',
  'Sab',
  'Min',
];

/// Formats a UTC [DateTime] into a concise Indonesian date (`5 Des 2026`).
String formatIndonesianShortDate(DateTime utcDateTime) {
  final DateTime local = utcDateTime.toLocal();
  final String month = _indonesianShortMonths[local.month - 1];
  return '${local.day} $month ${local.year}';
}

/// Formats a local [DateTime] into a 3-letter Indonesian weekday (`Sen`..`Min`).
String formatIndonesianShortWeekday(DateTime localDate) {
  return _indonesianShortWeekdays[localDate.weekday - 1];
}

/// Formats a calendar month header in Indonesian (`Desember 2026`).
String formatIndonesianMonthYear(int year, int month) {
  final String monthName = _indonesianFullMonths[month - 1];
  return '$monthName $year';
}

/// Formats a local day into full Indonesian date (`5 Desember 2026`).
String formatIndonesianFullDayMonth(DateTime localDay) {
  final DateTime local = localDay.toLocal();
  final String monthName = _indonesianFullMonths[local.month - 1];
  return '${local.day} $monthName ${local.year}';
}

/// Formats a local day into concise Indonesian date (`5 Des 2026`).
String formatIndonesianShortLocalDate(DateTime localDay) {
  final DateTime local = localDay.toLocal();
  final String monthName = _indonesianShortMonths[local.month - 1];
  return '${local.day} $monthName ${local.year}';
}
