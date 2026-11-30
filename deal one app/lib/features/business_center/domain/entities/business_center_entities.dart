import 'package:market_space/features/membership/domain/entities/membership_entities.dart';

class BusinessIdentityEntity {
  final String accountId;
  final String displayName;
  final String? logoUrl;
  final String accountType;
  final String verificationStatus;

  const BusinessIdentityEntity({
    required this.accountId,
    required this.displayName,
    this.logoUrl,
    required this.accountType,
    required this.verificationStatus,
  });

  factory BusinessIdentityEntity.fromJson(Map<String, dynamic> json) {
    return BusinessIdentityEntity(
      accountId: (json['accountId'] ?? '').toString(),
      displayName: (json['displayName'] ?? '').toString(),
      logoUrl: json['logoUrl']?.toString(),
      accountType: (json['accountType'] ?? '').toString(),
      verificationStatus: (json['verificationStatus'] ?? '').toString(),
    );
  }
}

class BusinessOverviewStatsEntity {
  final int activeListings;
  final int pendingListings;
  final int newInquiries;
  final int unreadConversations;
  final int totalListingViews;
  final int approvedBusinessActivities;

  const BusinessOverviewStatsEntity({
    required this.activeListings,
    required this.pendingListings,
    required this.newInquiries,
    required this.unreadConversations,
    required this.totalListingViews,
    required this.approvedBusinessActivities,
  });

  factory BusinessOverviewStatsEntity.fromJson(Map<String, dynamic> json) {
    int readInt(String key) =>
        json[key] is num ? (json[key] as num).toInt() : 0;
    return BusinessOverviewStatsEntity(
      activeListings: readInt('activeListings'),
      pendingListings: readInt('pendingListings'),
      newInquiries: readInt('newInquiries'),
      unreadConversations: readInt('unreadConversations'),
      totalListingViews: readInt('totalListingViews'),
      approvedBusinessActivities: readInt('approvedBusinessActivities'),
    );
  }
}

class BusinessQuickActionEntity {
  final String id;
  final String labelAr;
  final String labelEn;
  final String permission;
  final String? sectionSlug;

  const BusinessQuickActionEntity({
    required this.id,
    required this.labelAr,
    required this.labelEn,
    required this.permission,
    this.sectionSlug,
  });

  String label(bool isArabic) => isArabic ? labelAr : labelEn;

  factory BusinessQuickActionEntity.fromJson(Map<String, dynamic> json) {
    return BusinessQuickActionEntity(
      id: (json['id'] ?? '').toString(),
      labelAr: (json['labelAr'] ?? '').toString(),
      labelEn: (json['labelEn'] ?? '').toString(),
      permission: (json['permission'] ?? '').toString(),
      sectionSlug: json['sectionSlug']?.toString(),
    );
  }
}

class BusinessCenterOverviewEntity {
  final BusinessIdentityEntity? businessIdentity;
  final int approvedActivitiesCount;
  final List<String> approvedSections;
  final BusinessOverviewStatsEntity stats;
  final List<BusinessQuickActionEntity> quickActions;

  const BusinessCenterOverviewEntity({
    this.businessIdentity,
    required this.approvedActivitiesCount,
    required this.approvedSections,
    required this.stats,
    required this.quickActions,
  });

  factory BusinessCenterOverviewEntity.fromJson(Map<String, dynamic> json) {
    return BusinessCenterOverviewEntity(
      businessIdentity: json['businessIdentity'] is Map
          ? BusinessIdentityEntity.fromJson(
              Map<String, dynamic>.from(json['businessIdentity'] as Map),
            )
          : null,
      approvedActivitiesCount: json['approvedActivitiesCount'] is num
          ? (json['approvedActivitiesCount'] as num).toInt()
          : 0,
      approvedSections: (json['approvedSections'] as List? ?? const [])
          .map((e) => e.toString())
          .toList(),
      stats: BusinessOverviewStatsEntity.fromJson(
        json['stats'] is Map
            ? Map<String, dynamic>.from(json['stats'] as Map)
            : const {},
      ),
      quickActions: (json['quickActions'] as List? ?? const [])
          .whereType<Map>()
          .map(
            (e) =>
                BusinessQuickActionEntity.fromJson(Map<String, dynamic>.from(e)),
          )
          .toList(),
    );
  }
}

class BusinessActivityEntity {
  final String id;
  final MarketplaceSectionEntity section;
  final SectionMembershipStatus status;
  final bool isApproved;
  final String? activityTypeId;
  final String? activityNameAr;
  final String? activityNameEn;
  final String? verificationLevel;
  final String? suspensionReason;
  final String? rejectionReason;
  final int activeListingsCount;
  final List<String> permissions;
  final List<String> dashboardTools;

  const BusinessActivityEntity({
    required this.id,
    required this.section,
    required this.status,
    required this.isApproved,
    this.activityTypeId,
    this.activityNameAr,
    this.activityNameEn,
    this.verificationLevel,
    this.suspensionReason,
    this.rejectionReason,
    this.activeListingsCount = 0,
    this.permissions = const [],
    this.dashboardTools = const [],
  });

