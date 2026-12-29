enum EngineeringLocationType {
  home('HOME', 'منزل', 'Home'),
  office('OFFICE', 'مكتب', 'Office'),
  projectSite('PROJECT_SITE', 'موقع مشروع', 'Project Site'),
  workSite('WORK_SITE', 'موقع عمل', 'Work Site'),
  other('OTHER', 'موقع آخر', 'Other');

  final String apiValue;
  final String labelAr;
  final String labelEn;

  const EngineeringLocationType(this.apiValue, this.labelAr, this.labelEn);

  String localizedLabel(bool isArabic) => isArabic ? labelAr : labelEn;

  static EngineeringLocationType fromApi(String? raw) {
    final normalized = (raw ?? '').toUpperCase().trim();
    for (final value in values) {
      if (value.apiValue == normalized) return value;
    }
    return EngineeringLocationType.projectSite;
  }
}

class EngineeringSavedLocationEntity {
  final String id;
  final String label;
  final EngineeringLocationType locationType;
  final String address;
  final String? governorateName;
  final String? cityName;
  final double latitude;
  final double longitude;
  final String? placeId;
  final String? notes;
  final bool isDefault;
  final DateTime? updatedAt;

  const EngineeringSavedLocationEntity({
    required this.id,
    required this.label,
    required this.locationType,
    required this.address,
    required this.latitude,
    required this.longitude,
    this.governorateName,
    this.cityName,
    this.placeId,
    this.notes,
    this.isDefault = false,
    this.updatedAt,
  });

  factory EngineeringSavedLocationEntity.fromJson(Map<String, dynamic> json) {
    return EngineeringSavedLocationEntity(
      id: (json['id'] ?? '').toString(),
      label: (json['label'] ?? '').toString(),
      locationType: EngineeringLocationType.fromApi(
        json['locationType']?.toString(),
      ),
      address: (json['address'] ?? '').toString(),
      governorateName: json['governorateName']?.toString(),
      cityName: json['cityName']?.toString(),
      latitude: (json['latitude'] as num?)?.toDouble() ?? 30.0444,
      longitude: (json['longitude'] as num?)?.toDouble() ?? 31.2357,
      placeId: json['placeId']?.toString(),
      notes: json['notes']?.toString(),
      isDefault: json['isDefault'] == true,
      updatedAt: DateTime.tryParse((json['updatedAt'] ?? '').toString()),
    );
  }
}

class EngineeringLocationInput {
  final String label;
  final EngineeringLocationType locationType;
  final String address;
  final double latitude;
  final double longitude;
  final String? governorateName;
  final String? cityName;
  final String? placeId;
  final String? notes;
  final bool isDefault;

  const EngineeringLocationInput({
    required this.label,
    required this.locationType,
    required this.address,
    required this.latitude,
    required this.longitude,
    this.governorateName,
    this.cityName,
    this.placeId,
    this.notes,
    this.isDefault = false,
  });

  Map<String, dynamic> toJson() => {
        'label': label.trim(),
        'locationType': locationType.apiValue,
        'address': address.trim(),
        'latitude': latitude,
        'longitude': longitude,
        if (governorateName != null && governorateName!.trim().isNotEmpty)
          'governorateName': governorateName!.trim(),
        if (cityName != null && cityName!.trim().isNotEmpty)
          'cityName': cityName!.trim(),
        if (placeId != null && placeId!.trim().isNotEmpty)
          'placeId': placeId!.trim(),
        if (notes != null && notes!.trim().isNotEmpty) 'notes': notes!.trim(),
        'isDefault': isDefault,
      };
}

enum EngineeringFavoritesTab {
  services('services', 'الخدمات الهندسية', 'Services'),
  engineers('engineers', 'المهندسون', 'Engineers'),
  offices('offices', 'المكاتب والشركات', 'Offices & Firms');

  final String apiValue;
  final String labelAr;
  final String labelEn;

  const EngineeringFavoritesTab(this.apiValue, this.labelAr, this.labelEn);

  String localizedLabel(bool isArabic) => isArabic ? labelAr : labelEn;
}

class EngineeringFavoriteItemEntity {
  final String favoriteId;
  final String targetId;
  final EngineeringFavoritesTab tab;
  final String title;
  final String? subtitle;
  final String? imageUrl;
  final double? price;
  final String? currency;
  final String? verificationStatus;

