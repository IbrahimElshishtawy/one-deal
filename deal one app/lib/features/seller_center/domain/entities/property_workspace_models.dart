class WorkspaceSmartAlert {
  final String code;
  final String severity;
  final String titleAr;
  final String titleEn;
  final String actionType;

  const WorkspaceSmartAlert({
    required this.code,
    required this.severity,
    required this.titleAr,
    required this.titleEn,
    required this.actionType,
  });

  factory WorkspaceSmartAlert.fromJson(Map<String, dynamic> json) {
    return WorkspaceSmartAlert(
      code: json['code']?.toString() ?? '',
      severity: json['severity']?.toString() ?? 'info',
      titleAr: json['titleAr']?.toString() ?? '',
      titleEn: json['titleEn']?.toString() ?? '',
      actionType: json['actionType']?.toString() ?? 'edit',
    );
  }
}

class WorkspaceKpis {
  final int viewsCount;
  final int favoritesCount;
  final int inquiriesCount;
  final int contactRevealsCount;
  final int viewingsCount;
  final int completenessScore;

  const WorkspaceKpis({
    required this.viewsCount,
    required this.favoritesCount,
    required this.inquiriesCount,
    required this.contactRevealsCount,
    required this.viewingsCount,
    required this.completenessScore,
  });

  factory WorkspaceKpis.fromJson(Map<String, dynamic> json) {
    return WorkspaceKpis(
      viewsCount: (json['viewsCount'] as num?)?.toInt() ?? 0,
      favoritesCount: (json['favoritesCount'] as num?)?.toInt() ?? 0,
      inquiriesCount: (json['inquiriesCount'] as num?)?.toInt() ?? 0,
      contactRevealsCount: (json['contactRevealsCount'] as num?)?.toInt() ?? 0,
      viewingsCount: (json['viewingsCount'] as num?)?.toInt() ?? 0,
      completenessScore: (json['completenessScore'] as num?)?.toInt() ?? 0,
    );
  }
}

class WorkspaceTabsSummary {
  final int interestedCount;
  final int favoritesCount;
  final int inquiriesCount;
  final int unansweredInquiriesCount;
  final int viewingsCount;
  final int pendingViewingsCount;
  final int commentsCount;
  final int reviewsCount;
  final bool commentsSupported;
  final bool reviewsSupported;

  const WorkspaceTabsSummary({
    required this.interestedCount,
    required this.favoritesCount,
    required this.inquiriesCount,
    required this.unansweredInquiriesCount,
    required this.viewingsCount,
    required this.pendingViewingsCount,
    required this.commentsCount,
    required this.reviewsCount,
    required this.commentsSupported,
    required this.reviewsSupported,
  });

  factory WorkspaceTabsSummary.fromJson(Map<String, dynamic> json) {
    return WorkspaceTabsSummary(
      interestedCount: (json['interestedCount'] as num?)?.toInt() ?? 0,
      favoritesCount: (json['favoritesCount'] as num?)?.toInt() ?? 0,
      inquiriesCount: (json['inquiriesCount'] as num?)?.toInt() ?? 0,
      unansweredInquiriesCount:
          (json['unansweredInquiriesCount'] as num?)?.toInt() ?? 0,
      viewingsCount: (json['viewingsCount'] as num?)?.toInt() ?? 0,
      pendingViewingsCount:
          (json['pendingViewingsCount'] as num?)?.toInt() ?? 0,
      commentsCount: (json['commentsCount'] as num?)?.toInt() ?? 0,
      reviewsCount: (json['reviewsCount'] as num?)?.toInt() ?? 0,
      commentsSupported: json['commentsSupported'] == true,
      reviewsSupported: json['reviewsSupported'] == true,
    );
  }
}

class WorkspaceLifecycleFlags {
  final bool canEdit;
  final bool canRenew;
  final bool canPause;
  final bool canResume;
  final bool canMarkSoldOrRented;
  final bool canDuplicate;
  final bool canArchive;
  final bool canDelete;
  final int dealsCount;

