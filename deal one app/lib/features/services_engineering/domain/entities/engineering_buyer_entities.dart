enum EngineeringLocationType {
  home('HOME', 'منزل', 'Home'),
  office('OFFICE', 'مكتب', 'Office'),
  projectSite('PROJECT_SITE', 'موقع مشروع', 'Project Site'),
  workSite('WORK_SITE', 'موقع عمل', 'Work Site'),
  other('OTHER', 'موقع آخر', 'Other');

  final String apiValue;
  final String labelAr;
  final String labelEn;

  const EngineeringLocationType(this.apiValue, this.labelAr, this.labelEn);

  String localizedLabel(bool isArabic) => isArabic ? labelAr : labelEn;

  static EngineeringLocationType fromApi(String? raw) {
    final normalized = (raw ?? '').toUpperCase().trim();
    for (final value in values) {
      if (value.apiValue == normalized) return value;
    }
    return EngineeringLocationType.projectSite;
  }
}

class EngineeringSavedLocationEntity {
  final String id;
  final String label;
  final EngineeringLocationType locationType;
  final String address;
  final String? governorateName;
  final String? cityName;
  final double latitude;
  final double longitude;
  final String? placeId;
  final String? notes;
  final bool isDefault;
  final DateTime? updatedAt;

  const EngineeringSavedLocationEntity({
    required this.id,
    required this.label,
    required this.locationType,
    required this.address,
    required this.latitude,
    required this.longitude,
    this.governorateName,
    this.cityName,
    this.placeId,
    this.notes,
    this.isDefault = false,
    this.updatedAt,
  });

  factory EngineeringSavedLocationEntity.fromJson(Map<String, dynamic> json) {
    return EngineeringSavedLocationEntity(
      id: (json['id'] ?? '').toString(),
      label: (json['label'] ?? '').toString(),
      locationType: EngineeringLocationType.fromApi(
        json['locationType']?.toString(),
      ),
      address: (json['address'] ?? '').toString(),
      governorateName: json['governorateName']?.toString(),
      cityName: json['cityName']?.toString(),
      latitude: (json['latitude'] as num?)?.toDouble() ?? 30.0444,
      longitude: (json['longitude'] as num?)?.toDouble() ?? 31.2357,
      placeId: json['placeId']?.toString(),
      notes: json['notes']?.toString(),
      isDefault: json['isDefault'] == true,
      updatedAt: DateTime.tryParse((json['updatedAt'] ?? '').toString()),
    );
  }
}

class EngineeringLocationInput {
  final String label;
  final EngineeringLocationType locationType;
  final String address;
  final double latitude;
  final double longitude;
  final String? governorateName;
  final String? cityName;
  final String? placeId;
  final String? notes;
  final bool isDefault;

  const EngineeringLocationInput({
    required this.label,
    required this.locationType,
    required this.address,
    required this.latitude,
    required this.longitude,
    this.governorateName,
    this.cityName,
    this.placeId,
    this.notes,
    this.isDefault = false,
  });

  Map<String, dynamic> toJson() => {
        'label': label.trim(),
        'locationType': locationType.apiValue,
        'address': address.trim(),
        'latitude': latitude,
        'longitude': longitude,
        if (governorateName != null && governorateName!.trim().isNotEmpty)
          'governorateName': governorateName!.trim(),
        if (cityName != null && cityName!.trim().isNotEmpty)
          'cityName': cityName!.trim(),
        if (placeId != null && placeId!.trim().isNotEmpty)
          'placeId': placeId!.trim(),
        if (notes != null && notes!.trim().isNotEmpty) 'notes': notes!.trim(),
        'isDefault': isDefault,
      };
}

enum EngineeringFavoritesTab {
  services('services', 'الخدمات الهندسية', 'Services'),
  engineers('engineers', 'المهندسون', 'Engineers'),
  offices('offices', 'المكاتب والشركات', 'Offices & Firms');

  final String apiValue;
  final String labelAr;
  final String labelEn;

  const EngineeringFavoritesTab(this.apiValue, this.labelAr, this.labelEn);

  String localizedLabel(bool isArabic) => isArabic ? labelAr : labelEn;
}

class EngineeringFavoriteItemEntity {
  final String favoriteId;
  final String targetId;
  final EngineeringFavoritesTab tab;
  final String title;
  final String? subtitle;
  final String? imageUrl;
  final double? price;
  final String? currency;
  final String? verificationStatus;

  const EngineeringFavoriteItemEntity({
    required this.favoriteId,
    required this.targetId,
    required this.tab,
    required this.title,
    this.subtitle,
    this.imageUrl,
    this.price,
    this.currency,
    this.verificationStatus,
  });