  String? activityName(bool isArabic) =>
      isArabic ? activityNameAr : activityNameEn;

  factory BusinessActivityEntity.fromJson(Map<String, dynamic> json) {
    final secMap = json['section'] is Map
        ? Map<String, dynamic>.from(json['section'] as Map)
        : <String, dynamic>{};
    final actMap = json['activityType'] is Map
        ? Map<String, dynamic>.from(json['activityType'] as Map)
        : null;
    return BusinessActivityEntity(
      id: (json['id'] ?? '').toString(),
      section: MarketplaceSectionEntity.fromJson(secMap),
      status: SectionMembershipStatus.fromApi(json['status']?.toString()),
      isApproved: json['isApproved'] == true,
      activityTypeId: actMap?['id']?.toString(),
      activityNameAr: actMap?['nameAr']?.toString(),
      activityNameEn: actMap?['nameEn']?.toString(),
      verificationLevel: json['verificationLevel']?.toString(),
      suspensionReason: json['suspensionReason']?.toString(),
      rejectionReason: json['rejectionReason']?.toString(),
      activeListingsCount: json['activeListingsCount'] is num
          ? (json['activeListingsCount'] as num).toInt()
          : 0,
      permissions: (json['permissions'] as List? ?? const [])
          .map((e) => e.toString())
          .toList(),
      dashboardTools: (json['dashboardTools'] as List? ?? const [])
          .map((e) => e.toString())
          .toList(),
    );
  }
}

class BusinessListingsSummaryEntity {
  final int total;
  final int active;
  final int pending;
  final int rejected;
  final int draft;
  final int expired;
  final List<BusinessListingItemEntity> items;

  const BusinessListingsSummaryEntity({
    required this.total,
    required this.active,
    required this.pending,
    required this.rejected,
    required this.draft,
    required this.expired,
    required this.items,
  });

  factory BusinessListingsSummaryEntity.fromJson(Map<String, dynamic> json) {
    final s = json['summary'] is Map
        ? Map<String, dynamic>.from(json['summary'] as Map)
        : const <String, dynamic>{};
    int r(String k) => s[k] is num ? (s[k] as num).toInt() : 0;
    return BusinessListingsSummaryEntity(
      total: r('total'),
      active: r('active'),
      pending: r('pending'),
      rejected: r('rejected'),
      draft: r('draft'),
      expired: r('expired'),
      items: (json['items'] as List? ?? const [])
          .whereType<Map>()
          .map(
            (e) =>
                BusinessListingItemEntity.fromJson(Map<String, dynamic>.from(e)),
          )
          .toList(),
    );
  }
}

class BusinessListingItemEntity {
  final String id;
  final String title;
  final double price;
  final String currency;
  final String sectionSlug;
  final String moderationStatus;
  final String publicationStatus;
  final int viewsCount;

  const BusinessListingItemEntity({
    required this.id,
    required this.title,
    required this.price,
    required this.currency,
    required this.sectionSlug,
    required this.moderationStatus,
    required this.publicationStatus,
    required this.viewsCount,
  });

  factory BusinessListingItemEntity.fromJson(Map<String, dynamic> json) {
    return BusinessListingItemEntity(
      id: (json['id'] ?? '').toString(),
      title: (json['title'] ?? '').toString(),
      price: json['price'] is num ? (json['price'] as num).toDouble() : 0,
      currency: (json['currency'] ?? 'EGP').toString(),
      sectionSlug: (json['sectionSlug'] ?? '').toString(),
      moderationStatus: (json['moderationStatus'] ?? '').toString(),
      publicationStatus: (json['publicationStatus'] ?? '').toString(),
      viewsCount:
          json['viewsCount'] is num ? (json['viewsCount'] as num).toInt() : 0,
    );
  }
}

class BusinessInquiryItemEntity {
  final String id;
  final String reference;
  final String sectionSlug;
  final String relatedTitle;
  final String customerName;
  final String status;
  final DateTime? lastActivityAt;

  const BusinessInquiryItemEntity({
    required this.id,
    required this.reference,
    required this.sectionSlug,
    required this.relatedTitle,
    required this.customerName,
    required this.status,
    this.lastActivityAt,
  });

  factory BusinessInquiryItemEntity.fromJson(Map<String, dynamic> json) {
    return BusinessInquiryItemEntity(
      id: (json['id'] ?? '').toString(),
      reference: (json['reference'] ?? '').toString(),
      sectionSlug: (json['sectionSlug'] ?? '').toString(),
      relatedTitle: (json['relatedTitle'] ?? '').toString(),
      customerName: (json['customerName'] ?? '').toString(),
      status: (json['status'] ?? 'pending').toString(),
      lastActivityAt: json['lastActivityAt'] != null
          ? DateTime.tryParse(json['lastActivityAt'].toString())
          : null,
    );
  }
}

class BusinessInquiriesSummaryEntity {
  final int newCount;
  final int pending;
  final int responded;
  final int closed;
  final int total;
  final List<BusinessInquiryItemEntity> items;

