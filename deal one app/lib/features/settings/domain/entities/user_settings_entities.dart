class UserNotificationPreferencesEntity {
  final bool inAppEnabled;
  final bool pushEnabled;
  final bool emailEnabled;
  final bool adApproved;
  final bool adRejected;
  final bool adChangesRequired;
  final bool adExpiring;
  final bool adExpired;
  final bool newMessage;
  final bool newConversation;
  final bool conversationUpdates;
  final bool newFavorite;
  final bool newInteraction;
  final bool adActivity;
  final bool verificationUpdates;
  final bool categoryPermissionUpdates;
  final bool appointmentUpdates;
  final bool promotionalNotifications;
  final bool securityAlerts;
  final bool systemAnnouncements;

  const UserNotificationPreferencesEntity({
    this.inAppEnabled = true,
    this.pushEnabled = true,
    this.emailEnabled = true,
    this.adApproved = true,
    this.adRejected = true,
    this.adChangesRequired = true,
    this.adExpiring = true,
    this.adExpired = true,
    this.newMessage = true,
    this.newConversation = true,
    this.conversationUpdates = true,
    this.newFavorite = true,
    this.newInteraction = true,
    this.adActivity = true,
    this.verificationUpdates = true,
    this.categoryPermissionUpdates = true,
    this.appointmentUpdates = true,
    this.promotionalNotifications = true,
    this.securityAlerts = true,
    this.systemAnnouncements = true,
  });

  factory UserNotificationPreferencesEntity.fromJson(
    Map<String, dynamic> json,
  ) {
    bool b(String key, {bool fallback = true}) =>
        json[key] is bool ? json[key] as bool : fallback;

    return UserNotificationPreferencesEntity(
      inAppEnabled: b('inAppEnabled'),
      pushEnabled: b('pushEnabled'),
      emailEnabled: b('emailEnabled'),
      adApproved: b('adApproved'),
      adRejected: b('adRejected'),
      adChangesRequired: b('adChangesRequired'),
      adExpiring: b('adExpiring'),
      adExpired: b('adExpired'),
      newMessage: b('newMessage'),
      newConversation: b('newConversation'),
      conversationUpdates: b('conversationUpdates'),
      newFavorite: b('newFavorite'),
      newInteraction: b('newInteraction'),
      adActivity: b('adActivity'),
      verificationUpdates: b('verificationUpdates'),
      categoryPermissionUpdates: b('categoryPermissionUpdates'),
      appointmentUpdates: b('appointmentUpdates'),
      promotionalNotifications: b('promotionalNotifications'),
      securityAlerts: true,
      systemAnnouncements: b('systemAnnouncements'),
    );
  }

  Map<String, dynamic> toPatchJson() => {
        'inAppEnabled': inAppEnabled,
        'pushEnabled': pushEnabled,
        'emailEnabled': emailEnabled,
        'adApproved': adApproved,
        'adRejected': adRejected,
        'adChangesRequired': adChangesRequired,
        'adExpiring': adExpiring,
        'adExpired': adExpired,
        'newMessage': newMessage,
        'newConversation': newConversation,
        'conversationUpdates': conversationUpdates,
        'newFavorite': newFavorite,
        'newInteraction': newInteraction,
        'adActivity': adActivity,
        'verificationUpdates': verificationUpdates,
        'categoryPermissionUpdates': categoryPermissionUpdates,
        'appointmentUpdates': appointmentUpdates,
        'promotionalNotifications': promotionalNotifications,
        'systemAnnouncements': systemAnnouncements,
      };

  UserNotificationPreferencesEntity copyWith({
    bool? inAppEnabled,
    bool? pushEnabled,
    bool? emailEnabled,
    bool? adApproved,
    bool? adRejected,
    bool? adChangesRequired,
    bool? adExpiring,
    bool? adExpired,
    bool? newMessage,
    bool? newConversation,
    bool? conversationUpdates,
    bool? newFavorite,
    bool? newInteraction,
    bool? adActivity,
    bool? verificationUpdates,
    bool? categoryPermissionUpdates,
    bool? appointmentUpdates,
    bool? promotionalNotifications,
    bool? systemAnnouncements,
  }) {
    return UserNotificationPreferencesEntity(
      inAppEnabled: inAppEnabled ?? this.inAppEnabled,
      pushEnabled: pushEnabled ?? this.pushEnabled,
      emailEnabled: emailEnabled ?? this.emailEnabled,
      adApproved: adApproved ?? this.adApproved,
      adRejected: adRejected ?? this.adRejected,
      adChangesRequired: adChangesRequired ?? this.adChangesRequired,
      adExpiring: adExpiring ?? this.adExpiring,
      adExpired: adExpired ?? this.adExpired,
      newMessage: newMessage ?? this.newMessage,
      newConversation: newConversation ?? this.newConversation,
      conversationUpdates: conversationUpdates ?? this.conversationUpdates,
      newFavorite: newFavorite ?? this.newFavorite,
      newInteraction: newInteraction ?? this.newInteraction,
      adActivity: adActivity ?? this.adActivity,
      verificationUpdates: verificationUpdates ?? this.verificationUpdates,
      categoryPermissionUpdates:
          categoryPermissionUpdates ?? this.categoryPermissionUpdates,
      appointmentUpdates: appointmentUpdates ?? this.appointmentUpdates,
      promotionalNotifications:
          promotionalNotifications ?? this.promotionalNotifications,
      securityAlerts: true,
      systemAnnouncements: systemAnnouncements ?? this.systemAnnouncements,
    );
  }
}

