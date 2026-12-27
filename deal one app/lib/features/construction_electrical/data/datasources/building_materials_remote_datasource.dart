import 'dart:convert';

import 'package:dio/dio.dart';

import 'package:market_space/core/network/api_client.dart';
import 'package:market_space/core/network/api_endpoints.dart';
import 'package:market_space/features/construction_electrical/data/models/materials_home_dtos.dart';
import 'package:market_space/features/construction_electrical/domain/entities/materials_home_entities.dart';
import 'package:market_space/features/construction_electrical/domain/repositories/building_materials_repository.dart';

/// Remote DataSource for Building Materials & Infrastructure (`building-materials`).
class BuildingMaterialsRemoteDataSource {
  final ApiClient _apiClient;

  static const String _marketPricesPath =
      '/home/sections/building-materials/market-prices';

  const BuildingMaterialsRemoteDataSource(this._apiClient);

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
      final target = nestedKey != null ? map[nestedKey] : (map['data'] ?? map['items']);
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

  /// Fetches the core section home feed from `GET /home/sections/building-materials`.
  Future<MaterialsHomeFeed> fetchHomeFeed({
    int? governorateId,
    int? cityId,
    int limit = 12,
    CancelToken? cancelToken,
  }) async {
    final response = await _apiClient.get(
      ApiEndpoints.homeSection(BuildingMaterialsRepository.sectionSlug),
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
        .map((e) => HeroPromoBannerDto.fromJson(e).toEntity())
        .toList();

    final rawSubs = _unwrapList(sectionMap['subcategories']);
    final categories = rawSubs
        .map((e) => MaterialCategoryDto.fromJson(e).toEntity())
        .toList();

    final rawProviders = _unwrapList(payload['providers']);
    final suppliers = rawProviders
        .map((e) => VerifiedSupplierDto.fromJson(e).toEntity())
        .toList();

    // Combine featured + latest + recommended deduplicated for "Most Requested"
    final seenIds = <String>{};
    final products = <MaterialProduct>[];
    for (final key in const ['featured', 'latest', 'recommended']) {
      for (final rawItem in _unwrapList(payload[key])) {
        final dto = MaterialProductDto.fromJson(rawItem);
        if (dto.id.isNotEmpty && seenIds.add(dto.id)) {
          products.add(dto.toEntity());
        }
      }
    }

    return MaterialsHomeFeed(
      banners: banners.isNotEmpty ? banners : _defaultHeroBanners,
      categories: categories.isNotEmpty ? categories : _defaultCategories,
      suppliers: suppliers,
      mostRequested: products,
      isFromCache: false,
    );
  }

  /// Fetches filtered & cursor-paginated listings from `GET /listings`.
  Future<MaterialsPageResult> fetchMaterials({
    required MaterialsFilterState filters,
    int? governorateId,
    int? cityId,
    String? cursor,
    int limit = 12,
    CancelToken? cancelToken,
  }) async {
    final effectiveSlug =
        (filters.categorySlug != null && filters.categorySlug!.isNotEmpty)
            ? filters.categorySlug!
            : BuildingMaterialsRepository.sectionSlug;

    final extraAttrs = <String, dynamic>{};
    if (filters.unitType != null && filters.unitType!.isNotEmpty) {
      extraAttrs['unit_of_measure'] = filters.unitType;
    }
    if (filters.immediateDeliveryOnly) {
      extraAttrs['immediate_delivery'] = true;
    }

    final params = <String, dynamic>{
      'categorySlug': effectiveSlug,
      'limit': limit,
      if (filters.searchQuery.trim().isNotEmpty) 'q': filters.searchQuery.trim(),
      'sort': filters.sortBy == 'popular' ? 'newest' : filters.sortBy,
      'governorateId': ?governorateId,
      'cityId': ?cityId,
      'minPrice': ?filters.minPrice,
      'maxPrice': ?filters.maxPrice,
      if (filters.verifiedSuppliersOnly) 'verifiedOnly': true,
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
      nextCursor = meta?['nextCursor']?.toString() ??
          root['nextCursor']?.toString();
      hasMore = meta?['hasMore'] as bool? ??
          (nextCursor != null && nextCursor.isNotEmpty);
    }

    var products = itemsList
        .map((e) => MaterialProductDto.fromJson(e).toEntity())
        .toList();

    // Client-side guard if backend does not yet filter verifiedSuppliersOnly
    if (filters.verifiedSuppliersOnly) {
      products = products.where((p) => p.isVerifiedSupplier).toList();
    }

    return MaterialsPageResult(
      items: products,
      nextCursor: nextCursor,
      hasMore: hasMore,
    );
  }

  /// Fetches live daily market prices from `GET /home/sections/building-materials/market-prices`.
  /// Falls back cleanly to curated daily reference prices if the endpoint is not yet deployed.
  Future<List<MarketPriceTickerItem>> fetchMarketPrices({
    int? governorateId,
    CancelToken? cancelToken,
  }) async {
    try {
      final response = await _apiClient.get(
        _marketPricesPath,
        queryParameters: {'governorateId': ?governorateId},
        cancelToken: cancelToken,
      );
      final list = _unwrapList(response.data);
      if (list.isNotEmpty) {
        return list
            .map((e) => MarketPriceTickerItemDto.fromJson(e).toEntity())
            .toList();
      }
    } on DioException {
      // Endpoint not yet live on backend — degrade gracefully to reference ticker
    } catch (_) {
      // Never crash the Home screen due to secondary ticker data
    }
    return _fallbackMarketPrices;
  }

  static const List<HeroPromoBanner> _defaultHeroBanners = [
    HeroPromoBanner(
      id: 'default_mep_bundle',
      badgeText: 'عرض اليوم الحصري',
      title: 'باقة تأسيس الكهرباء والسباكة ومواد البناء',
      subtitle: 'خصم حتى 12% للطلبيات الكبيرة • توريد فوري للموقع وضمان شامل',
      ctaLabel: 'احصل على العرض',
      targetCategorySlug: 'building-materials',
    ),
    HeroPromoBanner(
      id: 'default_steel_offer',
      badgeText: 'توريد مباشر من المصنع',
      title: 'أسعار الجملة لحديد التسليح والأسمنت',
      subtitle: 'توصيل سريع لجميع مواقع الإنشاءات • فاتورة ضريبية معتمدة',
      ctaLabel: 'اطلب الآن',
      targetCategorySlug: 'steel-rebar',
    ),
    HeroPromoBanner(
      id: 'default_rfq_bundle',
      badgeText: 'للمقاولين والشركات',
      title: 'اطلب مقايسة مشروعك واحصل على 5 عروض أسعار',
      subtitle: 'قارن بين أقرب الموردين والمخازن الموثقة في محافظتك',
      ctaLabel: 'اطلب مقايسة',
      targetRoute: 'rfq',
    ),
  ];

  static const List<MaterialCategory> _defaultCategories = [
    MaterialCategory(
      id: 'cat_steel',
      slug: 'steel-rebar',
      nameAr: 'حديد تسليح',
      nameEn: 'Steel Rebar',
      iconKey: 'steel',
    ),
    MaterialCategory(
      id: 'cat_cement',
      slug: 'cement-gypsum',
      nameAr: 'أسمنت وجبس',
      nameEn: 'Cement & Gypsum',
      iconKey: 'cement',
    ),
    MaterialCategory(
      id: 'cat_bricks',
      slug: 'bricks-blocks',
      nameAr: 'طوب وبلوكات',
      nameEn: 'Bricks & Blocks',
      iconKey: 'bricks',
    ),
    MaterialCategory(
      id: 'cat_electrical',
      slug: 'electrical-cables',
      nameAr: 'كهرباء وكابلات',
      nameEn: 'Electrical & Cables',
      iconKey: 'electrical',
    ),
    MaterialCategory(
      id: 'cat_plumbing',
      slug: 'plumbing-pipes',
      nameAr: 'سباكة ومواسير',
      nameEn: 'Plumbing & Pipes',
      iconKey: 'plumbing',
    ),
    MaterialCategory(
      id: 'cat_paints',
      slug: 'paints-insulation',
      nameAr: 'دهانات وعوازل',
      nameEn: 'Paints & Insulation',
      iconKey: 'paints',
    ),
  ];

  static const List<MarketPriceTickerItem> _fallbackMarketPrices = [
    MarketPriceTickerItem(
      id: 'mp_steel',
      nameAr: 'حديد تسليح',
      nameEn: 'Steel Rebar',
      price: 38500,
      unitAr: 'طن',
      unitEn: 'Ton',
      trend: PriceTrend.up,
      changePercent: 1.2,
      categorySlug: 'steel-rebar',
    ),
    MarketPriceTickerItem(
      id: 'mp_cement',
      nameAr: 'أسمنت بورتلاندي',
      nameEn: 'Portland Cement',
      price: 2950,
      unitAr: 'طن',
      unitEn: 'Ton',
      trend: PriceTrend.up,
      changePercent: 0.8,
      categorySlug: 'cement-gypsum',
    ),
    MarketPriceTickerItem(
      id: 'mp_bricks',
      nameAr: 'طوب أحمر',
      nameEn: 'Red Bricks',
      price: 1800,
      unitAr: 'ألف',
      unitEn: '1000',
      trend: PriceTrend.down,
      changePercent: -0.5,
      categorySlug: 'bricks-blocks',
    ),
    MarketPriceTickerItem(
      id: 'mp_sand',
      nameAr: 'رمل',
      nameEn: 'Sand',
      price: 140,
      unitAr: 'متر',
      unitEn: 'm³',
      trend: PriceTrend.down,
      changePercent: -0.3,
      categorySlug: 'building-materials',
    ),
  ];
}
