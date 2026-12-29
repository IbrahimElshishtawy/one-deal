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