  const WorkspaceLifecycleFlags({
    required this.canEdit,
    required this.canRenew,
    required this.canPause,
    required this.canResume,
    required this.canMarkSoldOrRented,
    required this.canDuplicate,
    required this.canArchive,
    required this.canDelete,
    required this.dealsCount,
  });

  factory WorkspaceLifecycleFlags.fromJson(Map<String, dynamic> json) {
    return WorkspaceLifecycleFlags(
      canEdit: json['canEdit'] == true,
      canRenew: json['canRenew'] == true,
      canPause: json['canPause'] == true,
      canResume: json['canResume'] == true,
      canMarkSoldOrRented: json['canMarkSoldOrRented'] == true,
      canDuplicate: json['canDuplicate'] == true,
      canArchive: json['canArchive'] == true,
      canDelete: json['canDelete'] == true,
      dealsCount: (json['dealsCount'] as num?)?.toInt() ?? 0,
    );
  }
}

class PropertyWorkspaceEntity {
  final Map<String, dynamic> listing;
  final WorkspaceKpis kpis;
  final List<WorkspaceSmartAlert> alerts;
  final WorkspaceTabsSummary tabs;
  final WorkspaceLifecycleFlags lifecycle;

  const PropertyWorkspaceEntity({
    required this.listing,
    required this.kpis,
    required this.alerts,
    required this.tabs,
    required this.lifecycle,
  });

  factory PropertyWorkspaceEntity.fromJson(Map<String, dynamic> json) {
    return PropertyWorkspaceEntity(
      listing: Map<String, dynamic>.from(json['listing'] as Map? ?? {}),
      kpis: WorkspaceKpis.fromJson(
        Map<String, dynamic>.from(json['kpis'] as Map? ?? {}),
      ),
      alerts: (json['alerts'] as List? ?? const [])
          .whereType<Map>()
          .map((e) => WorkspaceSmartAlert.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
      tabs: WorkspaceTabsSummary.fromJson(
        Map<String, dynamic>.from(json['tabs'] as Map? ?? {}),
      ),
      lifecycle: WorkspaceLifecycleFlags.fromJson(
        Map<String, dynamic>.from(json['lifecycle'] as Map? ?? {}),
      ),
    );
  }
}

class InterestedFavoriteItem {
  final String id;
  final String buyerUserId;
  final String buyerDisplayName;
  final String? buyerAvatarUrl;
  final DateTime? favoritedAt;
  final String contactStatus;
  final String? conversationId;
  final bool canInitiateOutreach;

  const InterestedFavoriteItem({
    required this.id,
    required this.buyerUserId,
    required this.buyerDisplayName,
    this.buyerAvatarUrl,
    this.favoritedAt,
    required this.contactStatus,
    this.conversationId,
    required this.canInitiateOutreach,
  });

  factory InterestedFavoriteItem.fromJson(Map<String, dynamic> json) {
    return InterestedFavoriteItem(
      id: json['id']?.toString() ?? '',
      buyerUserId: json['buyerUserId']?.toString() ?? '',
      buyerDisplayName: json['buyerDisplayName']?.toString() ?? 'مشتري مهتم',
      buyerAvatarUrl: json['buyerAvatarUrl']?.toString(),
      favoritedAt: DateTime.tryParse(json['favoritedAt']?.toString() ?? ''),
      contactStatus: json['contactStatus']?.toString() ?? 'not_contacted',
      conversationId: json['conversationId']?.toString(),
      canInitiateOutreach: json['canInitiateOutreach'] == true,
    );
  }
}

class InterestedInquiryItem {
  final String conversationId;
  final String buyerUserId;
  final String buyerDisplayName;
  final String? buyerAvatarUrl;
  final String lastMessageText;
  final DateTime? lastMessageAt;
  final String replyStatus;

  const InterestedInquiryItem({
    required this.conversationId,
    required this.buyerUserId,
    required this.buyerDisplayName,
    this.buyerAvatarUrl,
    required this.lastMessageText,
    this.lastMessageAt,
    required this.replyStatus,
  });

