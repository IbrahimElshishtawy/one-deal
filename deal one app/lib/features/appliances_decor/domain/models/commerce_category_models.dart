class CommerceCategoryField {
  final String id;
  final String fieldKey;
  final String labelAr;
  final String labelEn;
  final String fieldType;
  final bool isRequired;
  final bool isFilterable;
  final List<String> options;
  final int sortOrder;

  const CommerceCategoryField({
    required this.id,
    required this.fieldKey,
    required this.labelAr,
    required this.labelEn,
    required this.fieldType,
    this.isRequired = false,
    this.isFilterable = true,
    this.options = const [],
    this.sortOrder = 0,
  });

  String localizedLabel({required bool isArabic}) =>
      isArabic && labelAr.isNotEmpty ? labelAr : labelEn;

  factory CommerceCategoryField.fromJson(Map<String, dynamic> json) {
    final rules = json['validationRules'] ?? json['validation_rules'];
    final rawOpts =
        rules is Map<String, dynamic> ? (rules['options'] as List?) : null;
    return CommerceCategoryField(
      id: (json['id'] ?? '').toString(),
      fieldKey: (json['fieldKey'] ?? json['field_key'] ?? '').toString(),
      labelAr: (json['labelAr'] ?? json['label_ar'] ?? '').toString(),
      labelEn: (json['labelEn'] ?? json['label_en'] ?? '').toString(),
      fieldType: (json['fieldType'] ?? json['field_type'] ?? 'text').toString(),
      isRequired: json['isRequired'] == true || json['is_required'] == true,
      isFilterable:
          json['isFilterable'] != false && json['is_filterable'] != false,
      options: rawOpts?.map((e) => e.toString()).toList() ?? const [],
      sortOrder: (json['sortOrder'] ?? json['sort_order'] as num?)?.toInt() ?? 0,
    );
  }
}

class CommerceCategoryNode {
  final String id;
  final String? parentId;
  final String slug;
  final String nameAr;
  final String nameEn;
  final String? descriptionAr;
  final String? descriptionEn;
  final String? iconUrl;
  final String? imageUrl;
  final String? bannerUrl;
  final int sortOrder;
  final bool isActive;
  final bool isFeatured;
  final bool showOnHome;
  final int homeProductsLimit;
  final List<String> countryCodes;
  final int listingsCount;
  final List<CommerceCategoryNode> children;
  final List<CommerceCategoryField> fields;

  const CommerceCategoryNode({
    required this.id,
    this.parentId,
    required this.slug,
    required this.nameAr,
    required this.nameEn,
    this.descriptionAr,
    this.descriptionEn,
    this.iconUrl,
    this.imageUrl,
    this.bannerUrl,
    this.sortOrder = 0,
    this.isActive = true,
    this.isFeatured = false,
    this.showOnHome = false,
    this.homeProductsLimit = 6,
    this.countryCodes = const ['EG'],
    this.listingsCount = 0,
    this.children = const [],
    this.fields = const [],
  });

  String localizedName({required bool isArabic}) =>
      isArabic && nameAr.isNotEmpty ? nameAr : nameEn;

  String? localizedDescription({required bool isArabic}) =>
      isArabic ? (descriptionAr ?? descriptionEn) : (descriptionEn ?? descriptionAr);

  factory CommerceCategoryNode.fromJson(Map<String, dynamic> json) {
    final rawChildren = json['children'] as List<dynamic>? ?? const [];
    final rawFields = json['fields'] as List<dynamic>? ?? const [];
    final rawCountries = json['countryCodes'] as List<dynamic>? ?? const [];

    return CommerceCategoryNode(
      id: (json['id'] ?? '').toString(),
      parentId: (json['parentId'] ?? json['parent_id'])?.toString(),
      slug: (json['slug'] ?? '').toString(),
      nameAr: (json['nameAr'] ?? json['name_ar'] ?? '').toString(),
      nameEn: (json['nameEn'] ?? json['name_en'] ?? '').toString(),
      descriptionAr:
          (json['descriptionAr'] ?? json['description_ar'])?.toString(),
      descriptionEn:
          (json['descriptionEn'] ?? json['description_en'])?.toString(),
      iconUrl: (json['iconUrl'] ?? json['icon_url'])?.toString(),
      imageUrl: (json['imageUrl'] ?? json['image_url'])?.toString(),
      bannerUrl: (json['bannerUrl'] ?? json['banner_url'])?.toString(),
      sortOrder: (json['sortOrder'] ?? json['sort_order'] as num?)?.toInt() ?? 0,
      isActive: json['isActive'] != false,
      isFeatured: json['isFeatured'] == true,
      showOnHome: json['showOnHome'] == true,
      homeProductsLimit: (json['homeProductsLimit'] as num?)?.toInt() ?? 6,
      countryCodes: rawCountries.isNotEmpty
          ? rawCountries.map((e) => e.toString()).toList()
          : const ['EG'],
      listingsCount: (json['listingsCount'] as num?)?.toInt() ??
          ((json['_count'] is Map ? json['_count']['listings'] : null) as num?)
              ?.toInt() ??
          0,
      children: rawChildren
          .whereType<Map<String, dynamic>>()
          .map(CommerceCategoryNode.fromJson)
          .toList(),
      fields: rawFields
          .whereType<Map<String, dynamic>>()
          .map(CommerceCategoryField.fromJson)
          .toList(),
    );
  }
}

