import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:market_space/core/providers/core_providers.dart';
import 'package:market_space/features/locations/data/repositories/locations_repository_impl.dart';
import 'package:market_space/features/locations/data/services/geocoding_service.dart';
import 'package:market_space/features/locations/data/services/location_service.dart';
import 'package:market_space/features/locations/domain/entities/location_entity.dart';
import 'package:market_space/features/locations/domain/repositories/locations_repository.dart';

final locationServiceProvider = Provider<LocationService>((ref) {
  return LocationService();
});

final nominatimServiceProvider = Provider<NominatimGeocodingService>((ref) {
  return NominatimGeocodingService();
});

final geocodingServiceProvider = Provider<GeocodingService>((ref) {
  return ref.watch(nominatimServiceProvider);
});

final reverseGeocodingServiceProvider = Provider<ReverseGeocodingService>((ref) {
  return ref.watch(nominatimServiceProvider);
});

final locationsRepositoryProvider = Provider<LocationsRepository>((ref) {
  final apiClient = ref.watch(apiClientProvider);
  return LocationsRepositoryImpl(apiClient: apiClient);
});

final governoratesProvider = FutureProvider<List<GovernorateEntity>>((ref) async {
  final repository = ref.watch(locationsRepositoryProvider);
  return repository.getGovernorates();
});

final cityAreasFamily = FutureProvider.family<List<AreaEntity>, int>((ref, cityId) async {
  final repository = ref.watch(locationsRepositoryProvider);
  return repository.getAreasForCity(cityId);
});

final selectedGovernorateProvider = StateProvider<GovernorateEntity?>((ref) => null);
final selectedCityProvider = StateProvider<CityEntity?>((ref) => null);
final selectedAreaProvider = StateProvider<AreaEntity?>((ref) => null);

class DeviceLocationDetectionState {
  final bool isDetecting;
  final bool hasAttempted;
  final String? detectedLabel;
  final CurrentLocationStatus? lastStatus;

  const DeviceLocationDetectionState({
    this.isDetecting = false,
    this.hasAttempted = false,
    this.detectedLabel,
    this.lastStatus,
  });

  DeviceLocationDetectionState copyWith({
    bool? isDetecting,
    bool? hasAttempted,
    String? detectedLabel,
    bool clearDetectedLabel = false,
    CurrentLocationStatus? lastStatus,
  }) {
    return DeviceLocationDetectionState(
      isDetecting: isDetecting ?? this.isDetecting,
      hasAttempted: hasAttempted ?? this.hasAttempted,
      detectedLabel: clearDetectedLabel
          ? null
          : (detectedLabel ?? this.detectedLabel),
      lastStatus: lastStatus ?? this.lastStatus,
    );
  }
}