  factory InterestedInquiryItem.fromJson(Map<String, dynamic> json) {
    return InterestedInquiryItem(
      conversationId: json['conversationId']?.toString() ?? '',
      buyerUserId: json['buyerUserId']?.toString() ?? '',
      buyerDisplayName: json['buyerDisplayName']?.toString() ?? 'مشتري',
      buyerAvatarUrl: json['buyerAvatarUrl']?.toString(),
      lastMessageText: json['lastMessageText']?.toString() ?? '',
      lastMessageAt: DateTime.tryParse(json['lastMessageAt']?.toString() ?? ''),
      replyStatus: json['replyStatus']?.toString() ?? 'replied',
    );
  }
}

class InterestedViewingItem {
  final String id;
  final String type; // individual | open_house
  final String buyerUserId;
  final String buyerDisplayName;
  final String? buyerAvatarUrl;
  final DateTime? scheduledAt;
  final String status;
  final String? notes;
  final String? rejectionReason;
  final String? viewingTitle;

  const InterestedViewingItem({
    required this.id,
    required this.type,
    required this.buyerUserId,
    required this.buyerDisplayName,
    this.buyerAvatarUrl,
    this.scheduledAt,
    required this.status,
    this.notes,
    this.rejectionReason,
    this.viewingTitle,
  });

  factory InterestedViewingItem.fromJson(Map<String, dynamic> json) {
    return InterestedViewingItem(
      id: json['id']?.toString() ?? '',
      type: json['type']?.toString() ?? 'individual',
      buyerUserId: json['buyerUserId']?.toString() ?? '',
      buyerDisplayName: json['buyerDisplayName']?.toString() ?? 'مشتري',
      buyerAvatarUrl: json['buyerAvatarUrl']?.toString(),
      scheduledAt: DateTime.tryParse(json['scheduledAt']?.toString() ?? ''),
      status: json['status']?.toString() ?? 'pending',
      notes: json['notes']?.toString(),
      rejectionReason: json['rejectionReason']?.toString(),
      viewingTitle: json['viewingTitle']?.toString(),
    );
  }
}

class PropertyInterestedEntity {
  final List<InterestedFavoriteItem> favorites;
  final List<InterestedInquiryItem> inquiries;
  final List<InterestedViewingItem> individualBookings;
  final List<InterestedViewingItem> openHouseBookings;

  const PropertyInterestedEntity({
    required this.favorites,
    required this.inquiries,
    required this.individualBookings,
    required this.openHouseBookings,
  });

  factory PropertyInterestedEntity.fromJson(Map<String, dynamic> json) {
    final viewings = Map<String, dynamic>.from(json['viewings'] as Map? ?? {});
    return PropertyInterestedEntity(
      favorites: (json['favorites'] as List? ?? const [])
          .whereType<Map>()
          .map(
            (e) => InterestedFavoriteItem.fromJson(Map<String, dynamic>.from(e)),
          )
          .toList(),
      inquiries: (json['inquiries'] as List? ?? const [])
          .whereType<Map>()
          .map(
            (e) => InterestedInquiryItem.fromJson(Map<String, dynamic>.from(e)),
          )
          .toList(),
      individualBookings: (viewings['individualBookings'] as List? ?? const [])
          .whereType<Map>()
          .map(
            (e) => InterestedViewingItem.fromJson(Map<String, dynamic>.from(e)),
          )
          .toList(),
      openHouseBookings: (viewings['openHouseBookings'] as List? ?? const [])
          .whereType<Map>()
          .map(
            (e) => InterestedViewingItem.fromJson(Map<String, dynamic>.from(e)),
          )
          .toList(),
    );
  }
}

class CloseDealResultEntity {
  final String transactionId;
  final String sellerDealId;
  final String availabilityStatus;
  final bool viaDealOne;

  const CloseDealResultEntity({
    required this.transactionId,
    required this.sellerDealId,
    required this.availabilityStatus,
    required this.viaDealOne,
  });

  factory CloseDealResultEntity.fromJson(Map<String, dynamic> json) {
    return CloseDealResultEntity(
      transactionId: json['transactionId']?.toString() ?? '',
      sellerDealId: json['sellerDealId']?.toString() ?? '',
      availabilityStatus: json['availabilityStatus']?.toString() ?? 'sold',
      viaDealOne: json['viaDealOne'] == true,
    );
  }
}
