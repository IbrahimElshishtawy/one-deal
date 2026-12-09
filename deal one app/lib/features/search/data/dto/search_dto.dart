import 'package:market_space/features/filters/domain/models/filter_models.dart';
import 'package:market_space/features/listings/data/dto/listing_dto.dart';

class SearchQueryDto {
  final String query;
  final String? categorySlug;
  final String? categoryId;
  final int? governorateId;
  final int? cityId;
  final double? minPrice;
  final double? maxPrice;
  final String? condition;
  final String? listingKind;
  final int? rooms;
  final int? baths;
  final String? finishing;
  final String? brand;
  final String? transmission;
  final int? year;
  final String? size;
  final String? color;
  final bool? verifiedSeller;
  final String? sellerType;
  final bool? hasImages;
  final bool? hasVideo;
  final bool? featured;
  final bool? negotiable;
  final bool? freeOnly;
  final String? unitOfMeasure;
  final Map<String, dynamic> dynamicFilters;
  final String sort;
  final int page;
  final int limit;

  const SearchQueryDto({
    this.query = '',
    this.categorySlug,
    this.categoryId,
    this.governorateId,
    this.cityId,
    this.minPrice,
    this.maxPrice,
    this.condition,
    this.listingKind,
    this.rooms,
    this.baths,
    this.finishing,
    this.brand,
    this.transmission,
    this.year,
    this.size,
    this.color,
    this.verifiedSeller,
    this.sellerType,
    this.hasImages,
    this.hasVideo,
    this.featured,
    this.negotiable,
    this.freeOnly,
    this.unitOfMeasure,
    this.dynamicFilters = const {},
    this.sort = 'newest',
    this.page = 1,
    this.limit = 20,
  });

  SearchQueryDto copyWith({
    String? query,
    String? categorySlug,
    bool clearCategorySlug = false,
    String? categoryId,
    bool clearCategoryId = false,
    int? governorateId,
    bool clearGovernorateId = false,
    int? cityId,
    bool clearCityId = false,
    double? minPrice,
    bool clearMinPrice = false,
    double? maxPrice,
    bool clearMaxPrice = false,
    String? condition,
    bool clearCondition = false,
    String? listingKind,
    bool clearListingKind = false,
    int? rooms,
    bool clearRooms = false,
    int? baths,
    bool clearBaths = false,
    String? finishing,
    bool clearFinishing = false,
    String? brand,
    bool clearBrand = false,
    String? transmission,
    bool clearTransmission = false,
    int? year,
    bool clearYear = false,
    String? size,
    bool clearSize = false,
    String? color,
    bool clearColor = false,
    bool? verifiedSeller,
    bool clearVerifiedSeller = false,
    String? sellerType,
    bool clearSellerType = false,
    bool? hasImages,
    bool clearHasImages = false,
    bool? hasVideo,
    bool clearHasVideo = false,
    bool? featured,
    bool clearFeatured = false,
    bool? negotiable,
    bool clearNegotiable = false,
    bool? freeOnly,
    bool clearFreeOnly = false,
    String? unitOfMeasure,
    bool clearUnitOfMeasure = false,
    Map<String, dynamic>? dynamicFilters,
    String? sort,
    int? page,
    int? limit,
  }) {
    return SearchQueryDto(
      query: query ?? this.query,
      categorySlug: clearCategorySlug ? null : (categorySlug ?? this.categorySlug),
      categoryId: clearCategoryId ? null : (categoryId ?? this.categoryId),
      governorateId: clearGovernorateId ? null : (governorateId ?? this.governorateId),
      cityId: clearCityId ? null : (cityId ?? this.cityId),
      minPrice: clearMinPrice ? null : (minPrice ?? this.minPrice),
      maxPrice: clearMaxPrice ? null : (maxPrice ?? this.maxPrice),
      condition: clearCondition ? null : (condition ?? this.condition),
      listingKind: clearListingKind ? null : (listingKind ?? this.listingKind),
      rooms: clearRooms ? null : (rooms ?? this.rooms),
      baths: clearBaths ? null : (baths ?? this.baths),
      finishing: clearFinishing ? null : (finishing ?? this.finishing),
      brand: clearBrand ? null : (brand ?? this.brand),
      transmission: clearTransmission ? null : (transmission ?? this.transmission),
      year: clearYear ? null : (year ?? this.year),
      size: clearSize ? null : (size ?? this.size),
      color: clearColor ? null : (color ?? this.color),
      verifiedSeller: clearVerifiedSeller ? null : (verifiedSeller ?? this.verifiedSeller),
      sellerType: clearSellerType ? null : (sellerType ?? this.sellerType),
      hasImages: clearHasImages ? null : (hasImages ?? this.hasImages),
      hasVideo: clearHasVideo ? null : (hasVideo ?? this.hasVideo),
      featured: clearFeatured ? null : (featured ?? this.featured),
      negotiable: clearNegotiable ? null : (negotiable ?? this.negotiable),
      freeOnly: clearFreeOnly ? null : (freeOnly ?? this.freeOnly),
      unitOfMeasure: clearUnitOfMeasure ? null : (unitOfMeasure ?? this.unitOfMeasure),
      dynamicFilters: dynamicFilters ?? this.dynamicFilters,
      sort: sort ?? this.sort,
      page: page ?? this.page,
      limit: limit ?? this.limit,
    );
  }

