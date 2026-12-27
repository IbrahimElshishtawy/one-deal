enum RealEstateOfferType { purchase, rental }

enum PurchasePaymentMethod { cash, installment, financing }

enum RentalPeriodType { monthly, yearly, fixedTerm }

enum OfferPaymentFrequency { oneTime, monthly, quarterly, semiAnnual, annual }

String purchasePaymentMethodToApi(PurchasePaymentMethod m) {
  switch (m) {
    case PurchasePaymentMethod.cash:
      return 'CASH';
    case PurchasePaymentMethod.installment:
      return 'INSTALLMENT';
    case PurchasePaymentMethod.financing:
      return 'FINANCING';
  }
}

String rentalPeriodTypeToApi(RentalPeriodType t) {
  switch (t) {
    case RentalPeriodType.monthly:
      return 'MONTHLY';
    case RentalPeriodType.yearly:
      return 'YEARLY';
    case RentalPeriodType.fixedTerm:
      return 'FIXED_TERM';
  }
}

String paymentFrequencyToApi(OfferPaymentFrequency f) {
  switch (f) {
    case OfferPaymentFrequency.oneTime:
      return 'ONE_TIME';
    case OfferPaymentFrequency.monthly:
      return 'MONTHLY';
    case OfferPaymentFrequency.quarterly:
      return 'QUARTERLY';
    case OfferPaymentFrequency.semiAnnual:
      return 'SEMI_ANNUAL';
    case OfferPaymentFrequency.annual:
      return 'ANNUAL';
  }
}

double _toDouble(dynamic value, [double fallback = 0]) {
  if (value == null) return fallback;
  if (value is num) return value.toDouble();
  return double.tryParse(value.toString()) ?? fallback;
}

class PurchaseOfferVersion {
  final String id;
  final int versionNumber;
  final String offeredByRole;
  final double listedPrice;
  final double proposedPrice;
  final String currency;
  final String paymentMethod;
  final double? downPayment;
  final double? remainingAmount;
  final int? installmentCount;
  final double? installmentAmount;
  final String? paymentFrequency;
  final String? paymentStartDate;
  final String? handoverDate;
  final String? inspectionTerms;
  final String? specialTerms;
  final String? buyerNotes;
  final String status;
  final String expiresAt;
  final String? buyerConfirmedAt;
  final String? sellerConfirmedAt;
  final String createdAt;

  const PurchaseOfferVersion({
    required this.id,
    required this.versionNumber,
    required this.offeredByRole,
    required this.listedPrice,
    required this.proposedPrice,
    required this.currency,
    required this.paymentMethod,
    this.downPayment,
    this.remainingAmount,
    this.installmentCount,
    this.installmentAmount,
    this.paymentFrequency,
    this.paymentStartDate,
    this.handoverDate,
    this.inspectionTerms,
    this.specialTerms,
    this.buyerNotes,
    required this.status,
    required this.expiresAt,
    this.buyerConfirmedAt,
    this.sellerConfirmedAt,
    required this.createdAt,
  });

  factory PurchaseOfferVersion.fromJson(Map<String, dynamic> json) {
    return PurchaseOfferVersion(
      id: json['id']?.toString() ?? '',
      versionNumber: (json['versionNumber'] as num?)?.toInt() ?? 1,
      offeredByRole: json['offeredByRole']?.toString() ?? 'BUYER',
      listedPrice: _toDouble(json['listedPrice']),
      proposedPrice: _toDouble(json['proposedPrice']),
      currency: json['currency']?.toString() ?? 'EGP',
      paymentMethod: json['paymentMethod']?.toString() ?? 'CASH',
      downPayment:
          json['downPayment'] != null ? _toDouble(json['downPayment']) : null,
      remainingAmount: json['remainingAmount'] != null
          ? _toDouble(json['remainingAmount'])
          : null,
      installmentCount: (json['installmentCount'] as num?)?.toInt(),
      installmentAmount: json['installmentAmount'] != null
          ? _toDouble(json['installmentAmount'])
          : null,
      paymentFrequency: json['paymentFrequency']?.toString(),
      paymentStartDate: json['paymentStartDate']?.toString(),
      handoverDate: json['handoverDate']?.toString(),
      inspectionTerms: json['inspectionTerms']?.toString(),
      specialTerms: json['specialTerms']?.toString(),
      buyerNotes: json['buyerNotes']?.toString(),
      status: json['status']?.toString() ?? 'PENDING',
      expiresAt: json['expiresAt']?.toString() ?? '',
      buyerConfirmedAt: json['buyerConfirmedAt']?.toString(),
      sellerConfirmedAt: json['sellerConfirmedAt']?.toString(),
      createdAt: json['createdAt']?.toString() ?? '',
    );
  }
}

class RentalOfferVersion {
  final String id;
  final int versionNumber;
  final String offeredByRole;
  final String rentalPeriodType;
  final double proposedRent;
  final String currency;
  final double securityDeposit;
  final double? advancePayment;
  final String paymentFrequency;
  final int leaseDurationMonths;
  final String leaseStartDate;
  final String? leaseEndDate;
  final String? renewalTerms;
  final String? rentEscalationTerms;
  final String? terminationTerms;
  final String? handoverDate;
  final String? maintenanceResponsibility;
  final String? utilitiesResponsibility;
  final String? specialTerms;
  final String? notes;
  final String status;
  final String expiresAt;
  final String? buyerConfirmedAt;
  final String? sellerConfirmedAt;
  final String createdAt;

