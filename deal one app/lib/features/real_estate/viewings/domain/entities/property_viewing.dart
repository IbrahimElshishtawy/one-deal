import 'package:flutter/foundation.dart';

enum ViewingStatus {
  confirmed,
  pending,
  completed,
  cancelled;

  String get labelAr {
    switch (this) {
      case ViewingStatus.confirmed:
        return 'مؤكد';
      case ViewingStatus.pending:
        return 'قيد التأكيد';
      case ViewingStatus.completed:
        return 'مكتملة';
      case ViewingStatus.cancelled:
        return 'ملغاة';
    }
  }

  static ViewingStatus fromBackend(String? raw) {
    switch ((raw ?? '').toUpperCase().trim()) {
      case 'CONFIRMED':
      case 'APPROVED':
        return ViewingStatus.confirmed;
      case 'COMPLETED':
      case 'DONE':
        return ViewingStatus.completed;
      case 'CANCELLED':
      case 'CANCELED':
      case 'REJECTED':
        return ViewingStatus.cancelled;
      case 'PENDING':
      default:
        return ViewingStatus.pending;
    }
  }
}

enum ViewingFilterTab {
  upcoming('CONFIRMED', 'القادمة'),
  pending('PENDING', 'قيد التأكيد'),
  completed('COMPLETED', 'المكتملة'),
  cancelled('CANCELLED', 'الملغاة');

  final String backendStatus;
  final String labelAr;

  const ViewingFilterTab(this.backendStatus, this.labelAr);
}

enum ViewingType {
  inPerson,
  videoCall;

  String get labelAr =>
      this == ViewingType.videoCall ? 'معاينة فيديو' : 'معاينة ميدانية';

  static ViewingType fromBackend(String? raw) {
    final normalized = (raw ?? '').toLowerCase().trim();
    if (normalized.contains('video') ||
        normalized.contains('online') ||
        normalized.contains('virtual') ||
        normalized.contains('live')) {
      return ViewingType.videoCall;
    }
    return ViewingType.inPerson;
  }
}

@immutable
class ViewingStatusCounts {
  final int upcoming;
  final int pending;
  final int completed;
  final int cancelled;

  const ViewingStatusCounts({
    this.upcoming = 0,
    this.pending = 0,
    this.completed = 0,
    this.cancelled = 0,
  });

  int countFor(ViewingFilterTab tab) {
    switch (tab) {
      case ViewingFilterTab.upcoming:
        return upcoming;
      case ViewingFilterTab.pending:
        return pending;
      case ViewingFilterTab.completed:
        return completed;
      case ViewingFilterTab.cancelled:
        return cancelled;
    }
  }

  ViewingStatusCounts copyWith({
    int? upcoming,
    int? pending,
    int? completed,
    int? cancelled,
  }) {
    return ViewingStatusCounts(
      upcoming: upcoming ?? this.upcoming,
      pending: pending ?? this.pending,
      completed: completed ?? this.completed,
      cancelled: cancelled ?? this.cancelled,
    );
  }
}

@immutable
class RescheduleViewingParams {
  final String viewingId;
  final DateTime scheduledAt;
  final String? note;

  const RescheduleViewingParams({
    required this.viewingId,
    required this.scheduledAt,
    this.note,
  });
}

@immutable
class CancelViewingParams {
  final String viewingId;
  final String reason;

  const CancelViewingParams({required this.viewingId, required this.reason});
}

@immutable
class PropertyViewing {
  final String id;
  final String propertyId;
  final String propertyTitle;
  final String? thumbnailUrl;
  final String locationText;
  final double? latitude;
  final double? longitude;
  final double price;
  final String currency;
  final String sellerId;
  final String sellerName;
  final bool isSellerVerified;
  final ViewingType viewingType;
  final DateTime scheduledAt;
  final ViewingStatus status;
  final String? notes;
  final int? userRating;

  const PropertyViewing({
    required this.id,
    required this.propertyId,
    required this.propertyTitle,
    this.thumbnailUrl,
    required this.locationText,
    this.latitude,
    this.longitude,
    required this.price,
    this.currency = 'EGP',
    required this.sellerId,
    required this.sellerName,
    this.isSellerVerified = true,
    this.viewingType = ViewingType.inPerson,
    required this.scheduledAt,
    required this.status,
    this.notes,
    this.userRating,
  });

  PropertyViewing copyWith({
    DateTime? scheduledAt,
    ViewingStatus? status,
    String? notes,
    int? userRating,
  }) {
    return PropertyViewing(
      id: id,
      propertyId: propertyId,
      propertyTitle: propertyTitle,
      thumbnailUrl: thumbnailUrl,
      locationText: locationText,
      latitude: latitude,
      longitude: longitude,
      price: price,
      currency: currency,
      sellerId: sellerId,
      sellerName: sellerName,
      isSellerVerified: isSellerVerified,
      viewingType: viewingType,
      scheduledAt: scheduledAt ?? this.scheduledAt,
      status: status ?? this.status,
      notes: notes ?? this.notes,
      userRating: userRating ?? this.userRating,
    );
  }
}

@immutable
class PropertyViewingsPageResult {
  final List<PropertyViewing> items;
  final ViewingStatusCounts counts;
  final int page;
  final bool hasMore;

  const PropertyViewingsPageResult({
    required this.items,
    required this.counts,
    required this.page,
    required this.hasMore,
  });
}
