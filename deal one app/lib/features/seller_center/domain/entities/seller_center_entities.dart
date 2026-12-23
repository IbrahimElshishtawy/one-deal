enum SellerDealStatus {
  newInquiry('NEW_INQUIRY', 'استفسار جديد', 'New Inquiry'),
  contacted('CONTACTED', 'تم التواصل', 'Contacted'),
  negotiating('NEGOTIATING', 'قيد التفاوض', 'Negotiating'),
  agreed('AGREED', 'تم الاتفاق', 'Agreed'),
  completed('COMPLETED', 'مكتمل (بتأكيد البائع)', 'Completed (Seller-Reported)'),
  cancelled('CANCELLED', 'ملغي', 'Cancelled');

  final String apiValue;
  final String labelAr;
  final String labelEn;

  const SellerDealStatus(this.apiValue, this.labelAr, this.labelEn);

  String label({required bool isArabic}) => isArabic ? labelAr : labelEn;

  static SellerDealStatus fromApi(String? raw) {
    final upper = (raw ?? '').trim().toUpperCase();
    for (final s in values) {
      if (s.apiValue == upper) return s;
    }
    return SellerDealStatus.newInquiry;
  }
}

class SellerDashboardSummaryEntity {
  final int totalAds;
  final int activeAds;
  final int pendingAds;
  final int rejectedAds;
  final int soldOrRentedAds;
  final int draftAds;
  final int totalViews;
  final int totalFavorites;
  final int totalContacts;
  final int totalConversations;
  final int unreadConversations;
  final int pendingInquiries;
  final int completedDealsCount;
  final int totalDealsCount;

  const SellerDashboardSummaryEntity({
    required this.totalAds,
    required this.activeAds,
    this.pendingAds = 0,
    this.rejectedAds = 0,
    this.soldOrRentedAds = 0,
    this.draftAds = 0,
    required this.totalViews,
    required this.totalFavorites,
    required this.totalContacts,
    required this.totalConversations,
    required this.unreadConversations,
    required this.pendingInquiries,
    required this.completedDealsCount,
    required this.totalDealsCount,
  });

  factory SellerDashboardSummaryEntity.fromJson(Map<String, dynamic> json) {
    int n(String k) => (json[k] is num) ? (json[k] as num).toInt() : 0;
    return SellerDashboardSummaryEntity(
      totalAds: n('totalAds'),
      activeAds: n('activeAds'),
      pendingAds: n('pendingAds'),
      rejectedAds: n('rejectedAds'),
      soldOrRentedAds: n('soldOrRentedAds'),
      draftAds: n('draftAds'),
      totalViews: n('totalViews'),
      totalFavorites: n('totalFavorites'),
      totalContacts: n('totalContacts'),
      totalConversations: n('totalConversations'),
      unreadConversations: n('unreadConversations'),
      pendingInquiries: n('pendingInquiries'),
      completedDealsCount: n('completedDealsCount'),
      totalDealsCount: n('totalDealsCount'),
    );
  }
}

class SellerListingMediaItem {
  final String id;
  final String mediaType;
  final String storageKey;
  final String publicUrl;
  final String? thumbnailUrl;
  final int sortOrder;
  final bool isPrimary;

  const SellerListingMediaItem({
    required this.id,
    required this.mediaType,
    required this.storageKey,
    required this.publicUrl,
    this.thumbnailUrl,
    this.sortOrder = 0,
    this.isPrimary = false,
  });

  factory SellerListingMediaItem.fromJson(Map<String, dynamic> json) {
    return SellerListingMediaItem(
      id: json['id']?.toString() ?? '',
      mediaType: json['mediaType']?.toString() ?? 'image',
      storageKey: json['storageKey']?.toString() ?? '',
      publicUrl: json['publicUrl']?.toString() ?? '',
      thumbnailUrl: json['thumbnailUrl']?.toString(),
      sortOrder: (json['sortOrder'] is num) ? (json['sortOrder'] as num).toInt() : 0,
      isPrimary: json['isPrimary'] == true,
    );
  }
}

