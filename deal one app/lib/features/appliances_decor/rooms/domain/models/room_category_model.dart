class RoomCategoryModel {
  final String id;
  final String slug;
  final String nameAr;
  final String nameEn;
  final String? descriptionAr;
  final String? descriptionEn;
  final String? coverImageUrl;
  final int sortOrder;
  final int productsCount;
  final List<String> linkedCategorySlugs;

  const RoomCategoryModel({
    required this.id,
    required this.slug,
    required this.nameAr,
    required this.nameEn,
    this.descriptionAr,
    this.descriptionEn,
    this.coverImageUrl,
    required this.sortOrder,
    required this.productsCount,
    required this.linkedCategorySlugs,
  });

  factory RoomCategoryModel.fromJson(Map<String, dynamic> json) {
    return RoomCategoryModel(
      id: (json['id'] ?? '').toString(),
      slug: (json['slug'] ?? '').toString(),
      nameAr: (json['nameAr'] ?? '').toString(),
      nameEn: (json['nameEn'] ?? '').toString(),
      descriptionAr: json['descriptionAr']?.toString(),
      descriptionEn: json['descriptionEn']?.toString(),
      coverImageUrl: json['coverImageUrl']?.toString(),
      sortOrder: (json['sortOrder'] as num?)?.toInt() ?? 0,
      productsCount: (json['productsCount'] as num?)?.toInt() ?? 0,
      linkedCategorySlugs:
          (json['linkedCategorySlugs'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
    );
  }
}

class RoomProductItemModel {
  final String id;
  final String title;
  final double price;
  final String currency;
  final String availabilityStatus;
  final int availableQuantity;
  final String? imageUrl;
  final String? sellerName;

  const RoomProductItemModel({
    required this.id,
    required this.title,
    required this.price,
    required this.currency,
    required this.availabilityStatus,
    required this.availableQuantity,
    this.imageUrl,
    this.sellerName,
  });

  factory RoomProductItemModel.fromJson(Map<String, dynamic> json) {
    final seller = json['seller'] as Map<String, dynamic>?;
    return RoomProductItemModel(
      id: (json['id'] ?? '').toString(),
      title: (json['title'] ?? '').toString(),
      price: (json['price'] as num?)?.toDouble() ?? 0,
      currency: (json['currency'] ?? 'EGP').toString(),
      availabilityStatus: (json['availabilityStatus'] ?? 'available').toString(),
      availableQuantity: (json['availableQuantity'] as num?)?.toInt() ?? 0,
      imageUrl: json['imageUrl']?.toString(),
      sellerName: seller?['displayName']?.toString(),
    );
  }
}

class RoomProductsPageModel {
  final RoomCategoryModel room;
  final List<RoomProductItemModel> items;
  final int page;
  final int total;
  final bool hasMore;

  const RoomProductsPageModel({
    required this.room,
    required this.items,
    required this.page,
    required this.total,
    required this.hasMore,
  });

  factory RoomProductsPageModel.fromJson(Map<String, dynamic> json) {
    final pagination = (json['pagination'] as Map<String, dynamic>?) ?? const {};
    return RoomProductsPageModel(
      room: RoomCategoryModel.fromJson(
        (json['room'] as Map<String, dynamic>?) ?? const {},
      ),
      items: ((json['items'] as List<dynamic>?) ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(RoomProductItemModel.fromJson)
          .toList(),
      page: (pagination['page'] as num?)?.toInt() ?? 1,
      total: (pagination['total'] as num?)?.toInt() ?? 0,
      hasMore: pagination['hasMore'] == true,
    );
  }
}
