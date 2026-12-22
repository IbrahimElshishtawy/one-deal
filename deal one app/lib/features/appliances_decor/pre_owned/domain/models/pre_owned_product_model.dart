class PreOwnedWarrantyModel {
  final String providerName;
  final String warrantyType;
  final DateTime expiresAt;

  const PreOwnedWarrantyModel({
    required this.providerName,
    required this.warrantyType,
    required this.expiresAt,
  });

  factory PreOwnedWarrantyModel.fromJson(Map<String, dynamic> json) {
    return PreOwnedWarrantyModel(
      providerName: (json['providerName'] ?? '').toString(),
      warrantyType: (json['warrantyType'] ?? '').toString(),
      expiresAt:
          DateTime.tryParse((json['expiresAt'] ?? '').toString()) ??
          DateTime.fromMillisecondsSinceEpoch(0),
    );
  }
}

class PreOwnedProductModel {
  final String id;
  final String title;
  final double price;
  final String currency;
  final String availabilityStatus;
  final int availableQuantity;
  final String? imageUrl;
  final String conditionGrade; // NEW, USED, REFURBISHED, EXCELLENT
  final int? usageDurationMonths;
  final bool isInspectionVerified;
  final bool isWarrantyVerified;
  final PreOwnedWarrantyModel? warranty;

  const PreOwnedProductModel({
    required this.id,
    required this.title,
    required this.price,
    required this.currency,
    required this.availabilityStatus,
    required this.availableQuantity,
    this.imageUrl,
    required this.conditionGrade,
    this.usageDurationMonths,
    required this.isInspectionVerified,
    required this.isWarrantyVerified,
    this.warranty,
  });

  factory PreOwnedProductModel.fromJson(Map<String, dynamic> json) {
    final warrantyJson = json['warranty'];
    return PreOwnedProductModel(
      id: (json['id'] ?? '').toString(),
      title: (json['title'] ?? '').toString(),
      price: (json['price'] as num?)?.toDouble() ?? 0,
      currency: (json['currency'] ?? 'EGP').toString(),
      availabilityStatus: (json['availabilityStatus'] ?? 'available').toString(),
      availableQuantity: (json['availableQuantity'] as num?)?.toInt() ?? 0,
      imageUrl: json['imageUrl']?.toString(),
      conditionGrade: (json['conditionGrade'] ?? 'USED').toString(),
      usageDurationMonths: (json['usageDurationMonths'] as num?)?.toInt(),
      isInspectionVerified: json['isInspectionVerified'] == true,
      isWarrantyVerified: json['isWarrantyVerified'] == true,
      warranty: warrantyJson is Map<String, dynamic>
          ? PreOwnedWarrantyModel.fromJson(warrantyJson)
          : null,
    );
  }
}
