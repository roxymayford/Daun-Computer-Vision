/// Permission state for scheduling local follow-up notifications (`FR-30`, `NFR-02`).
enum ReminderPermissionStatus {
  /// Notification permission granted.
  granted,

  /// Denied for now; system prompt may still be requested again.
  denied,

  /// Permanently denied; user must enable notifications in system settings.
  permanentlyDenied,
}
