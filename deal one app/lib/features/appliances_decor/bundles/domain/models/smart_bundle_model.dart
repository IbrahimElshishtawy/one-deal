class SmartBundleItemModel {
  final String id;
  final String listingId;
  final int quantity;
  final String title;
  final double unitPrice;
  final String currency;
  final String? imageUrl;
  final int availableQuantity;
  final bool isAvailable;

  const SmartBundleItemModel({
    required this.id,
    required this.listingId,
    required this.quantity,
    required this.title,
    required this.unitPrice,
    required this.currency,
    this.imageUrl,
    required this.availableQuantity,
    required this.isAvailable,
  });

  factory SmartBundleItemModel.fromJson(Map<String, dynamic> json) {
    return SmartBundleItemModel(
      id: (json['id'] ?? '').toString(),
      listingId: (json['listingId'] ?? '').toString(),
      quantity: (json['quantity'] as num?)?.toInt() ?? 1,
      title: (json['title'] ?? '').toString(),
      unitPrice: (json['unitPrice'] as num?)?.toDouble() ?? 0,
      currency: (json['currency'] ?? 'EGP').toString(),
      imageUrl: json['imageUrl']?.toString(),
      availableQuantity: (json['availableQuantity'] as num?)?.toInt() ?? 0,
      isAvailable: json['isAvailable'] == true,
    );
  }
}

class SmartBundleModel {
  final String id;
  final String slug;
  final String titleAr;
  final String titleEn;
  final String? descriptionAr;
  final String? descriptionEn;
  final String? coverImageUrl;
  final double bundlePrice;
  final double originalTotalPrice;
  final int discountPercent;
  final bool isAvailable;
  final int availableBundleStock;
  final List<SmartBundleItemModel> items;

  const SmartBundleModel({
    required this.id,
    required this.slug,
    required this.titleAr,
    required this.titleEn,
    this.descriptionAr,
    this.descriptionEn,
    this.coverImageUrl,
    required this.bundlePrice,
    required this.originalTotalPrice,
    required this.discountPercent,
    required this.isAvailable,
    required this.availableBundleStock,
    required this.items,
  });

  factory SmartBundleModel.fromJson(Map<String, dynamic> json) {
    return SmartBundleModel(
      id: (json['id'] ?? '').toString(),
      slug: (json['slug'] ?? '').toString(),
      titleAr: (json['titleAr'] ?? '').toString(),
      titleEn: (json['titleEn'] ?? '').toString(),
      descriptionAr: json['descriptionAr']?.toString(),
      descriptionEn: json['descriptionEn']?.toString(),
      coverImageUrl: json['coverImageUrl']?.toString(),
      bundlePrice: (json['bundlePrice'] as num?)?.toDouble() ?? 0,
      originalTotalPrice: (json['originalTotalPrice'] as num?)?.toDouble() ?? 0,
      discountPercent: (json['discountPercent'] as num?)?.toInt() ?? 0,
      isAvailable: json['isAvailable'] == true,
      availableBundleStock:
          (json['availableBundleStock'] as num?)?.toInt() ?? 0,
      items: ((json['items'] as List<dynamic>?) ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(SmartBundleItemModel.fromJson)
          .toList(),
    );
  }
}
