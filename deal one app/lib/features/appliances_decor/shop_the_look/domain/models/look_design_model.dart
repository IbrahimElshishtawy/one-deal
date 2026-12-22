class LookHotspotProductModel {
  final String id;
  final String title;
  final double price;
  final String currency;
  final String? imageUrl;
  final String availabilityStatus;
  final int availableQuantity;
  final bool isAvailable;

  const LookHotspotProductModel({
    required this.id,
    required this.title,
    required this.price,
    required this.currency,
    this.imageUrl,
    required this.availabilityStatus,
    required this.availableQuantity,
    required this.isAvailable,
  });

  factory LookHotspotProductModel.fromJson(Map<String, dynamic> json) {
    return LookHotspotProductModel(
      id: (json['id'] ?? '').toString(),
      title: (json['title'] ?? '').toString(),
      price: (json['price'] as num?)?.toDouble() ?? 0,
      currency: (json['currency'] ?? 'EGP').toString(),
      imageUrl: json['imageUrl']?.toString(),
      availabilityStatus: (json['availabilityStatus'] ?? 'unavailable').toString(),
      availableQuantity: (json['availableQuantity'] as num?)?.toInt() ?? 0,
      isAvailable: json['isAvailable'] == true,
    );
  }
}

class LookHotspotModel {
  final String id;
  final String listingId;
  final double xPercent;
  final double yPercent;
  final String? labelAr;
  final String? labelEn;
  final int sortOrder;
  final LookHotspotProductModel? product;

  const LookHotspotModel({
    required this.id,
    required this.listingId,
    required this.xPercent,
    required this.yPercent,
    this.labelAr,
    this.labelEn,
    required this.sortOrder,
    this.product,
  });

  factory LookHotspotModel.fromJson(Map<String, dynamic> json) {
    final prodJson = json['product'];
    return LookHotspotModel(
      id: (json['id'] ?? '').toString(),
      listingId: (json['listingId'] ?? '').toString(),
      xPercent: ((json['xPercent'] as num?)?.toDouble() ?? 50).clamp(0.0, 100.0),
      yPercent: ((json['yPercent'] as num?)?.toDouble() ?? 50).clamp(0.0, 100.0),
      labelAr: json['labelAr']?.toString(),
      labelEn: json['labelEn']?.toString(),
      sortOrder: (json['sortOrder'] as num?)?.toInt() ?? 0,
      product: prodJson is Map<String, dynamic>
          ? LookHotspotProductModel.fromJson(prodJson)
          : null,
    );
  }
}

class LookDesignModel {
  final String id;
  final String slug;
  final String titleAr;
  final String titleEn;
  final String? descriptionAr;
  final String? descriptionEn;
  final String? roomSlug;
  final String imageUrl;
  final int? imageWidth;
  final int? imageHeight;
  final int version;
  final int sortOrder;
  final int availableProductsCount;
  final List<LookHotspotModel> hotspots;

  const LookDesignModel({
    required this.id,
    required this.slug,
    required this.titleAr,
    required this.titleEn,
    this.descriptionAr,
    this.descriptionEn,
    this.roomSlug,
    required this.imageUrl,
    this.imageWidth,
    this.imageHeight,
    required this.version,
    required this.sortOrder,
    required this.availableProductsCount,
    required this.hotspots,
  });

  List<LookHotspotProductModel> get availableProducts => hotspots
      .map((h) => h.product)
      .whereType<LookHotspotProductModel>()
      .where((p) => p.isAvailable)
      .toList();

  factory LookDesignModel.fromJson(Map<String, dynamic> json) {
    final rawHotspots = (json['hotspots'] as List<dynamic>?) ?? const [];
    final hotspots = rawHotspots
        .whereType<Map<String, dynamic>>()
        .map(LookHotspotModel.fromJson)
        .toList()
      ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));

    return LookDesignModel(
      id: (json['id'] ?? '').toString(),
      slug: (json['slug'] ?? '').toString(),
      titleAr: (json['titleAr'] ?? '').toString(),
      titleEn: (json['titleEn'] ?? '').toString(),
      descriptionAr: json['descriptionAr']?.toString(),
      descriptionEn: json['descriptionEn']?.toString(),
      roomSlug: json['roomSlug']?.toString(),
      imageUrl: (json['imageUrl'] ?? '').toString(),
      imageWidth: (json['imageWidth'] as num?)?.toInt(),
      imageHeight: (json['imageHeight'] as num?)?.toInt(),
      version: (json['version'] as num?)?.toInt() ?? 1,
      sortOrder: (json['sortOrder'] as num?)?.toInt() ?? 0,
      availableProductsCount:
          (json['availableProductsCount'] as num?)?.toInt() ??
              hotspots.where((h) => h.product?.isAvailable == true).length,
      hotspots: hotspots,
    );
  }
}
