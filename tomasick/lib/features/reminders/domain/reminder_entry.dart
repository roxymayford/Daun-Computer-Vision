/// Domain record for a local follow-up scan reminder (`DATA-MODEL.md` §1.5, `FR-30`).
class ReminderEntry {
  /// Creates a [ReminderEntry].
  const ReminderEntry({
    required this.id,
    required this.scanId,
    required this.fireAt,
    required this.done,
  });

  /// Primary key in `reminders` table (also used as Android notification ID).
  final int id;

  /// Linked `scans.id`.
  final int scanId;

  /// UTC timestamp when the notification is scheduled to fire.
  final DateTime fireAt;

  /// Whether this reminder has completed or expired.
  final bool done;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is ReminderEntry &&
        other.id == id &&
        other.scanId == scanId &&
        other.fireAt == fireAt &&
        other.done == done;
  }

  @override
  int get hashCode => Object.hash(id, scanId, fireAt, done);
}
