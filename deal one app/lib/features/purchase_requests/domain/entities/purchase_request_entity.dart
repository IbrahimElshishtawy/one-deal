import 'package:material_ui/material_ui.dart';

enum PurchaseRequestStatus {
  pendingSeller,
  confirmed,
  completed,
  rejected,
  cancelled;

  static PurchaseRequestStatus fromBackend(String? raw) {
    switch (raw?.toUpperCase().trim()) {
      case 'PENDING_SELLER':
        return PurchaseRequestStatus.pendingSeller;
      case 'CONFIRMED':
        return PurchaseRequestStatus.confirmed;
      case 'COMPLETED':
        return PurchaseRequestStatus.completed;
      case 'REJECTED':
        return PurchaseRequestStatus.rejected;
      case 'CANCELLED':
        return PurchaseRequestStatus.cancelled;
      default:
        return PurchaseRequestStatus.pendingSeller;
    }
  }

  String get apiValue => switch (this) {
    PurchaseRequestStatus.pendingSeller => 'PENDING_SELLER',
    PurchaseRequestStatus.confirmed => 'CONFIRMED',
    PurchaseRequestStatus.completed => 'COMPLETED',
    PurchaseRequestStatus.rejected => 'REJECTED',
    PurchaseRequestStatus.cancelled => 'CANCELLED',
  };

  bool get isActive =>
      this == PurchaseRequestStatus.pendingSeller ||
      this == PurchaseRequestStatus.confirmed;

  bool get canBuyerCancel => isActive;

  bool get canSellerConfirm => this == PurchaseRequestStatus.pendingSeller;

  bool get canSellerComplete => isActive;

  bool get canSellerReject => isActive;

  String label(bool isArabic) => switch (this) {
    PurchaseRequestStatus.pendingSeller =>
      isArabic ? 'قيد انتظار البائع' : 'Pending Seller',
    PurchaseRequestStatus.confirmed => isArabic ? 'مقبول' : 'Accepted',
    PurchaseRequestStatus.completed => isArabic ? 'مكتمل' : 'Completed',
    PurchaseRequestStatus.rejected => isArabic ? 'مرفوض' : 'Rejected',
    PurchaseRequestStatus.cancelled => isArabic ? 'ملغي' : 'Cancelled',
  };

  Color color() => switch (this) {
    PurchaseRequestStatus.pendingSeller => const Color(0xFFD97706),
    PurchaseRequestStatus.confirmed => const Color(0xFF0284C7),
    PurchaseRequestStatus.completed => const Color(0xFF16A34A),
    PurchaseRequestStatus.rejected => const Color(0xFFDC2626),
    PurchaseRequestStatus.cancelled => const Color(0xFF6B7280),
  };
}

class PurchaseRequestEntity {
  final String id;
  final String reference;
  final String listingId;
  final String buyerUserId;
  final String sellerAccountId;
  final int quantity;
  final double unitPrice;
  final double totalAmount;
  final String currency;
  final PurchaseRequestStatus status;
  final String? buyerNotes;
  final String? sellerNotes;
  final String? rejectionReason;
  final String? listingTitle;
  final String? listingImageUrl;
  final String? listingCategorySlug;
  final String? listingParentCategorySlug;
  final String? listingKind;
  final String? buyerName;
  final String? sellerAccountName;
  final DateTime createdAt;
  final DateTime? updatedAt;
  final DateTime? confirmedAt;
  final DateTime? completedAt;
  final DateTime? rejectedAt;
  final DateTime? cancelledAt;

  const PurchaseRequestEntity({
    required this.id,
    required this.reference,
    required this.listingId,
    required this.buyerUserId,
    required this.sellerAccountId,
    required this.quantity,
    required this.unitPrice,
    required this.totalAmount,
    required this.currency,
    required this.status,
    required this.createdAt,
    this.buyerNotes,
    this.sellerNotes,
    this.rejectionReason,
    this.listingTitle,
    this.listingImageUrl,
    this.listingCategorySlug,
    this.listingParentCategorySlug,
    this.listingKind,
    this.buyerName,
    this.sellerAccountName,
    this.updatedAt,
    this.confirmedAt,
    this.completedAt,
    this.rejectedAt,
    this.cancelledAt,
  });

  factory PurchaseRequestEntity.fromJson(Map<String, dynamic> json) {
    final listing = json['listing'] is Map
        ? Map<String, dynamic>.from(json['listing'] as Map)
        : null;
    final buyer = json['buyer'] is Map
        ? Map<String, dynamic>.from(json['buyer'] as Map)
        : null;
    final sellerAccount = json['sellerAccount'] is Map
        ? Map<String, dynamic>.from(json['sellerAccount'] as Map)
        : null;

    double parseNum(dynamic value) {
      if (value is num) return value.toDouble();
      return double.tryParse(value?.toString() ?? '') ?? 0.0;
    }

    DateTime? parseDate(dynamic value) {
      if (value == null) return null;
      return DateTime.tryParse(value.toString());
    }

    final listingCategory = listing?['category'] is Map
        ? Map<String, dynamic>.from(listing!['category'] as Map)
        : null;
    final listingParent = listingCategory?['parent'] is Map
        ? Map<String, dynamic>.from(listingCategory!['parent'] as Map)
        : null;
    final rawMedia = listing?['media'] as List?;
    String? primaryImg = listing?['primaryImageUrl']?.toString();
    if ((primaryImg == null || primaryImg.isEmpty) &&
        rawMedia != null &&
        rawMedia.isNotEmpty &&
        rawMedia.first is Map) {
      primaryImg = (rawMedia.first as Map)['publicUrl']?.toString();
    }

    return PurchaseRequestEntity(
      id: json['id']?.toString() ?? '',
      reference: json['reference']?.toString() ?? '',
      listingId: json['listingId']?.toString() ?? listing?['id']?.toString() ?? '',
      buyerUserId: json['buyerUserId']?.toString() ?? '',
      sellerAccountId: json['sellerAccountId']?.toString() ?? '',
      quantity: (json['quantity'] as num?)?.toInt() ?? 1,
      unitPrice: parseNum(json['unitPrice']),
      totalAmount: parseNum(json['totalAmount']),
      currency: json['currency']?.toString() ?? 'EGP',
      status: PurchaseRequestStatus.fromBackend(json['status']?.toString()),
      buyerNotes: json['buyerNotes']?.toString(),
      sellerNotes: json['sellerNotes']?.toString(),
      rejectionReason: json['rejectionReason']?.toString(),
      listingTitle: listing?['title']?.toString(),
      listingImageUrl: primaryImg,
      listingCategorySlug:
          json['categorySlug']?.toString() ??
          listing?['categorySlug']?.toString() ??
          listingCategory?['slug']?.toString(),
      listingParentCategorySlug:
          json['parentCategorySlug']?.toString() ??
          listingParent?['slug']?.toString(),
      listingKind:
          json['listingKind']?.toString() ?? listing?['listingKind']?.toString(),
      buyerName: buyer?['fullName']?.toString(),
      sellerAccountName: sellerAccount?['displayName']?.toString(),
      createdAt: parseDate(json['createdAt']) ?? DateTime.now(),
      updatedAt: parseDate(json['updatedAt']),
      confirmedAt: parseDate(json['confirmedAt']),
      completedAt: parseDate(json['completedAt']),
      rejectedAt: parseDate(json['rejectedAt']),
      cancelledAt: parseDate(json['cancelledAt']),
    );
  }
}
