import 'package:dio/dio.dart';

import 'package:market_space/features/locations/domain/models/location_model.dart';

abstract class ReverseGeocodingService {
  Future<LocationModel?> reverseGeocode({
    required double latitude,
    required double longitude,
    String languageCode = 'ar',
  });
}

abstract class GeocodingService {
  Future<List<LocationModel>> searchAddress({
    required String query,
    String languageCode = 'ar',
  });
}

/// OpenStreetMap Nominatim Geocoding & Reverse Geocoding implementation.
/// Requires no paid API key; degrades gracefully on timeout/offline.
class NominatimGeocodingService
    implements GeocodingService, ReverseGeocodingService {
  final Dio _dio;

  NominatimGeocodingService({Dio? dio})
    : _dio =
          dio ??
          Dio(
            BaseOptions(
              baseUrl: 'https://nominatim.openstreetmap.org',
              connectTimeout: const Duration(seconds: 8),
              receiveTimeout: const Duration(seconds: 8),
              headers: {
                'User-Agent': 'DealOneMarketplaceApp/1.0 (contact@dealone.eg)',
                'Accept': 'application/json',
              },
            ),
          );

  @override
  Future<LocationModel?> reverseGeocode({
    required double latitude,
    required double longitude,
    String languageCode = 'ar',
  }) async {
    try {
      final response = await _dio.get<dynamic>(
        '/reverse',
        queryParameters: {
          'format': 'jsonv2',
          'lat': latitude.toStringAsFixed(6),
          'lon': longitude.toStringAsFixed(6),
          'addressdetails': 1,
          'accept-language': languageCode,
        },
      );
      final data = response.data;
      if (data is! Map) return null;
      return _parseNominatimPlace(
        Map<String, dynamic>.from(data),
        fallbackLat: latitude,
        fallbackLng: longitude,
        source: LocationInputMode.map,
      );
    } catch (_) {
      return null;
    }
  }

  @override
  Future<List<LocationModel>> searchAddress({
    required String query,
    String languageCode = 'ar',
  }) async {
    final trimmed = query.trim();
    if (trimmed.length < 2) return const [];
    try {
      final response = await _dio.get<dynamic>(
        '/search',
        queryParameters: {
          'format': 'jsonv2',
          'q': trimmed,
          'countrycodes': 'eg',
          'addressdetails': 1,
          'limit': 6,
          'accept-language': languageCode,
        },
      );
      final data = response.data;
      if (data is! List) return const [];
      return data
          .whereType<Map>()
          .map(
            (item) => _parseNominatimPlace(
              Map<String, dynamic>.from(item),
              source: LocationInputMode.map,
            ),
          )
          .where((loc) => loc.hasValidCoordinates)
          .toList();
    } catch (_) {
      return const [];
    }
  }

  LocationModel _parseNominatimPlace(
    Map<String, dynamic> map, {
    double? fallbackLat,
    double? fallbackLng,
    required LocationInputMode source,
  }) {
    final address = map['address'] is Map
        ? Map<String, dynamic>.from(map['address'] as Map)
        : <String, dynamic>{};

    final lat = double.tryParse(map['lat']?.toString() ?? '') ?? fallbackLat;
    final lng = double.tryParse(map['lon']?.toString() ?? '') ?? fallbackLng;

    final country = address['country']?.toString().trim() ?? 'Egypt';
    final governorate =
        (address['state'] ?? address['region'] ?? address['province'])
            ?.toString()
            .trim();
    final city =
        (address['city'] ??
                address['town'] ??
                address['municipality'] ??
                address['county'])
            ?.toString()
            .trim();
    final district =
        (address['suburb'] ??
                address['neighbourhood'] ??
                address['quarter'] ??
                address['city_district'] ??
                address['village'])
            ?.toString()
            .trim();
    final street =
        (address['road'] ?? address['street'] ?? address['pedestrian'])
            ?.toString()
            .trim();
    final displayName = map['display_name']?.toString().trim();
    final placeId = map['place_id'] != null
        ? 'osm-${map['place_id']}'
        : null;

    return LocationModel(
      country: country.isNotEmpty ? country : 'Egypt',
      governorate: governorate?.isNotEmpty == true ? governorate : null,
      city: city?.isNotEmpty == true ? city : null,
      district: district?.isNotEmpty == true ? district : null,
      street: street?.isNotEmpty == true ? street : null,
      fullAddress: displayName?.isNotEmpty == true ? displayName : null,
      latitude: lat,
      longitude: lng,
      placeId: placeId,
      source: source,
    );
  }
}
