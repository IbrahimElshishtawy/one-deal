import 'package:flutter/foundation.dart';

enum PropertyRequestType {
  installmentQuote('طلب تقسيط'),
  purchaseOffer('عرض شراء'),
  customSearch('طلب بحث خاص');

  final String labelAr;
  const PropertyRequestType(this.labelAr);
}

enum PropertyRequestStatus {
  offerReceived('وصل عرض سعر'),
  matchedOffers('عروض مطابقة'),
  underReview('قيد المراجعة'),
  completed('مكتملة'),
  cancelled('ملغاة');

  final String labelAr;
  const PropertyRequestStatus(this.labelAr);

  static PropertyRequestStatus fromBackend(
    String? raw, {
    int matchedCount = 0,
    bool isCustomSearch = false,
  }) {
    final normalized = (raw ?? '').toUpperCase().trim();
    if (normalized.contains('OFFER') ||
        normalized == 'QUOTED' ||
        normalized == 'ACCEPTED' ||
        normalized == 'RESPONDED') {
      return isCustomSearch
          ? PropertyRequestStatus.matchedOffers
          : PropertyRequestStatus.offerReceived;
    }
    if (normalized == 'COMPLETED' || normalized == 'CLOSED') {
      return PropertyRequestStatus.completed;
    }
    if (normalized == 'CANCELLED' ||
        normalized == 'CANCELED' ||
        normalized == 'REJECTED') {
      return PropertyRequestStatus.cancelled;
    }
    if (isCustomSearch && matchedCount > 0) {
      return PropertyRequestStatus.matchedOffers;
    }
    return PropertyRequestStatus.underReview;
  }
}

enum PropertyRequestFilterTab {
  all('all', 'الكل'),
  offersReceived('offers_received', 'عروض وصلت'),
  underReview('under_review', 'قيد المراجعة'),
  completed('completed', 'مكتملة');

  final String apiValue;
  final String labelAr;
  const PropertyRequestFilterTab(this.apiValue, this.labelAr);
}

@immutable
class PropertyRequestCounts {
  final int all;
  final int offersReceived;
  final int underReview;
  final int completed;

  const PropertyRequestCounts({
    this.all = 0,
    this.offersReceived = 0,
    this.underReview = 0,
    this.completed = 0,
  });

  int countFor(PropertyRequestFilterTab tab) {
    switch (tab) {
      case PropertyRequestFilterTab.all:
        return all;
      case PropertyRequestFilterTab.offersReceived:
        return offersReceived;
      case PropertyRequestFilterTab.underReview:
        return underReview;
      case PropertyRequestFilterTab.completed:
        return completed;
    }
  }
}

@immutable
class PropertyRequest {
  final String id;
  final PropertyRequestType type;
  final PropertyRequestStatus status;
  final String title;
  final String subtitleSummary;
  final String createdAtLabel;
  final DateTime createdAt;

  // Listing-linked fields (Variant A)
  final String? listingId;
  final String? thumbnailUrl;
  final double? price;
  final String currency;
  final String? agencyId;
  final String? agencyName;
  final bool isAgencyVerified;
  final double? downPaymentPercent;
  final int? installmentYears;

  // Custom search fields (Variant B)
  final String? propertyType;
  final String? targetArea;
  final double? budgetMin;
  final double? budgetMax;
  final int? bedrooms;
  final String? finishingLevel;
  final String? paymentPreference;
  final String? notes;
  final int matchedOffersCount;

  const PropertyRequest({
    required this.id,
    required this.type,
    required this.status,
    required this.title,
    required this.subtitleSummary,
    required this.createdAtLabel,
    required this.createdAt,
    this.listingId,
    this.thumbnailUrl,
    this.price,
    this.currency = 'EGP',
    this.agencyId,
    this.agencyName,
    this.isAgencyVerified = true,
    this.downPaymentPercent,
    this.installmentYears,
    this.propertyType,
    this.targetArea,
    this.budgetMin,
    this.budgetMax,
    this.bedrooms,
    this.finishingLevel,
    this.paymentPreference,
    this.notes,
    this.matchedOffersCount = 0,
  });

  bool get isCustomSearch => type == PropertyRequestType.customSearch;
}

@immutable
class MatchedOffer {
  final String id;
  final String listingId;
  final String title;
  final String locationText;
  final double price;
  final String currency;
  final String? thumbnailUrl;
  final String agencyName;
  final bool isVerified;
  final String? planSummary;

  const MatchedOffer({
    required this.id,
    required this.listingId,
    required this.title,
    required this.locationText,
    required this.price,
    this.currency = 'EGP',
    this.thumbnailUrl,
    required this.agencyName,
    this.isVerified = true,
    this.planSummary,
  });
}

@immutable
class CreateCustomSearchRequestParams {
  final String propertyType;
  final String targetArea;
  final double? budgetMin;
  final double? budgetMax;
  final int? bedrooms;
  final String finishingLevel;
  final String paymentPreference;
  final String? notes;

  const CreateCustomSearchRequestParams({
    required this.propertyType,
    required this.targetArea,
    this.budgetMin,
    this.budgetMax,
    this.bedrooms,
    required this.finishingLevel,
    required this.paymentPreference,
    this.notes,
  });
}

@immutable
class UpdateCustomSearchRequestParams {
  final String requestId;
  final String propertyType;
  final String targetArea;
  final double? budgetMin;
  final double? budgetMax;
  final int? bedrooms;
  final String finishingLevel;
  final String paymentPreference;
  final String? notes;

  const UpdateCustomSearchRequestParams({
    required this.requestId,
    required this.propertyType,
    required this.targetArea,
    this.budgetMin,
    this.budgetMax,
    this.bedrooms,
    required this.finishingLevel,
    required this.paymentPreference,
    this.notes,
  });
}

@immutable
class PropertyRequestsPageResult {
  final List<PropertyRequest> items;
  final PropertyRequestCounts counts;
  final int page;
  final bool hasMore;

  const PropertyRequestsPageResult({
    required this.items,
    required this.counts,
    required this.page,
    required this.hasMore,
  });
}
