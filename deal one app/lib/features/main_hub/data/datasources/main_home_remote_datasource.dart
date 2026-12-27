import 'package:dio/dio.dart';

import 'package:market_space/core/network/api_client.dart';
import 'package:market_space/core/network/api_endpoints.dart';
import 'package:market_space/core/routing/route_names.dart';
import 'package:market_space/features/main_hub/data/models/main_home_dtos.dart';
import 'package:market_space/features/main_hub/domain/entities/main_home_entities.dart';

/// Remote DataSource for the Flagship Main Super-App Home Screen.
class MainHomeRemoteDataSource {
  final ApiClient _apiClient;

  const MainHomeRemoteDataSource(this._apiClient);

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

  /// Fetches the Main Home feed from `GET /home`.
  Future<MainHomeFeed> fetchMainHomeFeed({
    int? governorateId,
    int? cityId,
    int limit = 12,
    CancelToken? cancelToken,
  }) async {
    final response = await _apiClient.get(
      ApiEndpoints.home,
      queryParameters: {
        'limit': limit,
        'governorateId': ?governorateId,
        'cityId': ?cityId,
      },
      cancelToken: cancelToken,
    );

    final payload = _unwrapObject(response.data);
    final rawPromos = _unwrapList(payload['promotions']);
    final banners = rawPromos
        .map((e) => MainHomeHeroBannerDto.fromJson(e).toEntity())
        .toList();

    final seenIds = <String>{};
    final listings = <GlobalListingItem>[];
    for (final key in const ['latest', 'featured', 'recommended']) {
      for (final rawItem in _unwrapList(payload[key])) {
        final dto = GlobalListingItemDto.fromJson(rawItem);
        if (dto.id.isNotEmpty && seenIds.add(dto.id)) {
          listings.add(dto.toEntity());
        }
      }
    }

    return MainHomeFeed(
      banners: banners.isNotEmpty ? banners : _defaultBanners,
      sections: defaultSections,
      verificationBanner: const VerificationBannerConfig(),
      latestListings: listings,
      isFromCache: false,
    );
  }

  /// Fetches filtered & cursor-paginated global listings from `GET /listings`.
  Future<GlobalListingsPage> fetchGlobalListings({
    required GlobalFilterState filters,
    int? governorateId,
    int? cityId,
    String? cursor,
    int limit = 12,
    CancelToken? cancelToken,
  }) async {
    final params = <String, dynamic>{
      'limit': limit,
      if (filters.sectionSlug != null && filters.sectionSlug!.isNotEmpty)
        'categorySlug': filters.sectionSlug,
      if (filters.searchQuery.trim().isNotEmpty) 'q': filters.searchQuery.trim(),
      'sort': filters.sortBy,
      'governorateId': ?governorateId,
      'cityId': ?cityId,
      'minPrice': ?filters.minPrice,
      'maxPrice': ?filters.maxPrice,
      if (filters.verifiedSellersOnly) 'verifiedOnly': true,
      if (cursor != null && cursor.isNotEmpty) 'cursor': cursor,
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

    var items = itemsList
        .map((e) => GlobalListingItemDto.fromJson(e).toEntity())
        .toList();
    if (filters.verifiedSellersOnly) {
      items = items.where((e) => e.isVerifiedSeller).toList();
    }

    return GlobalListingsPage(
      items: items,
      nextCursor: nextCursor,
      hasMore: hasMore,
    );
  }

  static const List<MainHomeHeroBanner> _defaultBanners = [
    MainHomeHeroBanner(
      id: 'main_hero_real_estate',
      badgeText: 'عقارات موثقة',
      title: 'اكتشف أفضل العقارات الموثقة في مصر',
      subtitle: 'شقق وفلل بمعاينات مباشرة وتواصل فوري مع المالك أو المطور',
      ctaLabel: 'تصفح العقارات',
      targetRoute: RouteNames.realEstate,
    ),
    MainHomeHeroBanner(
      id: 'main_hero_cars',
      badgeText: 'سيارات مفحوصة',
      title: 'عربية أحلامك بأفضل أنظمة التقسيط',
      subtitle: 'معارض موثقة وتقارير فحص فني معتمدة قبل الشراء',
      ctaLabel: 'تصفح السيارات',
      targetRoute: RouteNames.cars,
    ),
    MainHomeHeroBanner(
      id: 'main_hero_materials',
      badgeText: 'مواد البناء والتأسيس',
      title: 'اطلب مقايسة مشروعك من أقرب الموردين',
      subtitle: 'أسعار الجملة للحديد والأسمنت وتوريد فوري للموقع',
      ctaLabel: 'تصفح مواد البناء',
      targetRoute: RouteNames.buildingMaterials,
    ),
  ];

  static const List<SuperAppSection> defaultSections = [
    SuperAppSection(
      id: 'sec_real_estate',
      slug: 'real-estate',
      nameAr: 'عقارات وأراضٍ',
      nameEn: 'Real Estate',
      route: RouteNames.realEstate,
      iconKey: 'real_estate',
    ),
    SuperAppSection(
      id: 'sec_appliances',
      slug: 'home-appliances',
      nameAr: 'أجهزة وديكور',
      nameEn: 'Appliances & Decor',
      route: RouteNames.homeAppliances,
      iconKey: 'appliances',
    ),
    SuperAppSection(
      id: 'sec_services',
      slug: 'services',
      nameAr: 'خدمات وهندسة',
      nameEn: 'Services & Maintenance',
      route: RouteNames.homeServices,
      iconKey: 'services',
    ),
    SuperAppSection(
      id: 'sec_materials',
      slug: 'building-materials',
      nameAr: 'مواد بناء وكهرباء',
      nameEn: 'Building Materials',
      route: RouteNames.buildingMaterials,
      iconKey: 'materials',
    ),
    SuperAppSection(
      id: 'sec_cars',
      slug: 'cars',
      nameAr: 'سيارات وصيانة',
      nameEn: 'Cars & Maintenance',
      route: RouteNames.cars,
      iconKey: 'cars',
    ),
    SuperAppSection(
      id: 'sec_fashion',
      slug: 'fashion',
      nameAr: 'أزياء وإكسسوارات',
      nameEn: 'Fashion & Accessories',
      route: RouteNames.fashion,
      iconKey: 'fashion',
    ),
  ];
}
