import 'package:market_space/features/seller_center/domain/entities/seller_center_entities.dart';

/// Filter tabs aligned 1:1 with backend `GET /seller-center/listings?status=...`.
enum MyAdsStatusFilter {
  all('all', 'الكل', 'All'),
  published('published', 'نشطة', 'Active'),
  pending('pending', 'قيد المراجعة', 'Pending Review'),
  rejected('rejected', 'مرفوضة', 'Rejected'),
  paused('paused', 'متوقفة', 'Paused'),
  sold('sold', 'مباع / مكتمل', 'Sold / Completed'),
  expired('expired', 'منتهية', 'Expired'),
  draft('draft', 'مسودات', 'Drafts'),
  archived('archived', 'مؤرشفة', 'Archived'),
  adminSuspended('admin_suspended', 'موقوفة إدارياً', 'Admin Suspended');

  final String apiValue;
  final String labelAr;
  final String labelEn;

  const MyAdsStatusFilter(this.apiValue, this.labelAr, this.labelEn);

  String label({required bool isArabic}) => isArabic ? labelAr : labelEn;
}

enum MyAdsSortOption {
  newest('newest', 'الأحدث أولاً', 'Newest First'),
  oldest('oldest', 'الأقدم أولاً', 'Oldest First'),
  highestPrice('highest_price', 'الأعلى سعراً', 'Highest Price'),
  lowestPrice('lowest_price', 'الأقل سعراً', 'Lowest Price'),
  mostViewed('most_viewed', 'الأكثر مشاهدة', 'Most Viewed'),
  recentlyUpdated('recently_updated', 'الأحدث تعديلاً', 'Recently Updated'),
  leastViewed('least_viewed', 'الأقل مشاهدة', 'Least Viewed');

  final String apiValue;
  final String labelAr;
  final String labelEn;

  const MyAdsSortOption(this.apiValue, this.labelAr, this.labelEn);

  String label({required bool isArabic}) => isArabic ? labelAr : labelEn;
}

enum MyAdAction {
  viewDetails,
  previewPublic,
  viewPerformance,
  viewRejection,
  viewInterestedBuyers,
  edit,
  submitForReview,
  pause,
  resume,
  archive,
  markSoldOrRented,
  markAvailable,
  renew,
  duplicateAsDraft,
  delete,
}

/// Real server-side counts per status (fetched from `GET /seller-center/listings/stats`).
class MyAdsStatusCounts {
  final int all;
  final int published;
  final int pending;
  final int draft;
  final int rejected;
  final int changesRequired;
  final int paused;
  final int sold;
  final int archived;
  final int expired;
  final int adminSuspended;
  final bool isLoaded;

  const MyAdsStatusCounts({
    this.all = 0,
    this.published = 0,
    this.pending = 0,
    this.draft = 0,
    this.rejected = 0,
    this.changesRequired = 0,
    this.paused = 0,
    this.sold = 0,
    this.archived = 0,
    this.expired = 0,
    this.adminSuspended = 0,
    this.isLoaded = false,
  });

  int countFor(MyAdsStatusFilter filter) {
    switch (filter) {
      case MyAdsStatusFilter.all:
        return all;
      case MyAdsStatusFilter.published:
        return published;
      case MyAdsStatusFilter.pending:
        return pending;
      case MyAdsStatusFilter.draft:
        return draft;
      case MyAdsStatusFilter.rejected:
        return rejected;
      case MyAdsStatusFilter.paused:
        return paused;
      case MyAdsStatusFilter.sold:
        return sold;
      case MyAdsStatusFilter.archived:
        return archived;
      case MyAdsStatusFilter.expired:
        return expired;
      case MyAdsStatusFilter.adminSuspended:
        return adminSuspended;
    }
  }

  factory MyAdsStatusCounts.fromJson(Map<String, dynamic> json) {
    int n(String k) => (json[k] is num) ? (json[k] as num).toInt() : 0;
    return MyAdsStatusCounts(
      all: n('all'),
      published: n('published'),
      pending: n('pending'),
      draft: n('draft'),
      rejected: n('rejected'),
      changesRequired: n('changesRequired'),
      paused: n('paused'),
      sold: n('sold'),
      archived: n('archived'),
      expired: n('expired'),
      adminSuspended: n('adminSuspended'),
      isLoaded: true,
    );
  }
}

class DailyViewPoint {
  final String date;
  final int views;

  const DailyViewPoint({required this.date, required this.views});

  factory DailyViewPoint.fromJson(Map<String, dynamic> json) {
    return DailyViewPoint(
      date: json['date']?.toString() ?? '',
      views: (json['views'] is num) ? (json['views'] as num).toInt() : 0,
    );
  }
}