  const BusinessInquiriesSummaryEntity({
    required this.newCount,
    required this.pending,
    required this.responded,
    required this.closed,
    required this.total,
    required this.items,
  });

  factory BusinessInquiriesSummaryEntity.fromJson(Map<String, dynamic> json) {
    final s = json['summary'] is Map
        ? Map<String, dynamic>.from(json['summary'] as Map)
        : const <String, dynamic>{};
    int r(String k) => s[k] is num ? (s[k] as num).toInt() : 0;
    return BusinessInquiriesSummaryEntity(
      newCount: r('newCount'),
      pending: r('pending'),
      responded: r('responded'),
      closed: r('closed'),
      total: r('total'),
      items: (json['items'] as List? ?? const [])
          .whereType<Map>()
          .map(
            (e) =>
                BusinessInquiryItemEntity.fromJson(Map<String, dynamic>.from(e)),
          )
          .toList(),
    );
  }
}

class BusinessConversationItemEntity {
  final String id;
  final String sectionSlug;
  final String listingTitle;
  final String customerName;
  final String? lastMessageText;
  final int unreadMessagesCount;

  const BusinessConversationItemEntity({
    required this.id,
    required this.sectionSlug,
    required this.listingTitle,
    required this.customerName,
    this.lastMessageText,
    required this.unreadMessagesCount,
  });

  factory BusinessConversationItemEntity.fromJson(Map<String, dynamic> json) {
    return BusinessConversationItemEntity(
      id: (json['id'] ?? '').toString(),
      sectionSlug: (json['sectionSlug'] ?? '').toString(),
      listingTitle: (json['listingTitle'] ?? '').toString(),
      customerName: (json['customerName'] ?? '').toString(),
      lastMessageText: json['lastMessageText']?.toString(),
      unreadMessagesCount: json['unreadMessagesCount'] is num
          ? (json['unreadMessagesCount'] as num).toInt()
          : 0,
    );
  }
}

class BusinessConversationsSummaryEntity {
  final int unreadCount;
  final int total;
  final List<BusinessConversationItemEntity> items;

  const BusinessConversationsSummaryEntity({
    required this.unreadCount,
    required this.total,
    required this.items,
  });

  factory BusinessConversationsSummaryEntity.fromJson(
    Map<String, dynamic> json,
  ) {
    return BusinessConversationsSummaryEntity(
      unreadCount:
          json['unreadCount'] is num ? (json['unreadCount'] as num).toInt() : 0,
      total: json['total'] is num ? (json['total'] as num).toInt() : 0,
      items: (json['items'] as List? ?? const [])
          .whereType<Map>()
          .map(
            (e) => BusinessConversationItemEntity.fromJson(
              Map<String, dynamic>.from(e),
            ),
          )
          .toList(),
    );
  }
}

class BusinessTopListingMetric {
  final String id;
  final String title;
  final String sectionSlug;
  final int viewsCount;
  final int contactClicks;

  const BusinessTopListingMetric({
    required this.id,
    required this.title,
    required this.sectionSlug,
    required this.viewsCount,
    required this.contactClicks,
  });

  factory BusinessTopListingMetric.fromJson(Map<String, dynamic> json) {
    return BusinessTopListingMetric(
      id: (json['id'] ?? '').toString(),
      title: (json['title'] ?? '').toString(),
      sectionSlug: (json['sectionSlug'] ?? '').toString(),
      viewsCount:
          json['viewsCount'] is num ? (json['viewsCount'] as num).toInt() : 0,
      contactClicks: json['contactClicks'] is num
          ? (json['contactClicks'] as num).toInt()
          : 0,
    );
  }
}

class BusinessAnalyticsEntity {
  final String dateRange;
  final int totalViews;
  final int totalContactClicks;
  final int totalFavorites;
  final int totalInquiries;
  final double inquiryConversionRate;
  final List<BusinessTopListingMetric> topViewedListings;

  const BusinessAnalyticsEntity({
    required this.dateRange,
    required this.totalViews,
    required this.totalContactClicks,
    required this.totalFavorites,
    required this.totalInquiries,
    required this.inquiryConversionRate,
    required this.topViewedListings,
  });

  factory BusinessAnalyticsEntity.fromJson(Map<String, dynamic> json) {
    int r(String k) => json[k] is num ? (json[k] as num).toInt() : 0;
    return BusinessAnalyticsEntity(
      dateRange: (json['dateRange'] ?? '30d').toString(),
      totalViews: r('totalViews'),
      totalContactClicks: r('totalContactClicks'),
      totalFavorites: r('totalFavorites'),
      totalInquiries: r('totalInquiries'),
      inquiryConversionRate: json['inquiryConversionRate'] is num
          ? (json['inquiryConversionRate'] as num).toDouble()
          : 0,
      topViewedListings: (json['topViewedListings'] as List? ?? const [])
          .whereType<Map>()
          .map(
            (e) =>
                BusinessTopListingMetric.fromJson(Map<String, dynamic>.from(e)),
          )
          .toList(),
    );
  }
}
