import 'dart:convert';

import 'package:dio/dio.dart';

import 'package:market_space/core/network/api_client.dart';
import 'package:market_space/core/network/api_endpoints.dart';
import 'package:market_space/features/fashion_accessories/data/models/fashion_home_dtos.dart';
import 'package:market_space/features/fashion_accessories/domain/entities/fashion_home_entities.dart';
import 'package:market_space/features/fashion_accessories/domain/repositories/fashion_repository.dart';

/// Remote DataSource for Fashion & Accessories (`fashion` section).
class FashionRemoteDataSource {
  final ApiClient _apiClient;

  const FashionRemoteDataSource(this._apiClient);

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

  /// Fetches the core section home feed from `GET /home/sections/fashion`.
  Future<FashionHomeFeed> fetchHomeFeed({
    int? governorateId,
    int? cityId,
    int limit = 12,
    CancelToken? cancelToken,
  }) async {
    final response = await _apiClient.get(
      ApiEndpoints.homeSection(FashionRepository.sectionSlug),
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

    final banners = _unwrapList(payload['promotions'])
        .map((e) => FashionHeroBannerDto.fromJson(e).toEntity())
        .toList();

    final categories = _unwrapList(sectionMap['subcategories'])
        .map((e) => FashionCategoryDto.fromJson(e).toEntity())
        .toList();

    final brands = _unwrapList(payload['providers'])
        .map((e) => VerifiedFashionBrandDto.fromJson(e).toEntity())
        .toList();

    final seenIds = <String>{};
    final products = <FashionProduct>[];
    for (final key in const ['featured', 'latest', 'recommended']) {
      for (final rawItem in _unwrapList(payload[key])) {
        final dto = FashionProductDto.fromJson(rawItem);
        if (dto.id.isNotEmpty && seenIds.add(dto.id)) {
          products.add(dto.toEntity());
        }
      }
    }

    return FashionHomeFeed(
      banners: banners.isNotEmpty ? banners : _defaultBanners,
      quickFilters: defaultQuickFilters,
      brands: brands.isNotEmpty ? brands : _defaultBrands,
      categories: categories.isNotEmpty ? categories : _defaultCategories,
      bestSellers: products,
      isFromCache: false,
    );
  }

  /// Fetches filtered & cursor-paginated fashion products from `GET /listings`.
  Future<FashionProductsPage> fetchFashionProducts({
    required FashionFilterState filters,
    int? governorateId,
    int? cityId,
    String? cursor,
    int limit = 12,
    CancelToken? cancelToken,
  }) async {
    final effectiveSlug =
        (filters.categorySlug != null && filters.categorySlug!.isNotEmpty)
            ? filters.categorySlug!
            : FashionRepository.sectionSlug;

    final extraAttrs = <String, dynamic>{};
    if (filters.freeShippingOnly ||
        filters.quickFilter == FashionQuickFilterId.freeShipping) {
      extraAttrs['free_shipping'] = true;
    }
    if (filters.discountedOnly ||
        filters.quickFilter == FashionQuickFilterId.dealsToday) {
      extraAttrs['has_discount'] = true;
    }
    if (filters.quickFilter == FashionQuickFilterId.originalBrands) {
      extraAttrs['original_brand'] = true;
    }

    final effectiveSort = filters.quickFilter == FashionQuickFilterId.newArrivals
        ? 'newest'
        : (filters.sortBy == 'popular' ? 'newest' : filters.sortBy);

    final params = <String, dynamic>{
      'categorySlug': effectiveSlug,
      'limit': limit,
      if (filters.searchQuery.trim().isNotEmpty) 'q': filters.searchQuery.trim(),
      if (filters.brandSlug != null && filters.brandSlug!.isNotEmpty)
        'brand': filters.brandSlug,
      if (filters.size != null && filters.size!.isNotEmpty) 'size': filters.size,
      if (filters.color != null && filters.color!.isNotEmpty)
        'color': filters.color,
      'sort': effectiveSort,
      'governorateId': ?governorateId,
      'cityId': ?cityId,
      'minPrice': ?filters.minPrice,
      'maxPrice': ?filters.maxPrice,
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

    final products = itemsList
        .map((e) => FashionProductDto.fromJson(e).toEntity())
        .toList();

    return FashionProductsPage(
      items: products,
      nextCursor: nextCursor,
      hasMore: hasMore,
    );
  }

  /// Adds a product to the user's cart via `POST /cart/items`.
  Future<bool> addToCart({
    required String listingId,
    int quantity = 1,
    String? selectedSize,
    String? selectedColor,
  }) async {
    try {
      await _apiClient.post(
        ApiEndpoints.cartItems,
        data: {
          'listingId': listingId,
          'quantity': quantity,
          if (selectedSize != null || selectedColor != null)
            'metadata': {
              'size': ?selectedSize,
              'color': ?selectedColor,
            },
        },
      );
      return true;
    } on DioException {
      return false;
    }
  }

  static const List<FashionHeroBanner> _defaultBanners = [
    FashionHeroBanner(
      id: 'fash_hero_1',
      badgeText: 'وصول حديث',
      title: 'تشكيلة الموسم الجديد وصلت!',
      subtitle: 'أحدث صيحات الموضة والأناقة من أشهر الماركات',
      ctaLabel: 'تسوق التشكيلة',
      targetCategorySlug: 'fashion',
    ),
    FashionHeroBanner(
      id: 'fash_hero_2',
      badgeText: 'عروض حصرية',
      title: 'خصومات حتى 40% على الأحذية والملابس الرياضية',
      subtitle: 'ماركات أصلية 100% مع شحن سريع لجميع المحافظات',
      ctaLabel: 'استكشف العروض',
      targetCategorySlug: 'sportswear',
    ),
    FashionHeroBanner(
      id: 'fash_hero_3',
      badgeText: 'إكسسوارات فاخرة',
      title: 'ساعات وحقائب كلاسيك بتصاميم عصرية',
      subtitle: 'تغليف هدايا مجاني وإمكانية الاستبدال خلال 14 يوم',
      ctaLabel: 'تسوق الآن',
      targetCategorySlug: 'watches-accessories',
    ),
  ];

  static const List<FashionQuickFilter> defaultQuickFilters = [
    FashionQuickFilter(
      id: FashionQuickFilterId.all,
      labelAr: 'الكل',
      labelEn: 'All',
    ),
    FashionQuickFilter(
      id: FashionQuickFilterId.dealsToday,
      labelAr: 'خصومات اليوم 🔥',
      labelEn: 'Today Deals',
    ),
    FashionQuickFilter(
      id: FashionQuickFilterId.newArrivals,
      labelAr: 'وصل حديثاً',
      labelEn: 'New Arrivals',
    ),
    FashionQuickFilter(
      id: FashionQuickFilterId.freeShipping,
      labelAr: 'شحن مجاني',
      labelEn: 'Free Shipping',
    ),
    FashionQuickFilter(
      id: FashionQuickFilterId.originalBrands,
      labelAr: 'ماركات أصلية',
      labelEn: 'Original Brands',
    ),
  ];

  static const List<VerifiedFashionBrand> _defaultBrands = [
    VerifiedFashionBrand(id: 'fb_zara', name: 'زارا ستايل', slug: 'zara'),
    VerifiedFashionBrand(id: 'fb_nike', name: 'نايك سبورت', slug: 'nike'),
    VerifiedFashionBrand(id: 'fb_adidas', name: 'أديداس', slug: 'adidas'),
    VerifiedFashionBrand(id: 'fb_modern', name: 'مودرن بوتيك', slug: 'modern-boutique'),
  ];

  static const List<FashionCategory> _defaultCategories = [
    FashionCategory(
      id: 'fc_men',
      slug: 'mens-fashion',
      nameAr: 'ملابس رجالية',
      nameEn: 'Men',
      iconKey: 'men',
    ),
    FashionCategory(
      id: 'fc_women',
      slug: 'womens-fashion',
      nameAr: 'ملابس حريمية',
      nameEn: 'Women',
      iconKey: 'women',
    ),
    FashionCategory(
      id: 'fc_shoes',
      slug: 'shoes-bags',
      nameAr: 'أحذية وحقائب',
      nameEn: 'Shoes & Bags',
      iconKey: 'shoes_bags',
    ),
    FashionCategory(
      id: 'fc_kids',
      slug: 'kids-fashion',
      nameAr: 'ملابس أطفال',
      nameEn: 'Kids',
      iconKey: 'kids',
    ),
    FashionCategory(
      id: 'fc_sports',
      slug: 'sportswear',
      nameAr: 'ملابس رياضية',
      nameEn: 'Sportswear',
      iconKey: 'sports',
    ),
    FashionCategory(
      id: 'fc_watches',
      slug: 'watches-accessories',
      nameAr: 'ساعات وإكسسوارات',
      nameEn: 'Watches & Accessories',
      iconKey: 'watches',
    ),
  ];
}