class CommerceProductItem {
  final String id;
  final String title;
  final String? description;
  final double price;
  final String currency;
  final String? condition;
  final String? brand;
  final Map<String, dynamic>? attributes;
  final String availabilityStatus;
  final bool isFeatured;
  final int viewsCount;
  final String categoryId;
  final String? categorySlug;
  final String? categoryNameAr;
  final String? categoryNameEn;
  final String? primaryImageUrl;
  final String location;
  final String? sellerName;
  final bool sellerVerified;

  const CommerceProductItem({
    required this.id,
    required this.title,
    this.description,
    required this.price,
    this.currency = 'EGP',
    this.condition,
    this.brand,
    this.attributes = const {},
    this.availabilityStatus = 'available',
    this.isFeatured = false,
    this.viewsCount = 0,
    required this.categoryId,
    this.categorySlug,
    this.categoryNameAr,
    this.categoryNameEn,
    this.primaryImageUrl,
    this.location = '',
    this.sellerName,
    this.sellerVerified = false,
  });

  List<String> specHighlights({required bool isArabic}) {
    final specs = <String>[];
    final safeAttrs = attributes ?? const <String, dynamic>{};
    for (final entry in safeAttrs.entries) {
      final k = entry.key;
      if (k.startsWith('_') || k == 'condition' || k == 'brand') continue;
      final v = entry.value;
      if (v == null || v is Map || v is List) continue;
      final raw = v.toString().trim();
      if (raw.isEmpty) continue;

      if (k == 'screen_size_inch') {
        specs.add(isArabic ? '$raw بوصة' : '$raw"');
      } else if (k.contains('liter') || k == 'capacity_l') {
        specs.add(isArabic ? '$raw لتر' : '${raw}L');
      } else if (k.contains('kg') || k == 'capacity_kg') {
        specs.add(isArabic ? '$raw كجم' : '${raw}kg');
      } else if (k == 'warranty') {
        specs.add(isArabic ? 'ضمان $raw' : 'Warranty: $raw');
      } else {
        specs.add(raw);
      }
      if (specs.length >= 2) break;
    }

    if (specs.isEmpty) {
      final catName = isArabic ? categoryNameAr : categoryNameEn;
      if (catName != null && catName.isNotEmpty) {
        specs.add(catName);
      }
    }
    return specs;
  }

  factory CommerceProductItem.fromJson(Map<String, dynamic> json) {
    final seller = json['seller'] as Map<String, dynamic>?;
    final rawAttrs = json['attributes'];
    return CommerceProductItem(
      id: (json['id'] ?? '').toString(),
      title: (json['title'] ?? '').toString(),
      description: json['description']?.toString(),
      price: (json['price'] as num?)?.toDouble() ?? 0.0,
      currency: (json['currency'] ?? 'EGP').toString(),
      condition: json['condition']?.toString(),
      brand: json['brand']?.toString(),
      attributes: rawAttrs is Map<String, dynamic> ? rawAttrs : const {},
      availabilityStatus:
          (json['availabilityStatus'] ?? 'available').toString(),
      isFeatured: json['isFeatured'] == true,
      viewsCount: (json['viewsCount'] as num?)?.toInt() ?? 0,
      categoryId: (json['categoryId'] ?? '').toString(),
      categorySlug: json['categorySlug']?.toString(),
      categoryNameAr: json['categoryNameAr']?.toString(),
      categoryNameEn: json['categoryNameEn']?.toString(),
      primaryImageUrl: json['primaryImageUrl']?.toString(),
      location: (json['location'] ?? '').toString(),
      sellerName: seller?['name']?.toString(),
      sellerVerified: seller?['isVerified'] == true,
    );
  }
}

