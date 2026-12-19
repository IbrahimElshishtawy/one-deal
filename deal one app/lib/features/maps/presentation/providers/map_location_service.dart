import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:market_space/features/maps/domain/entities/location_permission_state.dart';

/// Result returned by [MapLocationService.requestCurrentLocation].
class MapLocationRequestResult {
  final MapLocationPermissionStatus status;
  final LatLng? coordinates;
  final String? messageAr;
  final String? messageEn;

  const MapLocationRequestResult({
    required this.status,
    this.coordinates,
    this.messageAr,
    this.messageEn,
  });
}

/// Abstract location provider so location permission handling is cleanly
/// isolated, testable, and never blocks the app if permission is denied or
/// platform location services are unavailable.
abstract class MapLocationService {
  Future<MapLocationRequestResult> requestCurrentLocation();
}

/// Default implementation backed by `geolocator` (already a project dependency).
/// Requests the OS permission only when called, returns a fast last-known fix
/// when available, and never fabricates coordinates.
class PlatformMapLocationService implements MapLocationService {
  const PlatformMapLocationService();

  static const _denied = MapLocationRequestResult(
    status: MapLocationPermissionStatus.denied,
    messageAr: 'تم رفض صلاحية الموقع. يمكنك تصفح الخريطة والبحث يدوياً.',
    messageEn:
        'Location permission denied. You can still browse and search manually.',
  );

  static const _unavailable = MapLocationRequestResult(
    status: MapLocationPermissionStatus.unavailable,
    messageAr: 'خدمة الموقع (GPS) مغلقة على الجهاز — فعّلها لعرض الأقرب إليك.',
    messageEn: 'Location services are off — enable GPS to see nearby results.',
  );

  @override
  Future<MapLocationRequestResult> requestCurrentLocation() async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        return _unavailable;
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever ||
          permission == LocationPermission.unableToDetermine) {
        return _denied;
      }

      // Fast path: cached fix lets the map center instantly.
      final lastKnown = await Geolocator.getLastKnownPosition();
      if (lastKnown != null) {
        return MapLocationRequestResult(
          status: MapLocationPermissionStatus.granted,
          coordinates: LatLng(lastKnown.latitude, lastKnown.longitude),
        );
      }

      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.medium,
          timeLimit: Duration(seconds: 8),
        ),
      );
      return MapLocationRequestResult(
        status: MapLocationPermissionStatus.granted,
        coordinates: LatLng(pos.latitude, pos.longitude),
      );
    } catch (_) {
      return const MapLocationRequestResult(
        status: MapLocationPermissionStatus.denied,
        messageAr: 'تعذر الوصول إلى موقعك الحالي. يمكنك استخدام البحث اليدوي.',
        messageEn: 'Could not access your current location. You can continue with manual search.',
      );
    }
  }
}

final mapLocationServiceProvider = Provider<MapLocationService>((ref) {
  return const PlatformMapLocationService();
});