  factory EngineeringFavoriteItemEntity.fromJson(
    Map<String, dynamic> json,
    EngineeringFavoritesTab tab,
  ) {
    if (tab == EngineeringFavoritesTab.services) {
      final category = json['category'] is Map
          ? Map<String, dynamic>.from(json['category'] as Map)
          : const <String, dynamic>{};
      final provider = json['provider'] is Map
          ? Map<String, dynamic>.from(json['provider'] as Map)
          : const <String, dynamic>{};
      return EngineeringFavoriteItemEntity(
        favoriteId: (json['favoriteId'] ?? '').toString(),
        targetId: (json['listingId'] ?? '').toString(),
        tab: tab,
        title: (json['title'] ?? '').toString(),
        subtitle: provider['displayName']?.toString() ??
            category['nameAr']?.toString(),
        imageUrl: json['thumbnailUrl']?.toString(),
        price: (json['price'] as num?)?.toDouble(),
        currency: json['currency']?.toString(),
        verificationStatus: provider['verificationStatus']?.toString(),
      );
    }

    return EngineeringFavoriteItemEntity(
      favoriteId: (json['favoriteId'] ?? '').toString(),
      targetId: (json['accountId'] ?? '').toString(),
      tab: tab,
      title: (json['displayName'] ?? '').toString(),
      subtitle: json['accountType']?.toString(),
      imageUrl: json['logoUrl']?.toString(),
      verificationStatus: json['verificationStatus']?.toString(),
    );
  }
}

class EngineeringTransactionSummaryEntity {
  final String id;
  final String transactionType;
  final String currentStatus;
  final bool isDisputed;
  final String? conversationId;
  final double? agreedAmount;
  final String currency;
  final String? agreementStatus;
  final String? paymentStatus;
  final DateTime? updatedAt;

  const EngineeringTransactionSummaryEntity({
    required this.id,
    required this.transactionType,
    required this.currentStatus,
    this.isDisputed = false,
    this.conversationId,
    this.agreedAmount,
    this.currency = 'EGP',
    this.agreementStatus,
    this.paymentStatus,
    this.updatedAt,
  });

  factory EngineeringTransactionSummaryEntity.fromJson(
    Map<String, dynamic> json,
  ) {
    return EngineeringTransactionSummaryEntity(
      id: (json['id'] ?? '').toString(),
      transactionType: (json['transactionType'] ?? '').toString(),
      currentStatus: (json['currentStatus'] ?? '').toString(),
      isDisputed: json['isDisputed'] == true,
      conversationId: json['conversationId']?.toString(),
      agreedAmount: (json['agreedAmount'] as num?)?.toDouble(),
      currency: (json['currency'] ?? 'EGP').toString(),
      agreementStatus: json['agreementStatus']?.toString(),
      paymentStatus: json['paymentStatus']?.toString(),
      updatedAt: DateTime.tryParse((json['updatedAt'] ?? '').toString()),
    );
  }
}

class EngineeringDocumentEntity {
  final String id;
  final String category; // agreement, quote, payment
  final String transactionId;
  final String title;
  final String? providerName;
  final String status;
  final int versionNumber;
  final double amount;
  final String currency;
  final DateTime? updatedAt;

  const EngineeringDocumentEntity({
    required this.id,
    required this.category,
    required this.transactionId,
    required this.title,
    this.providerName,
    required this.status,
    this.versionNumber = 1,
    this.amount = 0,
    this.currency = 'EGP',
    this.updatedAt,
  });

  factory EngineeringDocumentEntity.fromJson(Map<String, dynamic> json) {
    return EngineeringDocumentEntity(
      id: (json['id'] ?? '').toString(),
      category: (json['category'] ?? 'agreement').toString(),
      transactionId: (json['transactionId'] ?? '').toString(),
      title: (json['title'] ?? '').toString(),
      providerName: json['providerName']?.toString(),
      status: (json['status'] ?? '').toString(),
      versionNumber: (json['versionNumber'] as num?)?.toInt() ?? 1,
      amount: (json['amount'] as num?)?.toDouble() ?? 0,
      currency: (json['currency'] ?? 'EGP').toString(),
      updatedAt: DateTime.tryParse((json['updatedAt'] ?? '').toString()),
    );
  }
}

class EngineeringReviewEntity {
  final String id;
  final String listingId;
  final String? serviceTitle;
  final String? providerName;
  final int rating;
  final String? comment;
  final String? sellerReply;
  final DateTime? createdAt;

  const EngineeringReviewEntity({
    required this.id,
    required this.listingId,
    this.serviceTitle,
    this.providerName,
    required this.rating,
    this.comment,
    this.sellerReply,
    this.createdAt,
  });

  factory EngineeringReviewEntity.fromJson(Map<String, dynamic> json) {
    return EngineeringReviewEntity(
      id: (json['id'] ?? '').toString(),
      listingId: (json['listingId'] ?? '').toString(),
      serviceTitle: json['serviceTitle']?.toString(),
      providerName: json['providerName']?.toString(),
      rating: (json['rating'] as num?)?.toInt() ?? 5,
      comment: json['comment']?.toString(),
      sellerReply: json['sellerReply']?.toString(),
      createdAt: DateTime.tryParse((json['createdAt'] ?? '').toString()),
    );
  }
}

class PendingEngineeringReviewEntity {
  final String transactionId;
  final String listingId;
  final DateTime? completedAt;

  const PendingEngineeringReviewEntity({
    required this.transactionId,
    required this.listingId,
    this.completedAt,
  });

  factory PendingEngineeringReviewEntity.fromJson(Map<String, dynamic> json) {
    return PendingEngineeringReviewEntity(
      transactionId: (json['transactionId'] ?? '').toString(),
      listingId: (json['listingId'] ?? '').toString(),
      completedAt: DateTime.tryParse((json['completedAt'] ?? '').toString()),
    );
  }
}

class EngineeringReviewsBundle {
  final List<EngineeringReviewEntity> submitted;
  final List<PendingEngineeringReviewEntity> pending;

  const EngineeringReviewsBundle({
    this.submitted = const [],
    this.pending = const [],
  });
}