class SellerListingItemEntity {
  final String id;
  final String title;
  final String? description;
  final double price;
  final String currency;
  final String listingKind;
  final String moderationStatus;
  final String publicationStatus;
  final String availabilityStatus;
  final int? availableQuantity;
  final bool isAdminSuspended;
  final String? adminSuspensionReason;
  final String? rejectionReason;
  final String? moderationNotes;
  final String? categoryId;
  final String categorySlug;
  final String categoryNameAr;
  final String categoryNameEn;
  final String? parentCategoryId;
  final String? parentCategorySlug;
  final String? parentCategoryNameAr;
  final String? parentCategoryNameEn;
  final String? departmentSlug;
  final String? departmentNameAr;
  final String? departmentNameEn;
  final String? productDomain;
  final String? cityName;
  final String? governorateName;
  final String? areaName;
  final String? thumbnailUrl;
  final int mediaCount;
  final int viewsCount;
  final int favoritesCount;
  final int contactRevealsCount;
  final int inquiriesCount;
  final int completenessScore;
  final List<String> allowedActions;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final DateTime? expiresAt;

  const SellerListingItemEntity({
    required this.id,
    required this.title,
    this.description,
    required this.price,
    required this.currency,
    required this.listingKind,
    required this.moderationStatus,
    required this.publicationStatus,
    required this.availabilityStatus,
    this.availableQuantity,
    this.isAdminSuspended = false,
    this.adminSuspensionReason,
    this.rejectionReason,
    this.moderationNotes,
    this.categoryId,
    required this.categorySlug,
    required this.categoryNameAr,
    required this.categoryNameEn,
    this.parentCategoryId,
    this.parentCategorySlug,
    this.parentCategoryNameAr,
    this.parentCategoryNameEn,
    this.departmentSlug,
    this.departmentNameAr,
    this.departmentNameEn,
    this.productDomain,
    this.cityName,
    this.governorateName,
    this.areaName,
    this.thumbnailUrl,
    this.mediaCount = 0,
    required this.viewsCount,
    required this.favoritesCount,
    required this.contactRevealsCount,
    required this.inquiriesCount,
    this.completenessScore = 0,
    this.allowedActions = const [],
    this.createdAt,
    this.updatedAt,
    this.expiresAt,
  });

  // Orthogonal 3-axis lifecycle helpers matching backend listings-state-machine.ts
  String get _mod => moderationStatus.trim().toLowerCase();
  String get _pub => publicationStatus.trim().toLowerCase();
  String get _avail => availabilityStatus.trim().toLowerCase();

  bool get isArchived => _pub == 'archived';
  bool get isExpired => _pub == 'expired';
  bool get isPaused => _pub == 'hidden' && _mod == 'approved' && !isAdminSuspended;
  bool get isDraft => _mod == 'draft' && !isArchived;
  bool get isPendingReview => _mod == 'pending' && !isArchived;
  bool get isChangesRequired => _mod == 'changes_required' && !isArchived;
  bool get isRejected =>
      (_mod == 'rejected' || _mod == 'changes_required') && !isArchived;
  bool get isPublished =>
      _mod == 'approved' && _pub == 'published' && !isAdminSuspended;
  bool get isSoldOrCompleted => _avail == 'sold' || _avail == 'rented';

  String get resolvedDepartmentSlug {
    final dept = (departmentSlug ?? '').trim().toLowerCase();
    if (dept.isNotEmpty) return dept;
    final parent = (parentCategorySlug ?? '').trim().toLowerCase();
    if (parent.isNotEmpty) return parent;
    return categorySlug.trim().toLowerCase();
  }

  bool get isAppliancesDecor =>
      resolvedDepartmentSlug == 'home-appliances' ||
      productDomain == 'commerce';

  bool get isRealEstate =>
      resolvedDepartmentSlug == 'real-estate' ||
      productDomain == 'real_estate';

  String resolvedDepartmentLabel({required bool isArabic}) {
    if (isArabic) {
      if (departmentNameAr != null && departmentNameAr!.trim().isNotEmpty) {
        return departmentNameAr!.trim();
      }
      if (parentCategoryNameAr != null &&
          parentCategoryNameAr!.trim().isNotEmpty) {
        return parentCategoryNameAr!.trim();
      }
      return categoryNameAr;
    }
    if (departmentNameEn != null && departmentNameEn!.trim().isNotEmpty) {
      return departmentNameEn!.trim();
    }
    if (parentCategoryNameEn != null &&
        parentCategoryNameEn!.trim().isNotEmpty) {
      return parentCategoryNameEn!.trim();
    }
    return categoryNameEn;
  }

