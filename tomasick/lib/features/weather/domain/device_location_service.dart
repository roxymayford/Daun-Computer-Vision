/// Failure reasons when detecting coarse device location (`FR-31`, `NFR-02`).
enum DeviceLocationError {
  /// Location permission denied for this prompt.
  permissionDenied,

  /// Permission permanently denied; user must enable location in app settings.
  permissionDeniedForever,

  /// Device location service / GPS switch is turned off.
  serviceDisabled,

  /// Timeout or platform error when reading coarse coordinates.
  unavailable,
}

/// Outcome of requesting the device's coarse position.
class DeviceLocationResult {
  /// Successful rounded coordinates.
  const DeviceLocationResult.success({
    required this.latitude,
    required this.longitude,
  }) : error = null;

  /// Error result.
  const DeviceLocationResult.error(this.error)
    : latitude = null,
      longitude = null;

  /// Detected latitude, when successful.
  final double? latitude;

  /// Detected longitude, when successful.
  final double? longitude;

  /// Error code when detection failed.
  final DeviceLocationError? error;

  /// Whether coordinates are available.
  bool get isSuccess => error == null && latitude != null && longitude != null;
}

/// Abstraction over coarse Android location detection (`ACCESS_COARSE_LOCATION`).
abstract interface class DeviceLocationService {
  /// Requests coarse permission (never fine GPS) and reads approximate position.
  Future<DeviceLocationResult> detectCoarseLocation();

  /// Opens OS location service settings.
  Future<bool> openLocationSettings();

  /// Opens OS app permission settings.
  Future<bool> openAppSettings();
}
