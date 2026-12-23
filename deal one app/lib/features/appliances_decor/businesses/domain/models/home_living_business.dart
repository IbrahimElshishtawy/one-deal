class HomeLivingBranchSummary {
  final String id;
  final String name;
  final String address;
  final String? phone;
  final bool isMain;

  const HomeLivingBranchSummary({
    required this.id,
    required this.name,
    required this.address,
    this.phone,
    this.isMain = false,
  });

  factory HomeLivingBranchSummary.fromJson(Map<String, dynamic> json) {
    return HomeLivingBranchSummary(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      address: json['address']?.toString() ?? '',
      phone: json['phone']?.toString(),
      isMain: json['isMain'] == true,
    );
  }
}

class HomeLivingBusinessSummary {
  final String businessId;
  final String accountId;
  final String businessName;
  final String businessType;
  final String? description;
  final String? logoUrl;
  final String? coverImageUrl;
  final String? city;
  final String? district;
  final String slug;
  final bool isVerified;
  final int branchesCount;
  final int activeProductsCount;

  const HomeLivingBusinessSummary({
    required this.businessId,
    required this.accountId,
    required this.businessName,
    required this.businessType,
    this.description,
    this.logoUrl,
    this.coverImageUrl,
    this.city,
    this.district,
    required this.slug,
    required this.isVerified,
    required this.branchesCount,
    required this.activeProductsCount,
  });

  factory HomeLivingBusinessSummary.fromJson(Map<String, dynamic> json) {
    return HomeLivingBusinessSummary(
      businessId: json['businessId']?.toString() ?? '',
      accountId: json['accountId']?.toString() ?? '',
      businessName: json['businessName']?.toString() ?? '',
      businessType: json['businessType']?.toString() ?? 'company',
      description: json['description']?.toString(),
      logoUrl: json['logoUrl']?.toString(),
      coverImageUrl: json['coverImageUrl']?.toString(),
      city: json['city']?.toString(),
      district: json['district']?.toString(),
      slug: json['slug']?.toString() ?? '',
      isVerified: json['isVerified'] == true,
      branchesCount: (json['branchesCount'] as num?)?.toInt() ?? 0,
      activeProductsCount: (json['activeProductsCount'] as num?)?.toInt() ?? 0,
    );
  }
}

class HomeLivingBusinessDetail extends HomeLivingBusinessSummary {
  final String? contactPhone;
  final String? address;
  final String? websiteUrl;
  final int activeBundlesCount;
  final List<HomeLivingBranchSummary> branches;

  const HomeLivingBusinessDetail({
    required super.businessId,
    required super.accountId,
    required super.businessName,
    required super.businessType,
    super.description,
    super.logoUrl,
    super.coverImageUrl,
    super.city,
    super.district,
    required super.slug,
    required super.isVerified,
    required super.branchesCount,
    required super.activeProductsCount,
    this.contactPhone,
    this.address,
    this.websiteUrl,
    this.activeBundlesCount = 0,
    this.branches = const [],
  });

  factory HomeLivingBusinessDetail.fromJson(Map<String, dynamic> json) {
    final stats = json['stats'] is Map
        ? Map<String, dynamic>.from(json['stats'] as Map)
        : const <String, dynamic>{};
    final rawBranches = json['branches'] as List? ?? const [];
    return HomeLivingBusinessDetail(
      businessId: json['businessId']?.toString() ?? '',
      accountId: json['accountId']?.toString() ?? '',
      businessName: json['businessName']?.toString() ?? '',
      businessType: json['businessType']?.toString() ?? 'company',
      description: json['description']?.toString(),
      logoUrl: json['logoUrl']?.toString(),
      coverImageUrl: json['coverImageUrl']?.toString(),
      city: json['city']?.toString(),
      district: json['district']?.toString(),
      slug: json['slug']?.toString() ?? '',
      isVerified: json['isVerified'] == true,
      branchesCount: (stats['branchesCount'] as num?)?.toInt() ?? rawBranches.length,
      activeProductsCount: (stats['activeProductsCount'] as num?)?.toInt() ?? 0,
      activeBundlesCount: (stats['activeBundlesCount'] as num?)?.toInt() ?? 0,
      contactPhone: json['contactPhone']?.toString(),
      address: json['address']?.toString(),
      websiteUrl: json['websiteUrl']?.toString(),
      branches: rawBranches
          .whereType<Map>()
          .map((e) => HomeLivingBranchSummary.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
    );
  }
}