class ModerationHistoryEntry {
  final String id;
  final String? reviewerId;
  final String decision;
  final String? rejectionReason;
  final String? adminNotes;
  final String previousStatus;
  final String newStatus;
  final DateTime? createdAt;

  const ModerationHistoryEntry({
    required this.id,
    this.reviewerId,
    required this.decision,
    this.rejectionReason,
    this.adminNotes,
    required this.previousStatus,
    required this.newStatus,
    this.createdAt,
  });

  factory ModerationHistoryEntry.fromJson(Map<String, dynamic> json) {
    return ModerationHistoryEntry(
      id: json['id']?.toString() ?? '',
      reviewerId: json['reviewerId']?.toString(),
      decision: json['decision']?.toString() ?? '',
      rejectionReason: json['rejectionReason']?.toString(),
      adminNotes: json['adminNotes']?.toString(),
      previousStatus: json['previousStatus']?.toString() ?? '',
      newStatus: json['newStatus']?.toString() ?? '',
      createdAt: DateTime.tryParse(json['createdAt']?.toString() ?? ''),
    );
  }
}

class ListingAnalyticsEntity {
  final String listingId;
  final int totalViews;
  final int uniqueViews;
  final int viewsLast7Days;
  final int viewsLast30Days;
  final int favoritesCount;
  final int inquiriesCount;
  final int contactRevealsCount;
  final List<DailyViewPoint> dailyViews;
  final List<ModerationHistoryEntry> moderationHistory;

  const ListingAnalyticsEntity({
    required this.listingId,
    required this.totalViews,
    required this.uniqueViews,
    required this.viewsLast7Days,
    required this.viewsLast30Days,
    required this.favoritesCount,
    required this.inquiriesCount,
    required this.contactRevealsCount,
    this.dailyViews = const [],
    this.moderationHistory = const [],
  });

  factory ListingAnalyticsEntity.fromJson(Map<String, dynamic> json) {
    int n(String k) => (json[k] is num) ? (json[k] as num).toInt() : 0;
    final rawDaily = json['dailyViews'] is List ? json['dailyViews'] as List : const [];
    final rawHistory =
        json['moderationHistory'] is List ? json['moderationHistory'] as List : const [];
    return ListingAnalyticsEntity(
      listingId: json['listingId']?.toString() ?? '',
      totalViews: n('totalViews'),
      uniqueViews: n('uniqueViews'),
      viewsLast7Days: n('viewsLast7Days'),
      viewsLast30Days: n('viewsLast30Days'),
      favoritesCount: n('favoritesCount'),
      inquiriesCount: n('inquiriesCount'),
      contactRevealsCount: n('contactRevealsCount'),
      dailyViews: rawDaily
          .whereType<Map>()
          .map((m) => DailyViewPoint.fromJson(Map<String, dynamic>.from(m)))
          .toList(),
      moderationHistory: rawHistory
          .whereType<Map>()
          .map((m) =>
              ModerationHistoryEntry.fromJson(Map<String, dynamic>.from(m)))
          .toList(),
    );
  }
}

/// Pure rules mirroring backend `listings-state-machine.ts` & `ListingsController`.
/// Guarantees the UI never exposes an unsupported action or illegal transition.
class MyAdLifecycleRules {
  MyAdLifecycleRules._();

