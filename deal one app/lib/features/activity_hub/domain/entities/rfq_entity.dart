/// Presentation-level RFQ status mapped from backend strings.
enum RfqStatus {
  draft,
  submitted,
  underReview,
  quoted,
  accepted,
  rejected,
  closed,
  unknown;

  static RfqStatus fromBackend(String? raw) {
    final normalized = (raw ?? '').toLowerCase().trim();
    return switch (normalized) {
      'draft' => RfqStatus.draft,
      'submitted' || 'open' || 'pending' => RfqStatus.submitted,
      'under_review' || 'reviewing' => RfqStatus.underReview,
      'quoted' || 'has_quotes' => RfqStatus.quoted,
      'accepted' || 'awarded' => RfqStatus.accepted,
      'rejected' || 'declined' => RfqStatus.rejected,
      'closed' || 'expired' || 'cancelled' => RfqStatus.closed,
      _ => RfqStatus.unknown,
    };
  }
}

/// Represents a supplier quotation received for an RFQ.
class RfqQuotationEntity {
  final String id;
  final String rfqId;
  final String? supplierAccountId;
  final String supplierName;
  final double totalPrice;
  final String currency;
  final String? deliveryEstimate;
  final String? notes;
  final String rawStatus;
  final bool canAccept;
  final bool canReject;
  final DateTime? createdAt;

  const RfqQuotationEntity({
    required this.id,
    required this.rfqId,
    this.supplierAccountId,
    required this.supplierName,
    required this.totalPrice,
    this.currency = 'EGP',
    this.deliveryEstimate,
    this.notes,
    required this.rawStatus,
    this.canAccept = false,
    this.canReject = false,
    this.createdAt,
  });
}

/// Represents a Request for Quotation (RFQ) for building materials / construction.
class RfqRequestEntity {
  final String id;
  final String title;
  final String referenceNumber;
  final DateTime submittedAt;
  final DateTime? updatedAt;
  final int requestedItemsCount;
  final String materialsSummary;
  final String quantitySummary;
  final String deliveryLocation;
  final String? projectDescription;
  final RfqStatus status;
  final String rawStatus;
  final List<RfqQuotationEntity> quotations;

  const RfqRequestEntity({
    required this.id,
    required this.title,
    required this.referenceNumber,
    required this.submittedAt,
    this.updatedAt,
    required this.requestedItemsCount,
    required this.materialsSummary,
    required this.quantitySummary,
    required this.deliveryLocation,
    this.projectDescription,
    required this.status,
    required this.rawStatus,
    this.quotations = const [],
  });

  int get quotationsCount => quotations.length;

  /// Returns the remaining time within the 3-hour post-creation edit window.
  /// Returns `Duration.zero` if the window has expired or status is not editable.
  Duration get remainingEditWindow {
    if (status == RfqStatus.draft) {
      return const Duration(hours: 3);
    }
    if (status != RfqStatus.submitted) {
      return Duration.zero;
    }
    final deadline = submittedAt.add(const Duration(hours: 3));
    final diff = deadline.difference(DateTime.now());
    return diff.isNegative ? Duration.zero : diff;
  }

  bool get canEdit =>
      status == RfqStatus.draft || remainingEditWindow > Duration.zero;
}

/// Structured BOQ item for RFQ creation / update.
class RfqItemPayload {
  final String? listingId;
  final String name;
  final String? specification;
  final double quantity;
  final String unit;

  const RfqItemPayload({
    this.listingId,
    required this.name,
    this.specification,
    required this.quantity,
    required this.unit,
  });

  Map<String, dynamic> toJson() => {
    if (listingId != null && listingId!.isNotEmpty) 'listingId': listingId,
    'name': name,
    if (specification != null && specification!.isNotEmpty)
      'specification': specification,
    'quantity': quantity,
    'unit': unit,
  };
}

/// Payload for submitting a new RFQ.
class CreateRfqPayload {
  final String title;
  final String materials;
  final String quantity;
  final String deliveryLocation;
  final String? description;
  final String? requiredByDate;
  final String? additionalNotes;
  final List<String> listingIds;
  final List<RfqItemPayload> items;

  const CreateRfqPayload({
    required this.title,
    this.materials = '',
    this.quantity = '',
    required this.deliveryLocation,
    this.description,
    this.requiredByDate,
    this.additionalNotes,
    this.listingIds = const [],
    this.items = const [],
  });
}

/// Payload for editing an existing RFQ (DRAFT or SUBMITTED within 3 hours).
class UpdateRfqPayload {
  final String? title;
  final String? description;
  final String? deliveryLocation;
  final String? requiredByDate;
  final String? additionalNotes;
  final List<RfqItemPayload>? items;

  const UpdateRfqPayload({
    this.title,
    this.description,
    this.deliveryLocation,
    this.requiredByDate,
    this.additionalNotes,
    this.items,
  });

  Map<String, dynamic> toJson() => {
    if (title != null && title!.trim().isNotEmpty) 'title': title!.trim(),
    if (description != null && description!.trim().isNotEmpty)
      'description': description!.trim(),
    if (deliveryLocation != null && deliveryLocation!.trim().isNotEmpty)
      'deliveryLocation': deliveryLocation!.trim(),
    if (requiredByDate != null && requiredByDate!.trim().isNotEmpty)
      'requiredByDate': requiredByDate!.trim(),
    if (additionalNotes != null && additionalNotes!.trim().isNotEmpty)
      'additionalNotes': additionalNotes!.trim(),
    if (items != null && items!.isNotEmpty)
      'items': items!.map((i) => i.toJson()).toList(),
  };
}
