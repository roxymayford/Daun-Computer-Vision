/// Category of an offline daily tip (`DATA-MODEL.md` §1.7, `FR-28`).
enum TipCategory {
  /// Leaf photography guidance.
  photo,

  /// Preventive tomato care guidance.
  care,
}

/// One daily tip loaded from `assets/data/tips.json` (`FR-28`).
class DailyTip {
  /// Creates a [DailyTip].
  const DailyTip({
    required this.id,
    required this.category,
    required this.text,
  });

  /// Stable tip identifier.
  final String id;

  /// Tip category (`photo` or `care`).
  final TipCategory category;

  /// Short practical Indonesian advice.
  final String text;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is DailyTip &&
        other.id == id &&
        other.category == category &&
        other.text == text;
  }

  @override
  int get hashCode => Object.hash(id, category, text);
}

/// Returns the 1-based day of the year (`1..366`) for [localDate].
int dayOfYear(DateTime localDate) {
  final DateTime target = DateTime.utc(
    localDate.year,
    localDate.month,
    localDate.day,
  );
  final DateTime jan1 = DateTime.utc(localDate.year, 1, 1);
  return target.difference(jan1).inDays + 1;
}

/// Picks one tip deterministically for [localNow]'s calendar date (`FR-28`).
DailyTip? pickDailyTip(List<DailyTip> tips, DateTime localNow) {
  if (tips.isEmpty) return null;
  final DateTime local = localNow.isUtc ? localNow.toLocal() : localNow;
  final int index = (dayOfYear(local) - 1) % tips.length;
  return tips[index];
}
