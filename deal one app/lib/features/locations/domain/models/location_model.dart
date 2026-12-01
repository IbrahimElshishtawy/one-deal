import 'package:flutter/foundation.dart';

enum LocationInputMode { manual, map, gps }

@immutable
class LocationModel {
  final String country;
  final int? governorateId;
  final String? governorate;
  final int? cityId;
  final String? city;
  final String? areaId;
  final String? district;
  final String? street;
  final String? fullAddress;
  final double? latitude;
  final double? longitude;
  final String? placeId;
  final LocationInputMode source;

  const LocationModel({
    this.country = 'Egypt',
    this.governorateId,
    this.governorate,
    this.cityId,
    this.city,
    this.areaId,
    this.district,
    this.street,
    this.fullAddress,
    this.latitude,
    this.longitude,
    this.placeId,
    this.source = LocationInputMode.manual,
  });

  bool get hasCoordinates => latitude != null && longitude != null;

  bool get hasValidCoordinates =>
      latitude != null &&
      longitude != null &&
      !latitude!.isNaN &&
      !longitude!.isNaN &&
      latitude! >= -90.0 &&
      latitude! <= 90.0 &&
      longitude! >= -180.0 &&
      longitude! <= 180.0;

  bool get isEmpty =>
      (governorate == null || governorate!.trim().isEmpty) &&
      (city == null || city!.trim().isEmpty) &&
      (district == null || district!.trim().isEmpty) &&
      (street == null || street!.trim().isEmpty) &&
      (fullAddress == null || fullAddress!.trim().isEmpty) &&
      !hasValidCoordinates;

  String get displayAddress {
    if (fullAddress != null && fullAddress!.trim().isNotEmpty) {
      return fullAddress!.trim();
    }
    final parts = <String>[
      if (street != null && street!.trim().isNotEmpty) street!.trim(),
      if (district != null && district!.trim().isNotEmpty) district!.trim(),
      if (city != null && city!.trim().isNotEmpty) city!.trim(),
      if (governorate != null && governorate!.trim().isNotEmpty)
        governorate!.trim(),
    ];
    if (parts.isNotEmpty) return parts.join('، ');
    if (hasValidCoordinates) {
      return '${latitude!.toStringAsFixed(5)}, ${longitude!.toStringAsFixed(5)}';
    }
    return '';
  }

  Map<String, dynamic> toApiJson() {
    final addr = displayAddress;
    return {
      if (country.trim().isNotEmpty) 'country': country.trim(),
      if (governorate != null && governorate!.trim().isNotEmpty)
        'governorate': governorate!.trim(),
      if (city != null && city!.trim().isNotEmpty) 'city': city!.trim(),
      if (district != null && district!.trim().isNotEmpty)
        'district': district!.trim(),
      if (street != null && street!.trim().isNotEmpty) 'street': street!.trim(),
      if (addr.isNotEmpty) 'fullAddress': addr,
      if (hasValidCoordinates) 'latitude': latitude,
      if (hasValidCoordinates) 'longitude': longitude,
      if (placeId != null && placeId!.trim().isNotEmpty)
        'placeId': placeId!.trim(),
    };
  }

  LocationModel copyWith({
    String? country,
    int? governorateId,
    String? governorate,
    int? cityId,
    String? city,
    String? areaId,
    String? district,
    String? street,
    String? fullAddress,
    double? latitude,
    double? longitude,
    String? placeId,
    LocationInputMode? source,
    bool clearCoordinates = false,
    bool clearCity = false,
    bool clearArea = false,
  }) {
    return LocationModel(
      country: country ?? this.country,
      governorateId: governorateId ?? this.governorateId,
      governorate: governorate ?? this.governorate,
      cityId: clearCity ? null : (cityId ?? this.cityId),
      city: clearCity ? null : (city ?? this.city),
      areaId: clearArea ? null : (areaId ?? this.areaId),
      district: clearArea ? null : (district ?? this.district),
      street: street ?? this.street,
      fullAddress: fullAddress ?? this.fullAddress,
      latitude: clearCoordinates ? null : (latitude ?? this.latitude),
      longitude: clearCoordinates ? null : (longitude ?? this.longitude),
      placeId: clearCoordinates ? null : (placeId ?? this.placeId),
      source: source ?? this.source,
    );
  }
}