class UserSettingsEntity {
  final String userId;
  final String preferredLanguage;
  final String preferredTheme;
  final bool hasPassword;
  final String phone;
  final bool isPhoneVerified;
  final String? email;
  final bool isEmailVerified;
  final UserNotificationPreferencesEntity notificationPreferences;

  const UserSettingsEntity({
    required this.userId,
    required this.preferredLanguage,
    required this.preferredTheme,
    required this.hasPassword,
    required this.phone,
    required this.isPhoneVerified,
    this.email,
    this.isEmailVerified = false,
    required this.notificationPreferences,
  });

  factory UserSettingsEntity.fromJson(Map<String, dynamic> json) {
    final notifRaw = json['notificationPreferences'];
    return UserSettingsEntity(
      userId: json['userId']?.toString() ?? '',
      preferredLanguage: json['preferredLanguage']?.toString() ?? 'ar',
      preferredTheme: json['preferredTheme']?.toString() ?? 'system',
      hasPassword: json['hasPassword'] == true,
      phone: json['phone']?.toString() ?? '',
      isPhoneVerified: json['isPhoneVerified'] == true,
      email: json['email']?.toString(),
      isEmailVerified: json['isEmailVerified'] == true,
      notificationPreferences: notifRaw is Map<String, dynamic>
          ? UserNotificationPreferencesEntity.fromJson(notifRaw)
          : const UserNotificationPreferencesEntity(),
    );
  }
}

class DeletionEligibilityEntity {
  final bool canDeleteImmediately;
  final bool hasPassword;
  final bool requiresPasswordVerification;
  final bool requiresConfirmationPhrase;
  final int activeListingsCount;
  final int activeConfirmedBookingsCount;
  final int pendingBookingsCount;
  final int openRfqsCount;
  final bool hasPendingClosureRequest;
  final String? blockingReason;
  final String retentionNoticeAr;
  final String retentionNoticeEn;

  const DeletionEligibilityEntity({
    required this.canDeleteImmediately,
    required this.hasPassword,
    required this.requiresPasswordVerification,
    required this.requiresConfirmationPhrase,
    required this.activeListingsCount,
    required this.activeConfirmedBookingsCount,
    required this.pendingBookingsCount,
    required this.openRfqsCount,
    required this.hasPendingClosureRequest,
    this.blockingReason,
    required this.retentionNoticeAr,
    required this.retentionNoticeEn,
  });

  factory DeletionEligibilityEntity.fromJson(Map<String, dynamic> json) {
    int i(String key) => (json[key] as num?)?.toInt() ?? 0;
    return DeletionEligibilityEntity(
      canDeleteImmediately: json['canDeleteImmediately'] == true,
      hasPassword: json['hasPassword'] == true,
      requiresPasswordVerification:
          json['requiresPasswordVerification'] == true,
      requiresConfirmationPhrase: json['requiresConfirmationPhrase'] == true,
      activeListingsCount: i('activeListingsCount'),
      activeConfirmedBookingsCount: i('activeConfirmedBookingsCount'),
      pendingBookingsCount: i('pendingBookingsCount'),
      openRfqsCount: i('openRfqsCount'),
      hasPendingClosureRequest: json['hasPendingClosureRequest'] == true,
      blockingReason: json['blockingReason']?.toString(),
      retentionNoticeAr: json['retentionNoticeAr']?.toString() ?? '',
      retentionNoticeEn: json['retentionNoticeEn']?.toString() ?? '',
    );
  }
}

