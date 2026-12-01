import 'package:geolocator/geolocator.dart';

enum CurrentLocationStatus {
  success,
  serviceDisabled,
  permissionDenied,
  permissionDeniedForever,
  error,
}

class CurrentLocationResult {
  final CurrentLocationStatus status;
  final double? latitude;
  final double? longitude;
  final String? errorMessage;

  const CurrentLocationResult({
    required this.status,
    this.latitude,
    this.longitude,
    this.errorMessage,
  });

  bool get isSuccess =>
      status == CurrentLocationStatus.success &&
      latitude != null &&
      longitude != null;
}

abstract class DeviceLocationProvider {
  Future<bool> isLocationServiceEnabled();
  Future<LocationPermission> checkPermission();
  Future<LocationPermission> requestPermission();
  Future<({double latitude, double longitude})> getCurrentPosition();
}

class GeolocatorDeviceLocationProvider implements DeviceLocationProvider {
  @override
  Future<bool> isLocationServiceEnabled() =>
      Geolocator.isLocationServiceEnabled();

  @override
  Future<LocationPermission> checkPermission() => Geolocator.checkPermission();

  @override
  Future<LocationPermission> requestPermission() =>
      Geolocator.requestPermission();

  @override
  Future<({double latitude, double longitude})> getCurrentPosition() async {
    final pos = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        timeLimit: Duration(seconds: 12),
      ),
    );
    return (latitude: pos.latitude, longitude: pos.longitude);
  }
}

class LocationService {
  final DeviceLocationProvider _provider;

  LocationService({DeviceLocationProvider? provider})
    : _provider = provider ?? GeolocatorDeviceLocationProvider();

  /// Requests permission ONLY when invoked by the user tapping "Use My Current Location".
  /// Never throws uncaught exceptions when GPS is off or permission is denied.
  Future<CurrentLocationResult> getCurrentLocation() async {
    try {
      final serviceEnabled = await _provider.isLocationServiceEnabled();
      if (!serviceEnabled) {
        return const CurrentLocationResult(
          status: CurrentLocationStatus.serviceDisabled,
        );
      }

      var permission = await _provider.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await _provider.requestPermission();
        if (permission == LocationPermission.denied) {
          return const CurrentLocationResult(
            status: CurrentLocationStatus.permissionDenied,
          );
        }
      }

      if (permission == LocationPermission.deniedForever) {
        return const CurrentLocationResult(
          status: CurrentLocationStatus.permissionDeniedForever,
        );
      }

      final coords = await _provider.getCurrentPosition();
      if (coords.latitude < -90 ||
          coords.latitude > 90 ||
          coords.longitude < -180 ||
          coords.longitude > 180) {
        return const CurrentLocationResult(
          status: CurrentLocationStatus.error,
          errorMessage: 'Invalid GPS coordinates received',
        );
      }

      return CurrentLocationResult(
        status: CurrentLocationStatus.success,
        latitude: coords.latitude,
        longitude: coords.longitude,
      );
    } catch (e) {
      return CurrentLocationResult(
        status: CurrentLocationStatus.error,
        errorMessage: e.toString(),
      );
    }
  }
}
