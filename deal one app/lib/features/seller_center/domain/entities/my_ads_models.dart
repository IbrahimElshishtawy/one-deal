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
  newest('الأحدث', 'Newest'),
  oldest('الأقدم', 'Oldest'),
  mostViewed('الأكثر مشاهدة', 'Most Viewed'),
  leastViewed('الأقل مشاهدة', 'Least Viewed');

  final String labelAr;
  final String labelEn;

  const MyAdsSortOption(this.labelAr, this.labelEn);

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
