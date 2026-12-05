import 'package:geolocator/geolocator.dart';

import '../../../core/logging/app_logger.dart';
import '../domain/device_location_service.dart';
import '../domain/weather_models.dart';

/// [DeviceLocationService] backed by `geolocator` using `LocationAccuracy.low`
/// (`ACCESS_COARSE_LOCATION` only, `NFR-02`).
class GeolocatorLocationService implements DeviceLocationService {
  /// Creates a [GeolocatorLocationService].
  const GeolocatorLocationService();

  @override
  Future<DeviceLocationResult> detectCoarseLocation() async {
    try {
      final bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        return const DeviceLocationResult.error(
          DeviceLocationError.serviceDisabled,
        );
      }

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.denied) {
        return const DeviceLocationResult.error(
          DeviceLocationError.permissionDenied,
        );
      }
      if (permission == LocationPermission.deniedForever) {
        return const DeviceLocationResult.error(
          DeviceLocationError.permissionDeniedForever,
        );
      }

      final Position? lastKnown = await Geolocator.getLastKnownPosition();
      if (lastKnown != null) {
        return DeviceLocationResult.success(
          latitude: roundWeatherCoordinate(lastKnown.latitude),
          longitude: roundWeatherCoordinate(lastKnown.longitude),
        );
      }

      final Position current = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.low,
          timeLimit: Duration(seconds: 6),
        ),
      );
      return DeviceLocationResult.success(
        latitude: roundWeatherCoordinate(current.latitude),
        longitude: roundWeatherCoordinate(current.longitude),
      );
    } catch (error, stackTrace) {
      AppLogger.root.warning(
        'Coarse device location detection failed',
        error,
        stackTrace,
      );
      return const DeviceLocationResult.error(DeviceLocationError.unavailable);
    }
  }

  @override
  Future<bool> openLocationSettings() => Geolocator.openLocationSettings();

  @override
  Future<bool> openAppSettings() => Geolocator.openAppSettings();
}
