import 'package:market_space/features/seller_center/domain/entities/seller_center_entities.dart';

/// Filter tabs aligned 1:1 with backend `GET /seller-center/listings?status=...`.
enum MyAdsStatusFilter {
  all('all', 'الكل', 'All'),
  published('published', 'منشورة', 'Published'),
  pending('pending', 'تحت المراجعة', 'Pending Review'),
  draft('draft', 'مسودات', 'Drafts'),
  rejected('rejected', 'مرفوضة', 'Rejected'),
  archived('archived', 'مؤرشفة', 'Archived'),
  expired('expired', 'منتهية', 'Expired');

  final String apiValue;
  final String labelAr;
  final String labelEn;

  const MyAdsStatusFilter(this.apiValue, this.labelAr, this.labelEn);

  String label({required bool isArabic}) => isArabic ? labelAr : labelEn;
}

enum MyAdsSortOption {
  newest('newest', 'الأحدث', 'Newest'),
  oldest('oldest', 'الأقدم', 'Oldest'),
  mostViewed('most_viewed', 'الأكثر مشاهدة', 'Most Viewed'),
  leastViewed('least_viewed', 'الأقل مشاهدة', 'Least Viewed');

  final String apiValue;
  final String labelAr;
  final String labelEn;

  const MyAdsSortOption(this.apiValue, this.labelAr, this.labelEn);

  String label({required bool isArabic}) => isArabic ? labelAr : labelEn;
}

enum MyAdAction {
  viewDetails,
  viewPerformance,
  viewRejection,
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

/// Real server-side counts per status (fetched with lightweight `limit=1` queries).
class MyAdsStatusCounts {
  final int all;
  final int published;
  final int pending;
  final int draft;
  final int rejected;
  final int archived;
  final int expired;
  final bool isLoaded;

  const MyAdsStatusCounts({
    this.all = 0,
    this.published = 0,
    this.pending = 0,
    this.draft = 0,
    this.rejected = 0,
    this.archived = 0,
    this.expired = 0,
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
      case MyAdsStatusFilter.archived:
        return archived;
      case MyAdsStatusFilter.expired:
        return expired;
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
      archived: n('archived'),
      expired: n('expired'),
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
    // 1. Archived is terminal in backend (`VALID_PUBLICATION_TRANSITIONS.archived = []`).
    if (ad.isArchived) {
      return const [
        MyAdAction.viewPerformance,
        MyAdAction.duplicateAsDraft,
        MyAdAction.delete,
      ];
    }

    // 2. Draft (moderationStatus = draft)
    if (ad.isDraft) {
      return const [
        MyAdAction.edit,
        MyAdAction.submitForReview,
        MyAdAction.duplicateAsDraft,
        MyAdAction.delete,
      ];
    }

    // 3. Pending Review (moderationStatus = pending)
    // Backend has no cancel-submission endpoint; listing is not publicly visible yet.
    if (ad.isPendingReview) {
      return const [
        MyAdAction.viewPerformance,
        MyAdAction.duplicateAsDraft,
      ];
    }

    // 4. Rejected or Changes Required
    // Never allows direct publish without re-submitting for administrator review.
    if (ad.isRejected) {
      return const [
        MyAdAction.viewRejection,
        MyAdAction.edit,
        MyAdAction.submitForReview,
        MyAdAction.duplicateAsDraft,
        MyAdAction.delete,
      ];
    }

    // 5. Expired (approved + expired)
    // Backend allows `expired -> published` only when `moderationStatus == approved`.
    if (ad.isExpired) {
      return [
        MyAdAction.viewPerformance,
        if (ad.moderationStatus == 'approved') MyAdAction.renew,
        MyAdAction.archive,
        MyAdAction.duplicateAsDraft,
        MyAdAction.delete,
      ];
    }

    // 6. Paused / Hidden (approved + hidden)
    if (ad.isPaused) {
      return const [
        MyAdAction.viewPerformance,
        MyAdAction.edit,
        MyAdAction.resume,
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
      MyAdAction.viewPerformance,
      MyAdAction.edit,
      MyAdAction.pause,
      if (isAlreadyUnavailable)
        MyAdAction.markAvailable
      else
        MyAdAction.markSoldOrRented,
      MyAdAction.archive,
      MyAdAction.duplicateAsDraft,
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
    DateTime dateOf(SellerListingItemEntity ad) =>
        ad.createdAt ?? ad.updatedAt ?? DateTime.fromMillisecondsSinceEpoch(0);

    switch (sortOption) {
      case MyAdsSortOption.newest:
        sorted.sort((a, b) => dateOf(b).compareTo(dateOf(a)));
      case MyAdsSortOption.oldest:
        sorted.sort((a, b) => dateOf(a).compareTo(dateOf(b)));
      case MyAdsSortOption.mostViewed:
        sorted.sort((a, b) => b.viewsCount.compareTo(a.viewsCount));
      case MyAdsSortOption.leastViewed:
        sorted.sort((a, b) => a.viewsCount.compareTo(b.viewsCount));
    }
    return sorted;
  }

  /// Filters listings by ID or title locally (in addition to server search).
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
          ad.categoryNameEn.toLowerCase().contains(q);
    }).toList();
  }
}
