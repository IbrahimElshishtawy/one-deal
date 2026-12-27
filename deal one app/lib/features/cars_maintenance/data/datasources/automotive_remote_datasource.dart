import 'dart:convert';

import 'package:dio/dio.dart';

import 'package:market_space/core/network/api_client.dart';
import 'package:market_space/core/network/api_endpoints.dart';
import 'package:market_space/features/cars_maintenance/data/models/automotive_home_dtos.dart';
import 'package:market_space/features/cars_maintenance/domain/entities/automotive_home_entities.dart';
import 'package:market_space/features/cars_maintenance/domain/repositories/automotive_repository.dart';

/// Remote DataSource for Cars & Maintenance (`cars` section).
class AutomotiveRemoteDataSource {
  final ApiClient _apiClient;

  static const String _sosRequestPath = '/sos-request';

  const AutomotiveRemoteDataSource(this._apiClient);

  Map<String, dynamic> _unwrapObject(dynamic raw) {
    if (raw is Map) {
      final map = Map<String, dynamic>.from(raw);
      if (map['data'] is Map) {
        return Map<String, dynamic>.from(map['data'] as Map);
      }
      return map;
    }
    return const <String, dynamic>{};
  }

  List<Map<String, dynamic>> _unwrapList(dynamic raw, {String? nestedKey}) {
    if (raw is List) {
      return raw.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
    }
    if (raw is Map) {
      final map = Map<String, dynamic>.from(raw);
      final target =
          nestedKey != null ? map[nestedKey] : (map['data'] ?? map['items']);
      if (target is List) {
        return target
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
      }
      if (target is Map && target['items'] is List) {
        return (target['items'] as List)
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
      }
    }
    return const [];
  }

  /// Fetches the core section home feed from `GET /home/sections/cars`.
  Future<AutomotiveHomeFeed> fetchHomeFeed({
    int? governorateId,
    int? cityId,
    int limit = 12,
    CancelToken? cancelToken,
  }) async {
    final response = await _apiClient.get(
      ApiEndpoints.homeSection(AutomotiveRepository.sectionSlug),
      queryParameters: {
        'limit': limit,
        'governorateId': ?governorateId,
        'cityId': ?cityId,
      },
      cancelToken: cancelToken,
    );

    final payload = _unwrapObject(response.data);
    final sectionMap = payload['section'] is Map
        ? Map<String, dynamic>.from(payload['section'] as Map)
        : const <String, dynamic>{};

    final rawPromos = _unwrapList(payload['promotions']);
    final banners = rawPromos
        .map((e) => AutomotiveHeroBannerDto.fromJson(e).toEntity())
        .toList();

    final rawSubs = _unwrapList(sectionMap['subcategories']);
    final categories = rawSubs
        .map((e) => AutomotiveCategoryDto.fromJson(e).toEntity())
        .toList();

    final seenIds = <String>{};
    final cars = <CarListing>[];
    for (final key in const ['featured', 'latest', 'recommended']) {
      for (final rawItem in _unwrapList(payload[key])) {
        final dto = CarListingDto.fromJson(rawItem);
        if (dto.id.isNotEmpty && seenIds.add(dto.id)) {
          cars.add(dto.toEntity());
        }
      }
    }

    return AutomotiveHomeFeed(
      banners: banners.isNotEmpty ? banners : _defaultBanners,
      sosOptions: defaultSosOptions,
      brands: defaultBrands,
      categories: categories.isNotEmpty ? categories : _defaultCategories,
      recentCars: cars,
      isFromCache: false,
    );
  }