  int get activeFilterCount {
    int count = 0;
    if (minPrice != null || maxPrice != null) count++;
    if (condition != null && condition!.isNotEmpty) count++;
    if (listingKind != null && listingKind!.isNotEmpty) count++;
    if (governorateId != null || cityId != null) count++;
    if (verifiedSeller == true) count++;
    if (sellerType != null && sellerType!.isNotEmpty) count++;
    if (hasImages == true) count++;
    if (hasVideo == true) count++;
    if (featured == true) count++;
    if (negotiable == true) count++;
    if (freeOnly == true) count++;
    if (unitOfMeasure != null && unitOfMeasure!.isNotEmpty) count++;
    count += dynamicFilters.entries.where((e) {
      final v = e.value;
      if (v == null) return false;
      if (v is String && v.trim().isEmpty) return false;
      if (v is List && v.isEmpty) return false;
      if (v is Map && (v['min'] == null || v['min'].toString().isEmpty) && (v['max'] == null || v['max'].toString().isEmpty)) {
        return false;
      }
      return true;
    }).length;
    return count;
  }

  bool get hasAnyFilter =>
      query.trim().isNotEmpty ||
      (categorySlug != null && categorySlug!.isNotEmpty) ||
      (categoryId != null && categoryId!.isNotEmpty) ||
      activeFilterCount > 0 ||
      rooms != null ||
      baths != null ||
      finishing != null ||
      brand != null ||
      transmission != null ||
      year != null ||
      size != null ||
      color != null;

  Map<String, dynamic> toQueryParams() {
    final params = <String, dynamic>{
      'page': page,
      'limit': limit,
      'sort': sort,
    };
    if (query.trim().isNotEmpty) params['q'] = query.trim();
    if (categorySlug != null && categorySlug!.isNotEmpty) params['categorySlug'] = categorySlug;
    if (categoryId != null && categoryId!.isNotEmpty) params['categoryId'] = categoryId;
    if (governorateId != null) params['governorateId'] = governorateId;
    if (cityId != null) params['cityId'] = cityId;
    if (minPrice != null) params['minPrice'] = minPrice;
    if (maxPrice != null) params['maxPrice'] = maxPrice;
    if (condition != null && condition!.isNotEmpty) params['condition'] = condition;
    if (listingKind != null && listingKind!.isNotEmpty) params['listingKind'] = listingKind;
    if (verifiedSeller == true) params['verifiedSeller'] = true;
    if (sellerType != null && sellerType!.isNotEmpty) params['sellerType'] = sellerType;
    if (hasImages == true) params['hasImages'] = true;
    if (hasVideo == true) params['hasVideo'] = true;
    if (featured == true) params['featured'] = true;
    if (negotiable == true) params['negotiable'] = true;
    if (freeOnly == true) params['freeOnly'] = true;
    if (unitOfMeasure != null && unitOfMeasure!.isNotEmpty) params['unitOfMeasure'] = unitOfMeasure;
    if (rooms != null) params['rooms'] = rooms;
    if (baths != null) params['baths'] = baths;
    if (finishing != null && finishing!.isNotEmpty) params['finishing'] = finishing;
    if (brand != null && brand!.isNotEmpty) params['brand'] = brand;
    if (transmission != null && transmission!.isNotEmpty) params['transmission'] = transmission;
    if (year != null) params['year'] = year;
    if (size != null && size!.isNotEmpty) params['size'] = size;
    if (color != null && color!.isNotEmpty) params['color'] = color;
    final serialized = serializeDynamicFiltersJson(dynamicFilters);
    if (serialized != null) params['filters'] = serialized;
    return params;
  }
}

class SearchMetaDto {
  final int total;
  final int page;
  final int limit;
  final int totalPages;
  final String query;

  const SearchMetaDto({
    required this.total,
    required this.page,
    required this.limit,
    required this.totalPages,
    required this.query,
  });

  factory SearchMetaDto.fromJson(Map<String, dynamic> json) {
    return SearchMetaDto(
      total: (json['total'] as num?)?.toInt() ?? 0,
      page: (json['page'] as num?)?.toInt() ?? 1,
      limit: (json['limit'] as num?)?.toInt() ?? 20,
      totalPages: (json['totalPages'] ?? json['total_pages'] as num?)?.toInt() ?? 1,
      query: json['query']?.toString() ?? '',
    );
  }
}

class SearchResponseDto {
  final List<ListingItemDto> items;
  final SearchMetaDto meta;

  const SearchResponseDto({
    required this.items,
    required this.meta,
  });

  factory SearchResponseDto.fromJson(Map<String, dynamic> json) {
    final rawList = json['data'] is List ? json['data'] as List : (json['items'] as List? ?? []);
    final items = rawList
        .map((item) => ListingItemDto.fromJson(Map<String, dynamic>.from(item as Map)))
        .toList();
    final meta = json['meta'] is Map
        ? SearchMetaDto.fromJson(Map<String, dynamic>.from(json['meta'] as Map))
        : const SearchMetaDto(total: 0, page: 1, limit: 20, totalPages: 1, query: '');

    return SearchResponseDto(items: items, meta: meta);
  }
}