  String? get displayLocation {
    final parts = <String>[
      if (cityName != null && cityName!.trim().isNotEmpty) cityName!.trim(),
      if (governorateName != null &&
          governorateName!.trim().isNotEmpty &&
          governorateName!.trim() != cityName?.trim())
        governorateName!.trim(),
    ];
    if (parts.isEmpty && areaName != null && areaName!.trim().isNotEmpty) {
      return areaName!.trim();
    }
    return parts.isEmpty ? null : parts.join('، ');
  }

  /// True when backend provides an `expiresAt` within the next 3 days (and not yet expired).
  bool get isExpiringSoon {
    if (expiresAt == null || isExpired || isArchived) return false;
    final remaining = expiresAt!.difference(DateTime.now());
    return !remaining.isNegative && remaining.inDays <= 3;
  }

  factory SellerListingItemEntity.fromJson(Map<String, dynamic> json) {
    int n(String k) => (json[k] is num) ? (json[k] as num).toInt() : 0;
    final rawPrice = json['price'];
    final price = rawPrice is num
        ? rawPrice.toDouble()
        : (double.tryParse(rawPrice?.toString() ?? '') ?? 0.0);
    final rawActions = json['allowedActions'] is List
        ? (json['allowedActions'] as List).map((e) => e.toString()).toList()
        : const <String>[];
    return SellerListingItemEntity(
      id: json['id']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      description: json['description']?.toString(),
      price: price,
      currency: json['currency']?.toString() ?? 'EGP',
      listingKind: json['listingKind']?.toString() ?? 'sale',
      moderationStatus: json['moderationStatus']?.toString() ?? 'approved',
      publicationStatus: json['publicationStatus']?.toString() ?? 'published',
      availabilityStatus: json['availabilityStatus']?.toString() ?? 'available',
      departmentSlug: json['departmentSlug']?.toString(),
      departmentNameAr: json['departmentNameAr']?.toString(),
      departmentNameEn: json['departmentNameEn']?.toString(),
      productDomain: json['productDomain']?.toString(),
      availableQuantity: (json['availableQuantity'] is num)
          ? (json['availableQuantity'] as num).toInt()
          : int.tryParse(json['availableQuantity']?.toString() ?? ''),
      isAdminSuspended: json['isAdminSuspended'] == true,
      adminSuspensionReason: json['adminSuspensionReason']?.toString(),
      rejectionReason: json['rejectionReason']?.toString(),
      moderationNotes: json['moderationNotes']?.toString(),
      categoryId: json['categoryId']?.toString(),
      categorySlug: json['categorySlug']?.toString() ?? '',
      categoryNameAr: json['categoryNameAr']?.toString() ?? '',
      categoryNameEn: json['categoryNameEn']?.toString() ?? '',
      parentCategoryId: json['parentCategoryId']?.toString(),
      parentCategorySlug: json['parentCategorySlug']?.toString(),
      parentCategoryNameAr: json['parentCategoryNameAr']?.toString(),
      parentCategoryNameEn: json['parentCategoryNameEn']?.toString(),
      cityName: json['cityName']?.toString(),
      governorateName: json['governorateName']?.toString(),
      areaName: json['areaName']?.toString(),
      thumbnailUrl: json['thumbnailUrl']?.toString(),
      mediaCount: n('mediaCount'),
      viewsCount: n('viewsCount'),
      favoritesCount: n('favoritesCount'),
      contactRevealsCount: n('contactRevealsCount'),
      inquiriesCount: n('inquiriesCount'),
      completenessScore: n('completenessScore'),
      allowedActions: rawActions,
      createdAt: DateTime.tryParse(json['createdAt']?.toString() ?? ''),
      updatedAt: DateTime.tryParse(json['updatedAt']?.toString() ?? ''),
      expiresAt: DateTime.tryParse(json['expiresAt']?.toString() ?? ''),
    );
  }
}

class SellerListingDetailEntity {
  final SellerListingItemEntity listing;
  final int availableQuantity;
  final String? districtName;
  final String? street;
  final String? fullAddress;
  final int viewingsCount;
  final Map<String, dynamic> attributes;
  final List<SellerListingMediaItem> media;
  final List<Map<String, dynamic>> moderationHistory;

