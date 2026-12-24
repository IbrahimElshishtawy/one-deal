class WorkflowStepEntity {
  final String stepKey;
  final String nameEn;
  final String nameAr;
  final int sortOrder;
  final String mappedMainStatus;
  final bool isTerminal;
  final bool allowCancellation;

  const WorkflowStepEntity({
    required this.stepKey,
    required this.nameEn,
    required this.nameAr,
    required this.sortOrder,
    required this.mappedMainStatus,
    required this.isTerminal,
    required this.allowCancellation,
  });

  factory WorkflowStepEntity.fromJson(Map<String, dynamic> json) {
    return WorkflowStepEntity(
      stepKey: (json['stepKey'] ?? '').toString(),
      nameEn: (json['nameEn'] ?? '').toString(),
      nameAr: (json['nameAr'] ?? '').toString(),
      sortOrder: (json['sortOrder'] as num?)?.toInt() ?? 0,
      mappedMainStatus: (json['mappedMainStatus'] ?? 'INITIATED').toString(),
      isTerminal: json['isTerminal'] == true,
      allowCancellation: json['allowCancellation'] != false,
    );
  }
}

class WorkflowVersionEntity {
  final String id;
  final int versionNumber;
  final String status;
  final List<WorkflowStepEntity> steps;

  const WorkflowVersionEntity({
    required this.id,
    required this.versionNumber,
    required this.status,
    required this.steps,
  });

  factory WorkflowVersionEntity.fromJson(Map<String, dynamic> json) {
    final rawSteps = (json['steps'] as List?) ?? const [];
    return WorkflowVersionEntity(
      id: (json['id'] ?? '').toString(),
      versionNumber: (json['versionNumber'] as num?)?.toInt() ?? 1,
      status: (json['status'] ?? 'PUBLISHED').toString(),
      steps: rawSteps
          .whereType<Map>()
          .map((e) => WorkflowStepEntity.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
    );
  }
}

class BuyerRequestEntity {
  final String id;
  final String reference;
  final String sectionSlug;
  final String title;
  final String description;
  final String status;
  final String acceptanceMode;
  final String currency;
  final double? budgetMin;
  final double? budgetMax;
  final int offersCount;
  final DateTime? createdAt;

  const BuyerRequestEntity({
    required this.id,
    required this.reference,
    required this.sectionSlug,
    required this.title,
    required this.description,
    required this.status,
    required this.acceptanceMode,
    required this.currency,
    this.budgetMin,
    this.budgetMax,
    this.offersCount = 0,
    this.createdAt,
  });

  factory BuyerRequestEntity.fromJson(Map<String, dynamic> json) {
    final countMap = json['_count'] as Map?;
    return BuyerRequestEntity(
      id: (json['id'] ?? '').toString(),
      reference: (json['reference'] ?? '').toString(),
      sectionSlug: (json['sectionSlug'] ?? '').toString(),
      title: (json['title'] ?? '').toString(),
      description: (json['description'] ?? '').toString(),
      status: (json['status'] ?? 'PUBLISHED').toString(),
      acceptanceMode: (json['acceptanceMode'] ?? 'EXCLUSIVE').toString(),
      currency: (json['currency'] ?? 'EGP').toString(),
      budgetMin: double.tryParse('${json['budgetMin']}'),
      budgetMax: double.tryParse('${json['budgetMax']}'),
      offersCount: (countMap?['offers'] as num?)?.toInt() ?? 0,
      createdAt: DateTime.tryParse('${json['createdAt']}'),
    );
  }
}

class OfferEntity {
  final String id;
  final String reference;
  final int offerVersion;
  final String proposerRole;
  final String status;
  final double subtotalAmount;
  final double deliveryFee;
  final double totalAmount;
  final String currency;
  final int? estimatedDays;
  final String? notes;

  const OfferEntity({
    required this.id,
    required this.reference,
    required this.offerVersion,
    required this.proposerRole,
    required this.status,
    required this.subtotalAmount,
    required this.deliveryFee,
    required this.totalAmount,
    required this.currency,
    this.estimatedDays,
    this.notes,
  });

  factory OfferEntity.fromJson(Map<String, dynamic> json) {
    return OfferEntity(
      id: (json['id'] ?? '').toString(),
      reference: (json['reference'] ?? '').toString(),
      offerVersion: (json['offerVersion'] as num?)?.toInt() ?? 1,
      proposerRole: (json['proposerRole'] ?? 'SELLER').toString(),
      status: (json['status'] ?? 'SUBMITTED').toString(),
      subtotalAmount: double.tryParse('${json['subtotalAmount']}') ?? 0,
      deliveryFee: double.tryParse('${json['deliveryFee']}') ?? 0,
      totalAmount: double.tryParse('${json['totalAmount']}') ?? 0,
      currency: (json['currency'] ?? 'EGP').toString(),
      estimatedDays: (json['estimatedDays'] as num?)?.toInt(),
      notes: json['notes']?.toString(),
    );
  }
}