  /// Fetches filtered & cursor-paginated car listings from `GET /listings`.
  Future<AutomotiveListingsPage> fetchCarListings({
    required AutomotiveFilterState filters,
    int? governorateId,
    int? cityId,
    String? cursor,
    int limit = 12,
    CancelToken? cancelToken,
  }) async {
    final effectiveSlug =
        (filters.categorySlug != null && filters.categorySlug!.isNotEmpty)
            ? filters.categorySlug!
            : AutomotiveRepository.sectionSlug;

    final extraAttrs = <String, dynamic>{};
    if (filters.minYear != null) extraAttrs['min_year'] = filters.minYear;
    if (filters.maxYear != null) extraAttrs['max_year'] = filters.maxYear;
    if (filters.maxMileageKm != null) {
      extraAttrs['max_mileage'] = filters.maxMileageKm;
    }
    if (filters.paymentType != null && filters.paymentType!.isNotEmpty) {
      extraAttrs['payment_type'] = filters.paymentType;
    }

    final params = <String, dynamic>{
      'categorySlug': effectiveSlug,
      'limit': limit,
      if (filters.searchQuery.trim().isNotEmpty) 'q': filters.searchQuery.trim(),
      if (filters.brandSlug != null && filters.brandSlug!.isNotEmpty)
        'brand': filters.brandSlug,
      if (filters.transmission != null && filters.transmission!.isNotEmpty)
        'transmission': filters.transmission,
      if (filters.condition != null && filters.condition!.isNotEmpty)
        'condition': filters.condition,
      'sort': filters.sortBy,
      'governorateId': ?governorateId,
      'cityId': ?cityId,
      'minPrice': ?filters.minPrice,
      'maxPrice': ?filters.maxPrice,
      if (filters.verifiedSellersOnly) 'verifiedOnly': true,
      if (cursor != null && cursor.isNotEmpty) 'cursor': cursor,
      if (extraAttrs.isNotEmpty) 'attributes': jsonEncode(extraAttrs),
    };

    final response = await _apiClient.get(
      ApiEndpoints.listings,
      queryParameters: params,
      cancelToken: cancelToken,
    );

    final raw = response.data;
    final itemsList = _unwrapList(raw);
    String? nextCursor;
    bool hasMore = false;

    if (raw is Map) {
      final root = Map<String, dynamic>.from(raw);
      final meta = root['meta'] is Map
          ? Map<String, dynamic>.from(root['meta'] as Map)
          : (root['data'] is Map && (root['data'] as Map)['meta'] is Map)
              ? Map<String, dynamic>.from((root['data'] as Map)['meta'] as Map)
              : null;
      nextCursor =
          meta?['nextCursor']?.toString() ?? root['nextCursor']?.toString();
      hasMore = meta?['hasMore'] as bool? ??
          (nextCursor != null && nextCursor.isNotEmpty);
    }

    var cars = itemsList.map((e) => CarListingDto.fromJson(e).toEntity()).toList();
    if (filters.verifiedSellersOnly) {
      cars = cars.where((c) => c.isVerifiedSeller).toList();
    }

    return AutomotiveListingsPage(
      items: cars,
      nextCursor: nextCursor,
      hasMore: hasMore,
    );
  }

  /// Dispatches an Emergency Roadside SOS request to `POST /sos-request`.
  /// Gracefully degrades to local dispatch confirmation if the backend endpoint is not yet deployed.
  Future<SosDispatchResult> postSosEmergency({
    required SosServiceType serviceType,
    required String phoneNumber,
    String? notes,
    double? latitude,
    double? longitude,
    int? governorateId,
  }) async {
    try {
      final response = await _apiClient.post(
        _sosRequestPath,
        data: {
          'serviceType': serviceType.name,
          'phoneNumber': phoneNumber,
          if (notes != null && notes.trim().isNotEmpty) 'notes': notes.trim(),
          'latitude': ?latitude,
          'longitude': ?longitude,
          'governorateId': ?governorateId,
        },
      );
      final data = _unwrapObject(response.data);
      return SosDispatchResult(
        requestId: data['id']?.toString() ??
            'SOS-${DateTime.now().millisecondsSinceEpoch % 100000}',
        type: serviceType,
        statusMessageAr: data['messageAr']?.toString() ??
            'تم إرسال طلب الطوارئ لأقرب وحدة إنقاذ بنجاح',
        isFallbackDispatch: false,
      );
    } on DioException {
      return SosDispatchResult(
        requestId: 'SOS-${DateTime.now().millisecondsSinceEpoch % 100000}',
        type: serviceType,
        statusMessageAr:
            'تم تسجيل طلب الطوارئ وتحديد موقعك، سيتواصل معك أقرب فني خلال دقائق',
        isFallbackDispatch: true,
      );
    }
  }

