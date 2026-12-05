// ignore_for_file: deprecated_member_use

import 'package:material_ui/material_ui.dart' hide GlobalMaterialLocalizations;
import 'package:material_ui/material_ui.dart' as material_ui;
import 'package:cupertino_ui/cupertino_ui.dart' as cupertino_ui;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:market_space/features/listings/data/dto/listing_dto.dart';
import 'package:market_space/features/locations/data/services/geocoding_service.dart';
import 'package:market_space/features/locations/data/services/location_service.dart';
import 'package:market_space/features/locations/domain/entities/location_entity.dart';
import 'package:market_space/features/locations/domain/models/location_model.dart';
import 'package:market_space/features/locations/presentation/providers/locations_providers.dart';
import 'package:market_space/features/locations/presentation/widgets/location_picker_widget.dart';

class _FakeDeviceLocationProvider implements DeviceLocationProvider {
  bool serviceEnabled = true;
  LocationPermission permission = LocationPermission.whileInUse;
  LocationPermission requestResult = LocationPermission.whileInUse;
  double lat = 30.0444;
  double lng = 31.2357;

  @override
  Future<LocationPermission> checkPermission() async => permission;

  @override
  Future<({double latitude, double longitude})> getCurrentPosition() async =>
      (latitude: lat, longitude: lng);

  @override
  Future<bool> isLocationServiceEnabled() async => serviceEnabled;

  @override
  Future<LocationPermission> requestPermission() async => requestResult;
}

class _FailingReverseGeocodingService implements ReverseGeocodingService {
  @override
  Future<LocationModel?> reverseGeocode({
    required double latitude,
    required double longitude,
    String languageCode = 'ar',
  }) async => null;
}

void main() {
  group('LocationModel & DTO Serialization', () {
    test('validates coordinates and serializes structured location to backend JSON', () {
      const loc = LocationModel(
        country: 'Egypt',
        governorate: 'Cairo',
        city: 'New Cairo',
        district: 'Fifth Settlement',
        street: '90th Street',
        fullAddress: '90th Street, Fifth Settlement, New Cairo',
        latitude: 30.0292,
        longitude: 31.4913,
        placeId: 'osm-12345',
        source: LocationInputMode.map,
      );

      expect(loc.hasValidCoordinates, isTrue);
      final dto = CreateListingDto(
        categoryId: 'cat-1',
        cityId: 1,
        title: 'Apartment in New Cairo',
        description: 'Spacious apartment with direct street view.',
        price: 3500000,
        location: loc,
      );
      final json = dto.toJson();
      expect(json['latitude'], 30.0292);
      expect(json['longitude'], 31.4913);
      expect(json['governorate'], 'Cairo');
      expect(json['city'], 'New Cairo');
      expect(json['district'], 'Fifth Settlement');
      expect(json['street'], '90th Street');
      expect(json['placeId'], 'osm-12345');
    });

    test('rejects out-of-range coordinates from toApiJson', () {
      const invalid = LocationModel(
        latitude: 120.0,
        longitude: 250.0,
        fullAddress: 'Invalid point',
      );
      expect(invalid.hasValidCoordinates, isFalse);
      final json = invalid.toApiJson();
      expect(json.containsKey('latitude'), isFalse);
      expect(json.containsKey('longitude'), isFalse);
    });
  });

  group('LocationService GPS & Permission Handling', () {
    test(
      'returns current coordinates when GPS and permission are granted',
      () async {
        final provider = _FakeDeviceLocationProvider();
        final service = LocationService(provider: provider);
        final res = await service.getCurrentLocation();

        expect(res.isSuccess, isTrue);
        expect(res.latitude, 30.0444);
        expect(res.longitude, 31.2357);
      },
    );

    test('handles denied permission gracefully without crashing', () async {
      final provider = _FakeDeviceLocationProvider()
        ..permission = LocationPermission.denied
        ..requestResult = LocationPermission.denied;
      final service = LocationService(provider: provider);
      final res = await service.getCurrentLocation();

      expect(res.isSuccess, isFalse);
      expect(res.status, CurrentLocationStatus.permissionDenied);
    });

    test('handles disabled GPS service gracefully', () async {
      final provider = _FakeDeviceLocationProvider()..serviceEnabled = false;
      final service = LocationService(provider: provider);
      final res = await service.getCurrentLocation();

      expect(res.isSuccess, isFalse);
      expect(res.status, CurrentLocationStatus.serviceDisabled);
    });

    test('reverse geocoding failure returns null safely', () async {
      final rev = _FailingReverseGeocodingService();
      final res = await rev.reverseGeocode(latitude: 30.0, longitude: 31.2);
      expect(res, isNull);
    });
  });

  group('LocationPickerWidget UI', () {
    testWidgets('supports manual address entry, map button, and clear action', (
      tester,
    ) async {
      LocationModel current = const LocationModel(
        governorate: 'القاهرة',
        city: 'مدينة نصر',
        district: 'الحي السابع',
        street: 'شارع الطيران',
        latitude: 30.0561,
        longitude: 31.3301,
        source: LocationInputMode.map,
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            governoratesProvider.overrideWith(
              (ref) async => const [
                GovernorateEntity(
                  id: 1,
                  nameAr: 'القاهرة',
                  nameEn: 'Cairo',
                  slug: 'cairo',
                  cities: [
                    CityEntity(
                      id: 10,
                      governorateId: 1,
                      nameAr: 'مدينة نصر',
                      nameEn: 'Nasr City',
                      slug: 'nasr-city',
                    ),
                  ],
                ),
              ],
            ),
          ],
          child: MaterialApp(
            locale: const Locale('ar'),
            supportedLocales: const [Locale('ar'), Locale('en')],
            localizationsDelegates: [
              ...material_ui.GlobalMaterialLocalizations.delegates,
              cupertino_ui.GlobalCupertinoLocalizations.delegate,
            ],
            home: Scaffold(
              body: StatefulBuilder(
                builder: (context, setState) => SingleChildScrollView(
                  child: LocationPickerWidget(
                    title: 'موقع الإعلان',
                    value: current,
                    onChanged: (loc) => setState(() => current = loc),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('كتابة العنوان'), findsOneWidget);
      expect(find.text('تحديد من الخريطة'), findsOneWidget);
      expect(find.text('حدد الموقع على الخريطة'), findsOneWidget);
      expect(find.textContaining('30.05610'), findsOneWidget);

      // Clear location
      await tester.tap(find.byIcon(Icons.close_rounded));
      await tester.pumpAndSettle();
      expect(current.isEmpty, isTrue);
    });
  });
}