  const SellerListingDetailEntity({
    required this.listing,
    this.availableQuantity = 1,
    this.districtName,
    this.street,
    this.fullAddress,
    this.viewingsCount = 0,
    this.attributes = const {},
    this.media = const [],
    this.moderationHistory = const [],
  });

  factory SellerListingDetailEntity.fromJson(Map<String, dynamic> json) {
    final rawMedia = json['media'] is List ? json['media'] as List : const [];
    final rawHistory = json['moderationHistory'] is List
        ? json['moderationHistory'] as List
        : const [];
    return SellerListingDetailEntity(
      listing: SellerListingItemEntity.fromJson(json),
      availableQuantity: (json['availableQuantity'] is num)
          ? (json['availableQuantity'] as num).toInt()
          : 1,
      districtName: json['districtName']?.toString(),
      street: json['street']?.toString(),
      fullAddress: json['fullAddress']?.toString(),
      viewingsCount: (json['viewingsCount'] is num)
          ? (json['viewingsCount'] as num).toInt()
          : 0,
      attributes: json['attributes'] is Map
          ? Map<String, dynamic>.from(json['attributes'] as Map)
          : const {},
      media: rawMedia
          .whereType<Map>()
          .map((m) => SellerListingMediaItem.fromJson(Map<String, dynamic>.from(m)))
          .toList(),
      moderationHistory: rawHistory
          .whereType<Map>()
          .map((m) => Map<String, dynamic>.from(m))
          .toList(),
    );
  }
}

class SellerInboxConversationEntity {
  final String id;
  final String listingId;
  final String listingTitle;
  final double listingPrice;
  final String? listingThumbnailUrl;
  final String customerUserId;
  final String customerName;
  final String? customerAvatarUrl;
  final String lastMessageText;
  final DateTime? lastMessageAt;
  final int unreadCount;

  const SellerInboxConversationEntity({
    required this.id,
    required this.listingId,
    required this.listingTitle,
    required this.listingPrice,
    this.listingThumbnailUrl,
    required this.customerUserId,
    required this.customerName,
    this.customerAvatarUrl,
    required this.lastMessageText,
    this.lastMessageAt,
    required this.unreadCount,
  });

  factory SellerInboxConversationEntity.fromJson(Map<String, dynamic> json) {
    final rawPrice = json['listingPrice'];
    return SellerInboxConversationEntity(
      id: json['id']?.toString() ?? '',
      listingId: json['listingId']?.toString() ?? '',
      listingTitle: json['listingTitle']?.toString() ?? '',
      listingPrice: rawPrice is num ? rawPrice.toDouble() : 0.0,
      listingThumbnailUrl: json['listingThumbnailUrl']?.toString(),
      customerUserId: json['customerUserId']?.toString() ?? '',
      customerName: json['customerName']?.toString() ?? 'Customer',
      customerAvatarUrl: json['customerAvatarUrl']?.toString(),
      lastMessageText: json['lastMessageText']?.toString() ?? '',
      lastMessageAt: DateTime.tryParse(json['lastMessageAt']?.toString() ?? ''),
      unreadCount: (json['unreadCount'] is num)
          ? (json['unreadCount'] as num).toInt()
          : 0,
    );
  }
}

class SellerActivityItemEntity {
  final String id;
  final String type;
  final String title;
  final String subtitle;
  final DateTime? timestamp;

  const SellerActivityItemEntity({
    required this.id,
    required this.type,
    required this.title,
    required this.subtitle,
    this.timestamp,
  });

  factory SellerActivityItemEntity.fromJson(Map<String, dynamic> json) {
    return SellerActivityItemEntity(
      id: json['id']?.toString() ?? '',
      type: json['type']?.toString() ?? 'activity',
      title: json['title']?.toString() ?? '',
      subtitle: json['subtitle']?.toString() ?? '',
      timestamp: DateTime.tryParse(json['timestamp']?.toString() ?? ''),
    );
  }
}

class SellerDashboardEntity {
  final SellerDashboardSummaryEntity summary;
  final List<SellerListingItemEntity> topListings;
  final List<SellerInboxConversationEntity> recentConversations;
  final List<SellerActivityItemEntity> recentActivities;
  final bool hasDedicatedSocialPosts;
  final bool v1SalesCrmSellerReportedOnly;

  const SellerDashboardEntity({
    required this.summary,
    required this.topListings,
    required this.recentConversations,
    required this.recentActivities,
    this.hasDedicatedSocialPosts = false,
    this.v1SalesCrmSellerReportedOnly = true,
  });