  const RentalOfferVersion({
    required this.id,
    required this.versionNumber,
    required this.offeredByRole,
    required this.rentalPeriodType,
    required this.proposedRent,
    required this.currency,
    required this.securityDeposit,
    this.advancePayment,
    required this.paymentFrequency,
    required this.leaseDurationMonths,
    required this.leaseStartDate,
    this.leaseEndDate,
    this.renewalTerms,
    this.rentEscalationTerms,
    this.terminationTerms,
    this.handoverDate,
    this.maintenanceResponsibility,
    this.utilitiesResponsibility,
    this.specialTerms,
    this.notes,
    required this.status,
    required this.expiresAt,
    this.buyerConfirmedAt,
    this.sellerConfirmedAt,
    required this.createdAt,
  });

  factory RentalOfferVersion.fromJson(Map<String, dynamic> json) {
    return RentalOfferVersion(
      id: json['id']?.toString() ?? '',
      versionNumber: (json['versionNumber'] as num?)?.toInt() ?? 1,
      offeredByRole: json['offeredByRole']?.toString() ?? 'BUYER',
      rentalPeriodType: json['rentalPeriodType']?.toString() ?? 'MONTHLY',
      proposedRent: _toDouble(json['proposedRent']),
      currency: json['currency']?.toString() ?? 'EGP',
      securityDeposit: _toDouble(json['securityDeposit']),
      advancePayment: json['advancePayment'] != null
          ? _toDouble(json['advancePayment'])
          : null,
      paymentFrequency: json['paymentFrequency']?.toString() ?? 'MONTHLY',
      leaseDurationMonths: (json['leaseDurationMonths'] as num?)?.toInt() ?? 12,
      leaseStartDate: json['leaseStartDate']?.toString() ?? '',
      leaseEndDate: json['leaseEndDate']?.toString(),
      renewalTerms: json['renewalTerms']?.toString(),
      rentEscalationTerms: json['rentEscalationTerms']?.toString(),
      terminationTerms: json['terminationTerms']?.toString(),
      handoverDate: json['handoverDate']?.toString(),
      maintenanceResponsibility: json['maintenanceResponsibility']?.toString(),
      utilitiesResponsibility: json['utilitiesResponsibility']?.toString(),
      specialTerms: json['specialTerms']?.toString(),
      notes: json['notes']?.toString(),
      status: json['status']?.toString() ?? 'PENDING',
      expiresAt: json['expiresAt']?.toString() ?? '',
      buyerConfirmedAt: json['buyerConfirmedAt']?.toString(),
      sellerConfirmedAt: json['sellerConfirmedAt']?.toString(),
      createdAt: json['createdAt']?.toString() ?? '',
    );
  }
}

class RealEstateOfferWorkflow {
  final String id;
  final String reference;
  final String listingId;
  final String offerType; // PURCHASE or RENTAL
  final String currentStatus;
  final String? commerceTransactionId;
  final String? negotiationThreadId;
  final String? expiresAt;
  final String createdAt;
  final String updatedAt;
  final Map<String, dynamic> metadata;
  final List<PurchaseOfferVersion> purchaseOffers;
  final List<RentalOfferVersion> rentalOffers;
  final List<Map<String, dynamic>> transitions;
  final List<Map<String, dynamic>> negotiationMessages;

  const RealEstateOfferWorkflow({
    required this.id,
    required this.reference,
    required this.listingId,
    required this.offerType,
    required this.currentStatus,
    this.commerceTransactionId,
    this.negotiationThreadId,
    this.expiresAt,
    required this.createdAt,
    required this.updatedAt,
    this.metadata = const {},
    this.purchaseOffers = const [],
    this.rentalOffers = const [],
    this.transitions = const [],
    this.negotiationMessages = const [],
  });

  bool get isPurchase => offerType == 'PURCHASE';
  bool get isRental => offerType == 'RENTAL';
  String get listingTitle =>
      metadata['listingTitle']?.toString() ?? 'عقار رقم $listingId';

  factory RealEstateOfferWorkflow.fromJson(Map<String, dynamic> json) {
    final pList = (json['purchaseOffers'] as List<dynamic>? ?? [])
        .whereType<Map<String, dynamic>>()
        .map(PurchaseOfferVersion.fromJson)
        .toList();
    final rList = (json['rentalOffers'] as List<dynamic>? ?? [])
        .whereType<Map<String, dynamic>>()
        .map(RentalOfferVersion.fromJson)
        .toList();
    final tList = (json['transitions'] as List<dynamic>? ?? [])
        .whereType<Map<String, dynamic>>()
        .toList();
    final mList = (json['negotiationMessages'] as List<dynamic>? ?? [])
        .whereType<Map<String, dynamic>>()
        .toList();

    return RealEstateOfferWorkflow(
      id: json['id']?.toString() ?? '',
      reference: json['reference']?.toString() ?? '',
      listingId: json['listingId']?.toString() ?? '',
      offerType: json['offerType']?.toString() ??
          (rList.isNotEmpty ? 'RENTAL' : 'PURCHASE'),
      currentStatus: json['currentStatus']?.toString() ?? 'PENDING',
      commerceTransactionId: json['commerceTransactionId']?.toString(),
      negotiationThreadId: json['negotiationThreadId']?.toString(),
      expiresAt: json['expiresAt']?.toString(),
      createdAt: json['createdAt']?.toString() ?? '',
      updatedAt: json['updatedAt']?.toString() ?? '',
      metadata: json['metadata'] is Map<String, dynamic>
          ? json['metadata'] as Map<String, dynamic>
          : const {},
      purchaseOffers: pList,
      rentalOffers: rList,
      transitions: tList,
      negotiationMessages: mList,
    );
  }
}