class HomeShowcaseSection {
  final CommerceCategoryNode category;
  final List<CommerceCategoryNode> subcategories;
  final List<CommerceProductItem> products;

  const HomeShowcaseSection({
    required this.category,
    required this.subcategories,
    required this.products,
  });

  factory HomeShowcaseSection.fromJson(Map<String, dynamic> json) {
    final rawSubs = json['subcategories'] as List<dynamic>? ?? const [];
    final rawProds = json['products'] as List<dynamic>? ?? const [];
    return HomeShowcaseSection(
      category: CommerceCategoryNode.fromJson(
        (json['category'] as Map<String, dynamic>?) ?? const {},
      ),
      subcategories: rawSubs
          .whereType<Map<String, dynamic>>()
          .map(CommerceCategoryNode.fromJson)
          .toList(),
      products: rawProds
          .whereType<Map<String, dynamic>>()
          .map(CommerceProductItem.fromJson)
          .toList(),
    );
  }
}

class CategoryProductsPagination {
  final int total;
  final int page;
  final int limit;
  final int totalPages;

  const CategoryProductsPagination({
    this.total = 0,
    this.page = 1,
    this.limit = 20,
    this.totalPages = 1,
  });

  bool get hasMore => page < totalPages;

  factory CategoryProductsPagination.fromJson(Map<String, dynamic> json) {
    return CategoryProductsPagination(
      total: (json['total'] as num?)?.toInt() ?? 0,
      page: (json['page'] as num?)?.toInt() ?? 1,
      limit: (json['limit'] as num?)?.toInt() ?? 20,
      totalPages: (json['totalPages'] as num?)?.toInt() ?? 1,
    );
  }
}

class CategoryProductsPageResponse {
  final CommerceCategoryNode category;
  final List<CommerceCategoryField> filters;
  final List<CommerceProductItem> featured;
  final List<CommerceProductItem> items;
  final CategoryProductsPagination pagination;

  const CategoryProductsPageResponse({
    required this.category,
    required this.filters,
    required this.featured,
    required this.items,
    required this.pagination,
  });

  factory CategoryProductsPageResponse.fromJson(Map<String, dynamic> json) {
    final rawFilters = json['filters'] as List<dynamic>? ?? const [];
    final rawFeatured = json['featured'] as List<dynamic>? ?? const [];
    final rawItems = json['items'] as List<dynamic>? ?? const [];
    return CategoryProductsPageResponse(
      category: CommerceCategoryNode.fromJson(
        (json['category'] as Map<String, dynamic>?) ?? const {},
      ),
      filters: rawFilters
          .whereType<Map<String, dynamic>>()
          .map(CommerceCategoryField.fromJson)
          .toList(),
      featured: rawFeatured
          .whereType<Map<String, dynamic>>()
          .map(CommerceProductItem.fromJson)
          .toList(),
      items: rawItems
          .whereType<Map<String, dynamic>>()
          .map(CommerceProductItem.fromJson)
          .toList(),
      pagination: CategoryProductsPagination.fromJson(
        (json['pagination'] as Map<String, dynamic>?) ?? const {},
      ),
    );
  }
}

class CategoryProductsFilterState {
  final String searchQuery;
  final double? minPrice;
  final double? maxPrice;
  final String? condition;
  final Map<String, String> attributes;
  final String sort;

  const CategoryProductsFilterState({
    this.searchQuery = '',
    this.minPrice,
    this.maxPrice,
    this.condition,
    this.attributes = const {},
    this.sort = 'newest',
  });

  bool get hasActiveFilters =>
      minPrice != null ||
      maxPrice != null ||
      (condition != null && condition!.isNotEmpty) ||
      attributes.isNotEmpty;

  CategoryProductsFilterState copyWith({
    String? searchQuery,
    double? minPrice,
    bool clearMinPrice = false,
    double? maxPrice,
    bool clearMaxPrice = false,
    String? condition,
    bool clearCondition = false,
    Map<String, String>? attributes,
    String? sort,
  }) {
    return CategoryProductsFilterState(
      searchQuery: searchQuery ?? this.searchQuery,
      minPrice: clearMinPrice ? null : (minPrice ?? this.minPrice),
      maxPrice: clearMaxPrice ? null : (maxPrice ?? this.maxPrice),
      condition: clearCondition ? null : (condition ?? this.condition),
      attributes: attributes ?? this.attributes,
      sort: sort ?? this.sort,
    );
  }
}