  const EngineeringFavoriteItemEntity({
    required this.favoriteId,
    required this.targetId,
    required this.tab,
    required this.title,
    this.subtitle,
    this.imageUrl,
    this.price,
    this.currency,
    this.verificationStatus,
  });

  factory EngineeringFavoriteItemEntity.fromJson(
    Map<String, dynamic> json,
    EngineeringFavoritesTab tab,
  ) {
    if (tab == EngineeringFavoritesTab.services) {
      final category = json['category'] is Map
          ? Map<String, dynamic>.from(json['category'] as Map)
          : const <String, dynamic>{};
      final provider = json['provider'] is Map
          ? Map<String, dynamic>.from(json['provider'] as Map)
          : const <String, dynamic>{};
      return EngineeringFavoriteItemEntity(
        favoriteId: (json['favoriteId'] ?? '').toString(),
        targetId: (json['listingId'] ?? '').toString(),
        tab: tab,
        title: (json['title'] ?? '').toString(),
        subtitle: provider['displayName']?.toString() ??
            category['nameAr']?.toString(),
        imageUrl: json['thumbnailUrl']?.toString(),
        price: (json['price'] as num?)?.toDouble(),
        currency: json['currency']?.toString(),
        verificationStatus: provider['verificationStatus']?.toString(),
      );
    }

    return EngineeringFavoriteItemEntity(
      favoriteId: (json['favoriteId'] ?? '').toString(),
      targetId: (json['accountId'] ?? '').toString(),
      tab: tab,
      title: (json['displayName'] ?? '').toString(),
      subtitle: json['accountType']?.toString(),
      imageUrl: json['logoUrl']?.toString(),
      verificationStatus: json['verificationStatus']?.toString(),
    );
  }
}

class EngineeringTransactionSummaryEntity {
  final String id;
  final String transactionType;
  final String currentStatus;
  final bool isDisputed;
  final String? conversationId;
  final double? agreedAmount;
  final String currency;
  final String? agreementStatus;
  final String? paymentStatus;
  final DateTime? updatedAt;

  const EngineeringTransactionSummaryEntity({
    required this.id,
    required this.transactionType,
    required this.currentStatus,
    this.isDisputed = false,
    this.conversationId,
    this.agreedAmount,
    this.currency = 'EGP',
    this.agreementStatus,
    this.paymentStatus,
    this.updatedAt,
  });

  factory EngineeringTransactionSummaryEntity.fromJson(
    Map<String, dynamic> json,
  ) {
    return EngineeringTransactionSummaryEntity(
      id: (json['id'] ?? '').toString(),
      transactionType: (json['transactionType'] ?? '').toString(),
      currentStatus: (json['currentStatus'] ?? '').toString(),
      isDisputed: json['isDisputed'] == true,
      conversationId: json['conversationId']?.toString(),
      agreedAmount: (json['agreedAmount'] as num?)?.toDouble(),
      currency: (json['currency'] ?? 'EGP').toString(),
      agreementStatus: json['agreementStatus']?.toString(),
      paymentStatus: json['paymentStatus']?.toString(),
      updatedAt: DateTime.tryParse((json['updatedAt'] ?? '').toString()),
    );
  }
}

class EngineeringDocumentEntity {
  final String id;
  final String category; // agreement, quote, payment
  final String transactionId;
  final String title;
  final String? providerName;
  final String status;
  final int versionNumber;
  final double amount;
  final String currency;
  final DateTime? updatedAt;

  const EngineeringDocumentEntity({
    required this.id,
    required this.category,
    required this.transactionId,
    required this.title,
    this.providerName,
    required this.status,
    this.versionNumber = 1,
    this.amount = 0,
    this.currency = 'EGP',
    this.updatedAt,
  });

  factory EngineeringDocumentEntity.fromJson(Map<String, dynamic> json) {
    return EngineeringDocumentEntity(
      id: (json['id'] ?? '').toString(),
      category: (json['category'] ?? 'agreement').toString(),
      transactionId: (json['transactionId'] ?? '').toString(),
      title: (json['title'] ?? '').toString(),
      providerName: json['providerName']?.toString(),
      status: (json['status'] ?? '').toString(),
      versionNumber: (json['versionNumber'] as num?)?.toInt() ?? 1,
      amount: (json['amount'] as num?)?.toDouble() ?? 0,
      currency: (json['currency'] ?? 'EGP').toString(),
      updatedAt: DateTime.tryParse((json['updatedAt'] ?? '').toString()),
    );
  }
}