class DeviceLocationController
    extends StateNotifier<DeviceLocationDetectionState> {
  final Ref _ref;
  bool _inFlight = false;

  DeviceLocationController(this._ref)
    : super(const DeviceLocationDetectionState());

  Future<void> detectIfNeeded({required String languageCode}) async {
    if (state.hasAttempted || _inFlight) return;
    if (_ref.read(selectedGovernorateProvider) != null) {
      state = state.copyWith(hasAttempted: true);
      return;
    }
    await detectNow(languageCode: languageCode);
  }

  Future<bool> detectNow({required String languageCode}) async {
    if (_inFlight) return false;
    _inFlight = true;
    state = state.copyWith(isDetecting: true, hasAttempted: true);

    try {
      final locationService = _ref.read(locationServiceProvider);
      final result = await locationService.getCurrentLocation();
      if (!result.isSuccess) {
        state = state.copyWith(
          isDetecting: false,
          lastStatus: result.status,
        );
        return false;
      }

      final reverseGeo = _ref.read(reverseGeocodingServiceProvider);
      final place = await reverseGeo.reverseGeocode(
        latitude: result.latitude!,
        longitude: result.longitude!,
        languageCode: languageCode,
      );

      if (place == null) {
        state = state.copyWith(
          isDetecting: false,
          lastStatus: CurrentLocationStatus.error,
        );
        return false;
      }

      final rawGov = place.governorate?.trim() ?? '';
      final rawCity = (place.city ?? place.district)?.trim() ?? '';
      final fallbackParts = [
        if (rawGov.isNotEmpty) _cleanAdminPrefix(rawGov),
        if (rawCity.isNotEmpty && rawCity != rawGov) _cleanAdminPrefix(rawCity),
      ];
      final fallbackLabel = fallbackParts.isNotEmpty
          ? fallbackParts.join(' - ')
          : place.fullAddress;

      // Match against backend governorates & cities when available.
      List<GovernorateEntity> governorates = const [];
      try {
        governorates = await _ref
            .read(governoratesProvider.future)
            .timeout(const Duration(seconds: 4));
      } catch (_) {
        // Offline or backend unavailable — keep fallback label from reverse geocoding.
      }

      final matchedGov = _matchGovernorate(governorates, rawGov, rawCity);
      if (matchedGov != null) {
        _ref.read(selectedGovernorateProvider.notifier).state = matchedGov;
        final matchedCity = _matchCity(matchedGov.cities, rawCity);
        _ref.read(selectedCityProvider.notifier).state = matchedCity;
        _ref.read(selectedAreaProvider.notifier).state = null;
      }

      state = state.copyWith(
        isDetecting: false,
        detectedLabel: fallbackLabel,
        lastStatus: CurrentLocationStatus.success,
      );
      return true;
    } catch (_) {
      state = state.copyWith(
        isDetecting: false,
        lastStatus: CurrentLocationStatus.error,
      );
      return false;
    } finally {
      _inFlight = false;
    }
  }

  static String _cleanAdminPrefix(String value) {
    return value
        .replaceFirst(RegExp(r'^(محافظة|مركز|قسم|مدينة)\s+'), '')
        .replaceFirst(RegExp(r'\s+Governorate$', caseSensitive: false), '')
        .trim();
  }

  static String _normalize(String value) {
    return _cleanAdminPrefix(value)
        .toLowerCase()
        .replaceAll(RegExp(r'[أإآ]'), 'ا')
        .replaceAll('ة', 'ه')
        .replaceAll('ى', 'ي')
        .replaceAll(RegExp(r'[\s\-_]+'), ' ')
        .trim();
  }

  static GovernorateEntity? _matchGovernorate(
    List<GovernorateEntity> governorates,
    String rawGov,
    String rawCity,
  ) {
    if (governorates.isEmpty) return null;
    final normGov = _normalize(rawGov);
    final normCity = _normalize(rawCity);

    for (final gov in governorates) {
      final ar = _normalize(gov.nameAr);
      final en = _normalize(gov.nameEn);
      if (normGov.isNotEmpty &&
          (ar == normGov ||
              en == normGov ||
              normGov.contains(ar) ||
              ar.contains(normGov) ||
              (en.isNotEmpty &&
                  (normGov.contains(en) || en.contains(normGov))))) {
        return gov;
      }
      if (normCity.isNotEmpty &&
          (ar == normCity ||
              en == normCity ||
              normCity.contains(ar) ||
              (en.isNotEmpty && normCity.contains(en)))) {
        return gov;
      }
    }
    return null;
  }

  static CityEntity? _matchCity(List<CityEntity> cities, String rawCity) {
    if (cities.isEmpty || rawCity.trim().isEmpty) return null;
    final normCity = _normalize(rawCity);
    for (final city in cities) {
      final ar = _normalize(city.nameAr);
      final en = _normalize(city.nameEn);
      if (ar == normCity ||
          en == normCity ||
          normCity.contains(ar) ||
          ar.contains(normCity) ||
          (en.isNotEmpty && (normCity.contains(en) || en.contains(normCity)))) {
        return city;
      }
    }
    return null;
  }
}

final deviceLocationDetectionProvider =
    StateNotifierProvider<DeviceLocationController, DeviceLocationDetectionState>(
      (ref) => DeviceLocationController(ref),
    );