  factory SellerDashboardEntity.fromJson(Map<String, dynamic> json) {
    final caps = json['capabilities'] is Map
        ? Map<String, dynamic>.from(json['capabilities'] as Map)
        : const <String, dynamic>{};
    return SellerDashboardEntity(
      summary: SellerDashboardSummaryEntity.fromJson(
        json['summary'] is Map
            ? Map<String, dynamic>.from(json['summary'] as Map)
            : const {},
      ),
      topListings: (json['topListings'] is List)
          ? (json['topListings'] as List)
              .whereType<Map>()
              .map((m) => SellerListingItemEntity.fromJson(
                    Map<String, dynamic>.from(m),
                  ))
              .toList()
          : const [],
      recentConversations: (json['recentConversations'] is List)
          ? (json['recentConversations'] as List)
              .whereType<Map>()
              .map((m) => SellerInboxConversationEntity.fromJson(
                    Map<String, dynamic>.from(m),
                  ))
              .toList()
          : const [],
      recentActivities: (json['recentActivities'] is List)
          ? (json['recentActivities'] as List)
              .whereType<Map>()
              .map((m) => SellerActivityItemEntity.fromJson(
                    Map<String, dynamic>.from(m),
                  ))
              .toList()
          : const [],
      hasDedicatedSocialPosts: caps['hasDedicatedSocialPosts'] == true,
      v1SalesCrmSellerReportedOnly:
          caps['v1SalesCrmSellerReportedOnly'] != false,
    );
  }
}

class SellerInteractionItemEntity {
  final String id;
  final String type;
  final String? listingId;
  final String listingTitle;
  final String actorName;
  final String summary;
  final DateTime? createdAt;

  const SellerInteractionItemEntity({
    required this.id,
    required this.type,
    this.listingId,
    required this.listingTitle,
    required this.actorName,
    required this.summary,
    this.createdAt,
  });

  factory SellerInteractionItemEntity.fromJson(Map<String, dynamic> json) {
    return SellerInteractionItemEntity(
      id: json['id']?.toString() ?? '',
      type: json['type']?.toString() ?? 'inquiry',
      listingId: json['listingId']?.toString(),
      listingTitle: json['listingTitle']?.toString() ?? '',
      actorName: json['actorName']?.toString() ?? 'Customer',
      summary: json['summary']?.toString() ?? '',
      createdAt: DateTime.tryParse(json['createdAt']?.toString() ?? ''),
    );
  }
}

class SellerInteractionsResultEntity {
  final int views;
  final int contactRequests;
  final int favorites;
  final int inquiries;
  final int bookings;
  final List<SellerInteractionItemEntity> items;
  final int total;

  const SellerInteractionsResultEntity({
    required this.views,
    required this.contactRequests,
    required this.favorites,
    required this.inquiries,
    required this.bookings,
    required this.items,
    required this.total,
  });

  factory SellerInteractionsResultEntity.fromJson(Map<String, dynamic> json) {
    final s = json['summary'] is Map
        ? Map<String, dynamic>.from(json['summary'] as Map)
        : const <String, dynamic>{};
    int n(String k) => (s[k] is num) ? (s[k] as num).toInt() : 0;
    final list = (json['items'] is List)
        ? (json['items'] as List)
            .whereType<Map>()
            .map((m) => SellerInteractionItemEntity.fromJson(
                  Map<String, dynamic>.from(m),
                ))
            .toList()
        : const <SellerInteractionItemEntity>[];
    final meta = json['meta'] is Map
        ? Map<String, dynamic>.from(json['meta'] as Map)
        : const <String, dynamic>{};
    return SellerInteractionsResultEntity(
      views: n('views'),
      contactRequests: n('contactRequests'),
      favorites: n('favorites'),
      inquiries: n('inquiries'),
      bookings: n('bookings'),
      items: list,
      total: (meta['total'] is num) ? (meta['total'] as num).toInt() : list.length,
    );
  }
}