class EngineeringReviewEntity {
  final String id;
  final String listingId;
  final String? serviceTitle;
  final String? providerName;
  final int rating;
  final String? comment;
  final String? sellerReply;
  final DateTime? createdAt;

  const EngineeringReviewEntity({
    required this.id,
    required this.listingId,
    this.serviceTitle,
    this.providerName,
    required this.rating,
    this.comment,
    this.sellerReply,
    this.createdAt,
  });

  factory EngineeringReviewEntity.fromJson(Map<String, dynamic> json) {
    return EngineeringReviewEntity(
      id: (json['id'] ?? '').toString(),
      listingId: (json['listingId'] ?? '').toString(),
      serviceTitle: json['serviceTitle']?.toString(),
      providerName: json['providerName']?.toString(),
      rating: (json['rating'] as num?)?.toInt() ?? 5,
      comment: json['comment']?.toString(),
      sellerReply: json['sellerReply']?.toString(),
      createdAt: DateTime.tryParse((json['createdAt'] ?? '').toString()),
    );
  }
}

class PendingEngineeringReviewEntity {
  final String transactionId;
  final String listingId;
  final DateTime? completedAt;

  const PendingEngineeringReviewEntity({
    required this.transactionId,
    required this.listingId,
    this.completedAt,
  });

  factory PendingEngineeringReviewEntity.fromJson(Map<String, dynamic> json) {
    return PendingEngineeringReviewEntity(
      transactionId: (json['transactionId'] ?? '').toString(),
      listingId: (json['listingId'] ?? '').toString(),
      completedAt: DateTime.tryParse((json['completedAt'] ?? '').toString()),
    );
  }
}

class EngineeringReviewsBundle {
  final List<EngineeringReviewEntity> submitted;
  final List<PendingEngineeringReviewEntity> pending;

  const EngineeringReviewsBundle({
    this.submitted = const [],
    this.pending = const [],
  });
}

class EngineeringComparisonItemEntity {
  final String id;
  final String title;
  final String? subtitle;
  final double? price;
  final String currency;
  final String? location;
  final String? verificationStatus;

  const EngineeringComparisonItemEntity({
    required this.id,
    required this.title,
    this.subtitle,
    this.price,
    this.currency = 'EGP',
    this.location,
    this.verificationStatus,
  });

  factory EngineeringComparisonItemEntity.fromJson(Map<String, dynamic> json) {
    return EngineeringComparisonItemEntity(
      id: (json['id'] ?? '').toString(),
      title: (json['title'] ?? json['displayName'] ?? json['providerName'] ?? '')
          .toString(),
      subtitle: (json['specialty'] ?? json['accountType'] ?? json['status'])
          ?.toString(),
      price: (json['price'] as num?)?.toDouble() ??
          (json['totalAmount'] as num?)?.toDouble(),
      currency: (json['currency'] ?? 'EGP').toString(),
      location: json['location']?.toString(),
      verificationStatus: json['verificationStatus']?.toString(),
    );
  }
}

class EngineeringProjectSummaryEntity {
  final String id;
  final String name;
  final String projectTypeKey;
  final String? description;
  final String? address;
  final double? estimatedBudget;
  final String currency;
  final String status;
  final int milestonesCount;
  final int membersCount;
  final int transactionsCount;
  final int version;

  const EngineeringProjectSummaryEntity({
    required this.id,
    required this.name,
    required this.projectTypeKey,
    this.description,
    this.address,
    this.estimatedBudget,
    this.currency = 'EGP',
    this.status = 'PLANNING',
    this.milestonesCount = 0,
    this.membersCount = 0,
    this.transactionsCount = 0,
    this.version = 1,
  });