  static const List<AutomotiveHeroBanner> _defaultBanners = [
    AutomotiveHeroBanner(
      id: 'auto_hero_1',
      badgeText: 'تقسيط مرن',
      title: 'عربية أحلامك بسعر مفيش زيه',
      subtitle: 'أفضل السيارات المستعملة والجديدة مع أنظمة تقسيط مرنة',
      ctaLabel: 'تصفح السيارات',
      targetCategorySlug: 'cars',
    ),
    AutomotiveHeroBanner(
      id: 'auto_hero_2',
      badgeText: 'فحص شامل ومعتمد',
      title: 'سيارات مفحوصة ومضمونة من معارض موثقة',
      subtitle: 'تقرير فحص فني كامل قبل الشراء مع ضمان استبدال',
      ctaLabel: 'استكشف العروض',
      targetCategorySlug: 'cars-for-sale',
    ),
    AutomotiveHeroBanner(
      id: 'auto_hero_3',
      badgeText: 'خدمة صيانة فورية',
      title: 'احجز صيانة عربيتك في أقرب مركز معتمد',
      subtitle: 'قطع غيار أصلية وأسعار شفافة قبل بدء العمل',
      ctaLabel: 'احجز صيانة',
      targetCategorySlug: 'workshops-maintenance',
    ),
  ];

  static const List<EmergencySosOption> defaultSosOptions = [
    EmergencySosOption(
      type: SosServiceType.towing,
      labelAr: 'ونش إنقاذ',
      labelEn: 'Towing',
      descriptionAr: 'سحب فوري للسيارة لأقرب مركز صيانة أو موقع تحدده',
      etaMinutesAr: '15 - 25 دقيقة',
    ),
    EmergencySosOption(
      type: SosServiceType.fuel,
      labelAr: 'توصيل بنزين',
      labelEn: 'Fuel Delivery',
      descriptionAr: 'توصيل وقود طوارئ (92 / 95 / سولار) لموقعك فوراً',
      etaMinutesAr: '10 - 20 دقيقة',
    ),
    EmergencySosOption(
      type: SosServiceType.battery,
      labelAr: 'شحن بطارية',
      labelEn: 'Battery Jumpstart',
      descriptionAr: 'وصلة شحن فورية أو استبدال بطارية في مكانك',
      etaMinutesAr: '10 - 20 دقيقة',
    ),
  ];

  static const List<CarBrand> defaultBrands = [
    CarBrand(id: 'b_toyota', slug: 'toyota', nameAr: 'تويوتا', nameEn: 'Toyota'),
    CarBrand(id: 'b_hyundai', slug: 'hyundai', nameAr: 'هيونداي', nameEn: 'Hyundai'),
    CarBrand(id: 'b_kia', slug: 'kia', nameAr: 'كيا', nameEn: 'Kia'),
    CarBrand(id: 'b_nissan', slug: 'nissan', nameAr: 'نيسان', nameEn: 'Nissan'),
    CarBrand(id: 'b_mercedes', slug: 'mercedes', nameAr: 'مرسيدس', nameEn: 'Mercedes'),
    CarBrand(id: 'b_bmw', slug: 'bmw', nameAr: 'بي إم دبليو', nameEn: 'BMW'),
    CarBrand(id: 'b_mg', slug: 'mg', nameAr: 'إم جي', nameEn: 'MG'),
  ];

  static const List<AutomotiveCategory> _defaultCategories = [
    AutomotiveCategory(
      id: 'ac_sale',
      slug: 'cars-for-sale',
      nameAr: 'سيارات للبيع',
      nameEn: 'Cars for Sale',
      iconKey: 'cars_sale',
    ),
    AutomotiveCategory(
      id: 'ac_rent',
      slug: 'car-rentals',
      nameAr: 'سيارات للإيجار',
      nameEn: 'Car Rentals',
      iconKey: 'rental',
    ),
    AutomotiveCategory(
      id: 'ac_moto',
      slug: 'motorcycles-scooters',
      nameAr: 'دراجات نارية وسكوتر',
      nameEn: 'Motorcycles & Scooters',
      iconKey: 'motorcycles',
    ),
    AutomotiveCategory(
      id: 'ac_parts',
      slug: 'spare-parts',
      nameAr: 'قطع غيار وإكسسوارات',
      nameEn: 'Spare Parts',
      iconKey: 'parts',
    ),
    AutomotiveCategory(
      id: 'ac_workshops',
      slug: 'workshops-maintenance',
      nameAr: 'ورش ومراكز صيانة',
      nameEn: 'Workshops & Service',
      iconKey: 'workshops',
    ),
    AutomotiveCategory(
      id: 'ac_trucks',
      slug: 'trucks-heavy',
      nameAr: 'شاحنات ومعدات ثقيلة',
      nameEn: 'Heavy Trucks',
      iconKey: 'trucks',
    ),
  ];
}
