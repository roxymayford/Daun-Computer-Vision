/// Camera runtime permission states handled by `SCR-02` and `SCR-08`.
enum CameraPermissionState {
  /// Initial state before the first status check completes.
  unknown,

  /// Camera permission is granted.
  granted,

  /// Camera permission is denied, and the OS dialog can still be shown.
  denied,

  /// Camera permission is permanently denied; user must open OS settings.
  permanentlyDenied,
}