  factory EngineeringProjectSummaryEntity.fromJson(Map<String, dynamic> json) {
    final counts = json['counts'] is Map
        ? Map<String, dynamic>.from(json['counts'] as Map)
        : const <String, dynamic>{};
    return EngineeringProjectSummaryEntity(
      id: (json['id'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      projectTypeKey: (json['projectTypeKey'] ?? '').toString(),
      description: json['description']?.toString(),
      address: json['address']?.toString(),
      estimatedBudget: (json['estimatedBudget'] as num?)?.toDouble(),
      currency: (json['currency'] ?? 'EGP').toString(),
      status: (json['status'] ?? 'PLANNING').toString(),
      milestonesCount: (counts['milestones'] as num?)?.toInt() ?? 0,
      membersCount: (counts['members'] as num?)?.toInt() ?? 0,
      transactionsCount: (counts['transactions'] as num?)?.toInt() ?? 0,
      version: (json['version'] as num?)?.toInt() ?? 1,
    );
  }
}

class EngineeringProjectMilestoneEntity {
  final String id;
  final String title;
  final String? description;
  final int progressPercent;
  final String status;
  final int version;
  final String? providerNotes;
  final String? buyerNotes;

  const EngineeringProjectMilestoneEntity({
    required this.id,
    required this.title,
    this.description,
    this.progressPercent = 0,
    this.status = 'PENDING',
    this.version = 1,
    this.providerNotes,
    this.buyerNotes,
  });

  factory EngineeringProjectMilestoneEntity.fromJson(Map<String, dynamic> json) {
    return EngineeringProjectMilestoneEntity(
      id: (json['id'] ?? '').toString(),
      title: (json['title'] ?? '').toString(),
      description: json['description']?.toString(),
      progressPercent: (json['progressPercent'] as num?)?.toInt() ?? 0,
      status: (json['status'] ?? 'PENDING').toString(),
      version: (json['version'] as num?)?.toInt() ?? 1,
      providerNotes: json['providerNotes']?.toString(),
      buyerNotes: json['buyerNotes']?.toString(),
    );
  }
}

class EngineeringProjectMemberEntity {
  final String id;
  final String role;
  final String status;
  final String? accountId;
  final String? userId;

  const EngineeringProjectMemberEntity({
    required this.id,
    required this.role,
    required this.status,
    this.accountId,
    this.userId,
  });

  factory EngineeringProjectMemberEntity.fromJson(Map<String, dynamic> json) {
    return EngineeringProjectMemberEntity(
      id: (json['id'] ?? '').toString(),
      role: (json['role'] ?? '').toString(),
      status: (json['status'] ?? 'PENDING').toString(),
      accountId: json['accountId']?.toString(),
      userId: json['userId']?.toString(),
    );
  }
}

class EngineeringProjectDetailEntity {
  final EngineeringProjectSummaryEntity summary;
  final int overallProgressPercent;
  final List<EngineeringProjectMilestoneEntity> milestones;
  final List<EngineeringProjectMemberEntity> members;

  const EngineeringProjectDetailEntity({
    required this.summary,
    this.overallProgressPercent = 0,
    this.milestones = const [],
    this.members = const [],
  });

  factory EngineeringProjectDetailEntity.fromJson(Map<String, dynamic> json) {
    final milestonesRaw = json['milestones'] is List
        ? (json['milestones'] as List).whereType<Map>()
        : const <Map>[];
    final membersRaw = json['members'] is List
        ? (json['members'] as List).whereType<Map>()
        : const <Map>[];
    return EngineeringProjectDetailEntity(
      summary: EngineeringProjectSummaryEntity.fromJson(json),
      overallProgressPercent:
          (json['overallProgressPercent'] as num?)?.toInt() ?? 0,
      milestones: milestonesRaw
          .map(
            (e) => EngineeringProjectMilestoneEntity.fromJson(
              Map<String, dynamic>.from(e),
            ),
          )
          .toList(),
      members: membersRaw
          .map(
            (e) => EngineeringProjectMemberEntity.fromJson(
              Map<String, dynamic>.from(e),
            ),
          )
          .toList(),
    );
  }
}

class EngineeringChangeOrderEntity {
  final String id;
  final String title;
  final String reason;
  final String type;
  final double amount;
  final String currency;
  final String status;
  final int version;

  const EngineeringChangeOrderEntity({
    required this.id,
    required this.title,
    required this.reason,
    required this.type,
    required this.amount,
    this.currency = 'EGP',
    required this.status,
    this.version = 1,
  });

  factory EngineeringChangeOrderEntity.fromJson(Map<String, dynamic> json) {
    return EngineeringChangeOrderEntity(
      id: (json['id'] ?? '').toString(),
      title: (json['title'] ?? '').toString(),
      reason: (json['reason'] ?? '').toString(),
      type: (json['type'] ?? 'ADDITIONAL_COST').toString(),
      amount: (json['amount'] as num?)?.toDouble() ?? 0,
      currency: (json['currency'] ?? 'EGP').toString(),
      status: (json['status'] ?? 'PENDING_APPROVAL').toString(),
      version: (json['version'] as num?)?.toInt() ?? 1,
    );
  }
}

class EngineeringBudgetSummaryEntity {
  final String projectId;
  final String currency;
  final double originalEstimatedBudget;
  final double agreedContractsTotal;
  final double approvedAdditionalCosts;
  final double paidAmount;
  final double pendingPaymentAmount;
  final double remainingBalance;
  final List<EngineeringChangeOrderEntity> changeOrders;

  const EngineeringBudgetSummaryEntity({
    required this.projectId,
    this.currency = 'EGP',
    this.originalEstimatedBudget = 0,
    this.agreedContractsTotal = 0,
    this.approvedAdditionalCosts = 0,
    this.paidAmount = 0,
    this.pendingPaymentAmount = 0,
    this.remainingBalance = 0,
    this.changeOrders = const [],
  });

  factory EngineeringBudgetSummaryEntity.fromJson(Map<String, dynamic> json) {
    final ordersRaw = json['changeOrders'] is List
        ? (json['changeOrders'] as List).whereType<Map>()
        : const <Map>[];
    return EngineeringBudgetSummaryEntity(
      projectId: (json['projectId'] ?? '').toString(),
      currency: (json['currency'] ?? 'EGP').toString(),
      originalEstimatedBudget:
          (json['originalEstimatedBudget'] as num?)?.toDouble() ?? 0,
      agreedContractsTotal:
          (json['agreedContractsTotal'] as num?)?.toDouble() ?? 0,
      approvedAdditionalCosts:
          (json['approvedAdditionalCosts'] as num?)?.toDouble() ?? 0,
      paidAmount: (json['paidAmount'] as num?)?.toDouble() ?? 0,
      pendingPaymentAmount:
          (json['pendingPaymentAmount'] as num?)?.toDouble() ?? 0,
      remainingBalance: (json['remainingBalance'] as num?)?.toDouble() ?? 0,
      changeOrders: ordersRaw
          .map(
            (e) => EngineeringChangeOrderEntity.fromJson(
              Map<String, dynamic>.from(e),
            ),
          )
          .toList(),
    );
  }
}

class EngineeringProjectFileEntity {
  final String id;
  final String projectId;
  final String title;
  final String category;
  final int currentVersionNumber;
  final String visibility;
  final String? mimeType;
  final int? sizeBytes;

  const EngineeringProjectFileEntity({
    required this.id,
    required this.projectId,
    required this.title,
    required this.category,
    this.currentVersionNumber = 1,
    this.visibility = 'PROJECT_MEMBERS',
    this.mimeType,
    this.sizeBytes,
  });

  factory EngineeringProjectFileEntity.fromJson(Map<String, dynamic> json) {
    final latest = json['latestVersion'] is Map
        ? Map<String, dynamic>.from(json['latestVersion'] as Map)
        : const <String, dynamic>{};
    return EngineeringProjectFileEntity(
      id: (json['id'] ?? '').toString(),
      projectId: (json['projectId'] ?? '').toString(),
      title: (json['title'] ?? '').toString(),
      category: (json['category'] ?? 'OTHER').toString(),
      currentVersionNumber:
          (json['currentVersionNumber'] as num?)?.toInt() ?? 1,
      visibility: (json['visibility'] ?? 'PROJECT_MEMBERS').toString(),
      mimeType: latest['mimeType']?.toString(),
      sizeBytes: (latest['sizeBytes'] as num?)?.toInt(),
    );
  }
}

class EngineeringAppointmentEntity {
  final String id;
  final String providerAccountId;
  final String? projectId;
  final String appointmentType;
  final String address;
  final DateTime? scheduledAt;
  final int durationMinutes;
  final String status;
  final String? notes;
  final String? reportFileId;
  final int version;

  const EngineeringAppointmentEntity({
    required this.id,
    required this.providerAccountId,
    this.projectId,
    required this.appointmentType,
    required this.address,
    this.scheduledAt,
    this.durationMinutes = 60,
    required this.status,
    this.notes,
    this.reportFileId,
    this.version = 1,
  });

  factory EngineeringAppointmentEntity.fromJson(Map<String, dynamic> json) {
    return EngineeringAppointmentEntity(
      id: (json['id'] ?? '').toString(),
      providerAccountId: (json['providerAccountId'] ?? '').toString(),
      projectId: json['projectId']?.toString(),
      appointmentType: (json['appointmentType'] ?? 'SITE_INSPECTION').toString(),
      address: (json['address'] ?? '').toString(),
      scheduledAt: DateTime.tryParse((json['scheduledAt'] ?? '').toString()),
      durationMinutes: (json['durationMinutes'] as num?)?.toInt() ?? 60,
      status: (json['status'] ?? 'PENDING_CONFIRMATION').toString(),
      notes: json['notes']?.toString(),
      reportFileId: json['reportFileId']?.toString(),
      version: (json['version'] as num?)?.toInt() ?? 1,
    );
  }
}

class EngineeringPreferencesEntity {
  final int searchRadiusKm;
  final List<String> preferredSpecialties;
  final bool showEngineers;
  final bool showOffices;
  final bool notifyQuotes;
  final bool notifyAppointments;
  final bool notifyProjectUpdates;

  const EngineeringPreferencesEntity({
    this.searchRadiusKm = 25,
    this.preferredSpecialties = const [],
    this.showEngineers = true,
    this.showOffices = true,
    this.notifyQuotes = true,
    this.notifyAppointments = true,
    this.notifyProjectUpdates = true,
  });

  factory EngineeringPreferencesEntity.fromJson(Map<String, dynamic> json) {
    final vis = json['providerVisibility'] is Map
        ? Map<String, dynamic>.from(json['providerVisibility'] as Map)
        : const <String, dynamic>{};
    final notif = json['notificationPrefs'] is Map
        ? Map<String, dynamic>.from(json['notificationPrefs'] as Map)
        : const <String, dynamic>{};
    final specs = json['preferredSpecialties'] is List
        ? (json['preferredSpecialties'] as List).map((e) => e.toString()).toList()
        : const <String>[];
    return EngineeringPreferencesEntity(
      searchRadiusKm: (json['searchRadiusKm'] as num?)?.toInt() ?? 25,
      preferredSpecialties: specs,
      showEngineers: vis['engineers'] != false,
      showOffices: vis['offices'] != false,
      notifyQuotes: notif['quotes'] != false,
      notifyAppointments: notif['appointments'] != false,
      notifyProjectUpdates: notif['projectUpdates'] != false,
    );
  }

  Map<String, dynamic> toUpdateJson() => {
        'searchRadiusKm': searchRadiusKm,
        'preferredSpecialties': preferredSpecialties,
        'providerVisibility': {
          'engineers': showEngineers,
          'offices': showOffices,
        },
        'notificationPrefs': {
          'quotes': notifyQuotes,
          'appointments': notifyAppointments,
          'projectUpdates': notifyProjectUpdates,
        },
      };
}

class EngineeringDisputeEntity {
  final String id;
  final String reference;
  final String transactionId;
  final String status;
  final String category;
  final String reason;
  final String? resolutionDecision;
  final String? resolutionNotes;

  const EngineeringDisputeEntity({
    required this.id,
    required this.reference,
    required this.transactionId,
    required this.status,
    required this.category,
    required this.reason,
    this.resolutionDecision,
    this.resolutionNotes,
  });

  factory EngineeringDisputeEntity.fromJson(Map<String, dynamic> json) {
    return EngineeringDisputeEntity(
      id: (json['id'] ?? '').toString(),
      reference: (json['reference'] ?? '').toString(),
      transactionId: (json['transactionId'] ?? '').toString(),
      status: (json['status'] ?? 'OPEN').toString(),
      category: (json['category'] ?? 'OTHER').toString(),
      reason: (json['reason'] ?? '').toString(),
      resolutionDecision: json['resolutionDecision']?.toString(),
      resolutionNotes: json['resolutionNotes']?.toString(),
    );
  }
}