class FaqItemEntity {
  final String id;
  final String slug;
  final String titleAr;
  final String titleEn;
  final String bodyAr;
  final String bodyEn;
  final String category;

  const FaqItemEntity({
    required this.id,
    required this.slug,
    required this.titleAr,
    required this.titleEn,
    required this.bodyAr,
    required this.bodyEn,
    required this.category,
  });

  factory FaqItemEntity.fromJson(Map<String, dynamic> json) {
    return FaqItemEntity(
      id: json['id']?.toString() ?? '',
      slug: json['slug']?.toString() ?? '',
      titleAr: json['titleAr']?.toString() ?? '',
      titleEn: json['titleEn']?.toString() ?? '',
      bodyAr: json['bodyAr']?.toString() ?? '',
      bodyEn: json['bodyEn']?.toString() ?? '',
      category: json['category']?.toString() ?? 'general',
    );
  }
}

class SupportTicketEntity {
  final String id;
  final String subject;
  final String description;
  final String category;
  final String? relatedListingId;
  final String? relatedListingTitle;
  final List<String> attachments;
  final String status;
  final String? adminNotes;
  final DateTime createdAt;
  final DateTime updatedAt;

  const SupportTicketEntity({
    required this.id,
    required this.subject,
    required this.description,
    required this.category,
    this.relatedListingId,
    this.relatedListingTitle,
    this.attachments = const [],
    required this.status,
    this.adminNotes,
    required this.createdAt,
    required this.updatedAt,
  });

  factory SupportTicketEntity.fromJson(Map<String, dynamic> json) {
    final listing = json['relatedListing'] as Map<String, dynamic>?;
    final rawAttachments = json['attachments'];
    final attachmentsList = rawAttachments is List
        ? rawAttachments.map((e) => e.toString()).toList()
        : const <String>[];
    return SupportTicketEntity(
      id: json['id']?.toString() ?? '',
      subject: json['subject']?.toString() ?? '',
      description: json['description']?.toString() ?? '',
      category: json['category']?.toString() ?? 'general',
      relatedListingId: json['relatedListingId']?.toString(),
      relatedListingTitle: listing?['title']?.toString(),
      attachments: attachmentsList,
      status: json['status']?.toString() ?? 'OPEN',
      adminNotes: json['adminNotes']?.toString(),
      createdAt:
          DateTime.tryParse(json['createdAt']?.toString() ?? '') ??
          DateTime.now(),
      updatedAt:
          DateTime.tryParse(json['updatedAt']?.toString() ?? '') ??
          DateTime.now(),
    );
  }
}

class LegalDocumentEntity {
  final String type;
  final String slug;
  final String version;
  final DateTime? updatedAt;
  final bool isOfficialContent;
  final bool requiresLegalApproval;
  final String titleAr;
  final String titleEn;
  final String? bodyAr;
  final String? bodyEn;
  final String? noticeAr;
  final String? noticeEn;

  const LegalDocumentEntity({
    required this.type,
    required this.slug,
    required this.version,
    this.updatedAt,
    required this.isOfficialContent,
    required this.requiresLegalApproval,
    required this.titleAr,
    required this.titleEn,
    this.bodyAr,
    this.bodyEn,
    this.noticeAr,
    this.noticeEn,
  });

  factory LegalDocumentEntity.fromJson(Map<String, dynamic> json) {
    return LegalDocumentEntity(
      type: json['type']?.toString() ?? 'terms',
      slug: json['slug']?.toString() ?? '',
      version: json['version']?.toString() ?? '1.0',
      updatedAt: json['updatedAt'] != null
          ? DateTime.tryParse(json['updatedAt'].toString())
          : null,
      isOfficialContent: json['isOfficialContent'] == true,
      requiresLegalApproval: json['requiresLegalApproval'] == true,
      titleAr: json['titleAr']?.toString() ?? '',
      titleEn: json['titleEn']?.toString() ?? '',
      bodyAr: json['bodyAr']?.toString(),
      bodyEn: json['bodyEn']?.toString(),
      noticeAr: json['noticeAr']?.toString(),
      noticeEn: json['noticeEn']?.toString(),
    );
  }
}