  static List<MyAdAction> availableActionsFor(SellerListingItemEntity ad) {
    // 0. Admin-Suspended: Seller cannot activate, renew, or edit to bypass admin decision.
    if (ad.isAdminSuspended) {
      return const [
        MyAdAction.viewDetails,
        MyAdAction.viewRejection,
        MyAdAction.viewPerformance,
        MyAdAction.duplicateAsDraft,
        MyAdAction.delete,
      ];
    }

    // 1. Archived is terminal in backend (`VALID_PUBLICATION_TRANSITIONS.archived = []`).
    if (ad.isArchived) {
      return const [
        MyAdAction.viewDetails,
        MyAdAction.viewPerformance,
        MyAdAction.duplicateAsDraft,
        MyAdAction.delete,
      ];
    }

    // 2. Draft (moderationStatus = draft)
    if (ad.isDraft) {
      return const [
        MyAdAction.viewDetails,
        MyAdAction.edit,
        MyAdAction.submitForReview,
        MyAdAction.duplicateAsDraft,
        MyAdAction.delete,
      ];
    }

    // 3. Pending Review (moderationStatus = pending)
    if (ad.isPendingReview) {
      return const [
        MyAdAction.viewDetails,
        MyAdAction.viewPerformance,
        MyAdAction.duplicateAsDraft,
      ];
    }

    // 4. Rejected or Changes Required
    // Never allows direct publish without re-submitting for administrator review.
    if (ad.isRejected) {
      return const [
        MyAdAction.viewDetails,
        MyAdAction.viewRejection,
        MyAdAction.edit,
        MyAdAction.submitForReview,
        MyAdAction.duplicateAsDraft,
        MyAdAction.delete,
      ];
    }

    // 5. Expired (approved + expired)
    if (ad.isExpired) {
      return [
        MyAdAction.viewDetails,
        MyAdAction.viewPerformance,
        if (ad.moderationStatus == 'approved' && !ad.isSoldOrCompleted)
          MyAdAction.renew,
        MyAdAction.archive,
        MyAdAction.duplicateAsDraft,
        MyAdAction.delete,
      ];
    }

    // 6. Paused / Hidden (approved + hidden + not admin-suspended)
    if (ad.isPaused) {
      return [
        MyAdAction.viewDetails,
        MyAdAction.viewPerformance,
        MyAdAction.edit,
        if (!ad.isSoldOrCompleted) MyAdAction.resume,
        MyAdAction.archive,
        MyAdAction.duplicateAsDraft,
        MyAdAction.delete,
      ];
    }

    // 7. Published / Approved
    final isAlreadyUnavailable =
        ad.availabilityStatus == 'sold' ||
        ad.availabilityStatus == 'rented' ||
        ad.availabilityStatus == 'reserved';

    return [
      MyAdAction.viewDetails,
      if (!isAlreadyUnavailable) MyAdAction.previewPublic,
      MyAdAction.edit,
      MyAdAction.pause,
      if (isAlreadyUnavailable)
        MyAdAction.markAvailable
      else
        MyAdAction.markSoldOrRented,
      if (!isAlreadyUnavailable) MyAdAction.renew,
      if (ad.inquiriesCount > 0) MyAdAction.viewInterestedBuyers,
      MyAdAction.viewPerformance,
      MyAdAction.archive,
      MyAdAction.duplicateAsDraft,
      MyAdAction.delete,
    ];
  }

  /// Target availability status when marking a listing as sold or rented.
  static String soldOrRentedTarget(SellerListingItemEntity ad) {
    return ad.listingKind.toLowerCase() == 'rent' ? 'rented' : 'sold';
  }

  /// Sorts a list of seller listings without mutating the input list.
  static List<SellerListingItemEntity> sortListings(
    List<SellerListingItemEntity> items,
    MyAdsSortOption sortOption,
  ) {
    final sorted = List<SellerListingItemEntity>.from(items);
    DateTime createdOf(SellerListingItemEntity ad) =>
        ad.createdAt ?? ad.updatedAt ?? DateTime.fromMillisecondsSinceEpoch(0);
    DateTime updatedOf(SellerListingItemEntity ad) =>
        ad.updatedAt ?? ad.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);

    switch (sortOption) {
      case MyAdsSortOption.newest:
        sorted.sort((a, b) => createdOf(b).compareTo(createdOf(a)));
      case MyAdsSortOption.oldest:
        sorted.sort((a, b) => createdOf(a).compareTo(createdOf(b)));
      case MyAdsSortOption.recentlyUpdated:
        sorted.sort((a, b) => updatedOf(b).compareTo(updatedOf(a)));
      case MyAdsSortOption.highestPrice:
        sorted.sort((a, b) => b.price.compareTo(a.price));
      case MyAdsSortOption.lowestPrice:
        sorted.sort((a, b) => a.price.compareTo(b.price));
      case MyAdsSortOption.mostViewed:
        sorted.sort((a, b) => b.viewsCount.compareTo(a.viewsCount));
      case MyAdsSortOption.leastViewed:
        sorted.sort((a, b) => a.viewsCount.compareTo(b.viewsCount));
    }
    return sorted;
  }

  /// Filters listings by ID, title, category, or location locally (in addition to server search).
  static List<SellerListingItemEntity> filterByQuery(
    List<SellerListingItemEntity> items,
    String query,
  ) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return items;
    return items.where((ad) {
      return ad.title.toLowerCase().contains(q) ||
          ad.id.toLowerCase().contains(q) ||
          ad.categoryNameAr.toLowerCase().contains(q) ||
          ad.categoryNameEn.toLowerCase().contains(q) ||
          (ad.cityName?.toLowerCase().contains(q) ?? false) ||
          (ad.governorateName?.toLowerCase().contains(q) ?? false);
    }).toList();
  }
}