class SellerDealEntity {
  final String id;
  final String listingId;
  final String listingTitle;
  final String? listingThumbnailUrl;
  final String customerName;
  final String? customerReference;
  final double initialPrice;
  final double? agreedPrice;
  final String currency;
  final SellerDealStatus status;
  final bool sellerReportedOnly;
  final String? notes;
  final DateTime? completedAt;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const SellerDealEntity({
    required this.id,
    required this.listingId,
    required this.listingTitle,
    this.listingThumbnailUrl,
    required this.customerName,
    this.customerReference,
    required this.initialPrice,
    this.agreedPrice,
    required this.currency,
    required this.status,
    this.sellerReportedOnly = true,
    this.notes,
    this.completedAt,
    this.createdAt,
    this.updatedAt,
  });

  factory SellerDealEntity.fromJson(Map<String, dynamic> json) {
    double? d(dynamic v) =>
        v is num ? v.toDouble() : double.tryParse(v?.toString() ?? '');
    return SellerDealEntity(
      id: json['id']?.toString() ?? '',
      listingId: json['listingId']?.toString() ?? '',
      listingTitle: json['listingTitle']?.toString() ?? '',
      listingThumbnailUrl: json['listingThumbnailUrl']?.toString(),
      customerName: json['customerName']?.toString() ?? '',
      customerReference: json['customerReference']?.toString(),
      initialPrice: d(json['initialPrice']) ?? 0.0,
      agreedPrice: d(json['agreedPrice']),
      currency: json['currency']?.toString() ?? 'EGP',
      status: SellerDealStatus.fromApi(json['status']?.toString()),
      sellerReportedOnly: json['sellerReportedOnly'] != false,
      notes: json['notes']?.toString(),
      completedAt: DateTime.tryParse(json['completedAt']?.toString() ?? ''),
      createdAt: DateTime.tryParse(json['createdAt']?.toString() ?? ''),
      updatedAt: DateTime.tryParse(json['updatedAt']?.toString() ?? ''),
    );
  }
}

class SellerDailyPoint {
  final String date;
  final int inquiries;
  final int deals;

  const SellerDailyPoint({
    required this.date,
    required this.inquiries,
    required this.deals,
  });

  factory SellerDailyPoint.fromJson(Map<String, dynamic> json) {
    int n(String k) => (json[k] is num) ? (json[k] as num).toInt() : 0;
    return SellerDailyPoint(
      date: json['date']?.toString() ?? '',
      inquiries: n('inquiries'),
      deals: n('deals'),
    );
  }
}

class SellerAnalyticsEntity {
  final String range;
  final int totalAds;
  final int activeAds;
  final int totalViews;
  final int totalFavorites;
  final int customerInquiries;
  final int conversationsCount;
  final int completedSellerReportedDeals;
  final int responseRatePercent;
  final List<SellerListingItemEntity> topPerformingAds;
  final List<SellerDailyPoint> dailySeries;

  const SellerAnalyticsEntity({
    required this.range,
    required this.totalAds,
    required this.activeAds,
    required this.totalViews,
    required this.totalFavorites,
    required this.customerInquiries,
    required this.conversationsCount,
    required this.completedSellerReportedDeals,
    required this.responseRatePercent,
    required this.topPerformingAds,
    required this.dailySeries,
  });

  factory SellerAnalyticsEntity.fromJson(Map<String, dynamic> json) {
    final m = json['metrics'] is Map
        ? Map<String, dynamic>.from(json['metrics'] as Map)
        : const <String, dynamic>{};
    int n(String k) => (m[k] is num) ? (m[k] as num).toInt() : 0;
    return SellerAnalyticsEntity(
      range: json['range']?.toString() ?? '30d',
      totalAds: n('totalAds'),
      activeAds: n('activeAds'),
      totalViews: n('totalViews'),
      totalFavorites: n('totalFavorites'),
      customerInquiries: n('customerInquiries'),
      conversationsCount: n('conversationsCount'),
      completedSellerReportedDeals: n('completedSellerReportedDeals'),
      responseRatePercent: n('responseRatePercent'),
      topPerformingAds: (json['topPerformingAds'] is List)
          ? (json['topPerformingAds'] as List)
              .whereType<Map>()
              .map((e) => SellerListingItemEntity.fromJson(
                    Map<String, dynamic>.from(e),
                  ))
              .toList()
          : const [],
      dailySeries: (json['dailySeries'] is List)
          ? (json['dailySeries'] as List)
              .whereType<Map>()
              .map((e) => SellerDailyPoint.fromJson(
                    Map<String, dynamic>.from(e),
                  ))
              .toList()
          : const [],
    );
  }
}
