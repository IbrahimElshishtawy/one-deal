class BusinessProfileEntity {
  final String id;
  final String accountId;
  final String businessName;
  final String businessType; // individual | company
  final String? description;
  final String? logoUrl;
  final String? coverImageUrl;
  final String? contactPhone;
  final String? contactEmail;
  final String country;
  final String? city;
  final String? district;
  final String? address;
  final double? latitude;
  final double? longitude;
  final Map<String, dynamic> workingHours;
  final Map<String, String> socialLinks;
  final String? websiteUrl;
  final Map<String, Map<String, dynamic>> categorySettings;
  final List<String> approvedCategories;
  final String verificationStatus;
  final bool requiresReverificationReview;

  const BusinessProfileEntity({
    required this.id,
    required this.accountId,
    required this.businessName,
    this.businessType = 'individual',
    this.description,
    this.logoUrl,
    this.coverImageUrl,
    this.contactPhone,
    this.contactEmail,
    this.country = 'Egypt',
    this.city,
    this.district,
    this.address,
    this.latitude,
    this.longitude,
    this.workingHours = const {},
    this.socialLinks = const {},
    this.websiteUrl,
    this.categorySettings = const {},
    this.approvedCategories = const [],
    this.verificationStatus = 'APPROVED',
    this.requiresReverificationReview = false,
  });

  factory BusinessProfileEntity.fromJson(Map<String, dynamic> json) {
    final rawSocial = json['socialLinks'] is Map
        ? (json['socialLinks'] as Map)
            .map((k, v) => MapEntry(k.toString(), v?.toString() ?? ''))
        : <String, String>{};
    final rawCatSettings = <String, Map<String, dynamic>>{};
    if (json['categorySettings'] is Map) {
      for (final entry in (json['categorySettings'] as Map).entries) {
        if (entry.value is Map) {
          rawCatSettings[entry.key.toString()] =
              Map<String, dynamic>.from(entry.value as Map);
        }
      }
    }
    final rawApproved = json['approvedCategories'] is List
        ? (json['approvedCategories'] as List).map((e) => e.toString()).toList()
        : const <String>[];

    return BusinessProfileEntity(
      id: json['id']?.toString() ?? '',
      accountId: json['accountId']?.toString() ?? '',
      businessName: json['businessName']?.toString() ?? '',
      businessType: json['businessType']?.toString() ?? 'individual',
      description: json['description']?.toString(),
      logoUrl: json['logoUrl']?.toString(),
      coverImageUrl: json['coverImageUrl']?.toString(),
      contactPhone: json['contactPhone']?.toString(),
      contactEmail: json['contactEmail']?.toString(),
      country: json['country']?.toString() ?? 'Egypt',
      city: json['city']?.toString(),
      district: json['district']?.toString(),
      address: json['address']?.toString(),
      latitude: (json['latitude'] is num)
          ? (json['latitude'] as num).toDouble()
          : null,
      longitude: (json['longitude'] is num)
          ? (json['longitude'] as num).toDouble()
          : null,
      workingHours: json['workingHours'] is Map
          ? Map<String, dynamic>.from(json['workingHours'] as Map)
          : const {},
      socialLinks: rawSocial,
      websiteUrl: json['websiteUrl']?.toString(),
      categorySettings: rawCatSettings,
      approvedCategories: rawApproved,
      verificationStatus: json['verificationStatus']?.toString() ?? 'APPROVED',
      requiresReverificationReview:
          json['requiresReverificationReview'] == true,
    );
  }
}

class NotificationPreferencesEntity {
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
  final bool securityAlerts; // Always true (enforced server-side)
  final bool systemAnnouncements;

  const NotificationPreferencesEntity({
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
    this.securityAlerts = true,
    this.systemAnnouncements = true,
  });

  factory NotificationPreferencesEntity.fromJson(Map<String, dynamic> json) {
    bool b(String k, [bool fallback = true]) =>
        json[k] is bool ? json[k] as bool : fallback;
    return NotificationPreferencesEntity(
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
      securityAlerts: true,
      systemAnnouncements: b('systemAnnouncements'),
    );
  }

  Map<String, dynamic> toUpdateJson() => {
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
        'systemAnnouncements': systemAnnouncements,
      };

  NotificationPreferencesEntity copyWith({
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
    bool? systemAnnouncements,
  }) {
    return NotificationPreferencesEntity(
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
      securityAlerts: true,
      systemAnnouncements: systemAnnouncements ?? this.systemAnnouncements,
    );
  }
}

class CommunicationSettingsEntity {
  final bool allowMessages;
  final bool showPhone;
  final bool showContactOnListings;
  final bool showEmail;
  final String? autoWelcomeMessage;
  final List<String> quickReplies;
  final String accountVisibility; // public | limited
  final String businessProfileVisibility; // public | hidden
  final String contactVisibility; // all | verified_only | hidden

  const CommunicationSettingsEntity({
    this.allowMessages = true,
    this.showPhone = true,
    this.showContactOnListings = true,
    this.showEmail = false,
    this.autoWelcomeMessage,
    this.quickReplies = const [],
    this.accountVisibility = 'public',
    this.businessProfileVisibility = 'public',
    this.contactVisibility = 'all',
  });

  factory CommunicationSettingsEntity.fromJson(Map<String, dynamic> json) {
    bool b(String k, [bool fallback = true]) =>
        json[k] is bool ? json[k] as bool : fallback;
    final rawReplies = json['quickReplies'] is List
        ? (json['quickReplies'] as List)
            .map((e) => e.toString())
            .where((e) => e.trim().isNotEmpty)
            .toList()
        : const <String>[];
    return CommunicationSettingsEntity(
      allowMessages: b('allowMessages', true),
      showPhone: b('showPhone', true),
      showContactOnListings: b('showContactOnListings', true),
      showEmail: b('showEmail', false),
      autoWelcomeMessage: json['autoWelcomeMessage']?.toString(),
      quickReplies: rawReplies,
      accountVisibility: json['accountVisibility']?.toString() ?? 'public',
      businessProfileVisibility:
          json['businessProfileVisibility']?.toString() ?? 'public',
      contactVisibility: json['contactVisibility']?.toString() ?? 'all',
    );
  }

  Map<String, dynamic> toUpdateJson() => {
        'allowMessages': allowMessages,
        'showPhone': showPhone,
        'showContactOnListings': showContactOnListings,
        'showEmail': showEmail,
        'autoWelcomeMessage': autoWelcomeMessage ?? '',
        'quickReplies': quickReplies,
        'accountVisibility': accountVisibility,
        'businessProfileVisibility': businessProfileVisibility,
        'contactVisibility': contactVisibility,
      };

  CommunicationSettingsEntity copyWith({
    bool? allowMessages,
    bool? showPhone,
    bool? showContactOnListings,
    bool? showEmail,
    String? autoWelcomeMessage,
    List<String>? quickReplies,
    String? accountVisibility,
    String? businessProfileVisibility,
    String? contactVisibility,
  }) {
    return CommunicationSettingsEntity(
      allowMessages: allowMessages ?? this.allowMessages,
      showPhone: showPhone ?? this.showPhone,
      showContactOnListings:
          showContactOnListings ?? this.showContactOnListings,
      showEmail: showEmail ?? this.showEmail,
      autoWelcomeMessage: autoWelcomeMessage ?? this.autoWelcomeMessage,
      quickReplies: quickReplies ?? this.quickReplies,
      accountVisibility: accountVisibility ?? this.accountVisibility,
      businessProfileVisibility:
          businessProfileVisibility ?? this.businessProfileVisibility,
      contactVisibility: contactVisibility ?? this.contactVisibility,
    );
  }
}

class ActiveSessionEntity {
  final String id;
  final String? userAgent;
  final String ipAddress;
  final DateTime? createdAt;
  final DateTime? lastUsedAt;
  final DateTime? expiresAt;
  final bool isCurrent;

  const ActiveSessionEntity({
    required this.id,
    this.userAgent,
    required this.ipAddress,
    this.createdAt,
    this.lastUsedAt,
    this.expiresAt,
    this.isCurrent = false,
  });

  factory ActiveSessionEntity.fromJson(Map<String, dynamic> json) {
    return ActiveSessionEntity(
      id: json['id']?.toString() ?? '',
      userAgent: json['userAgent']?.toString(),
      ipAddress: json['ipAddress']?.toString() ?? '',
      createdAt: DateTime.tryParse(json['createdAt']?.toString() ?? ''),
      lastUsedAt: DateTime.tryParse(json['lastUsedAt']?.toString() ?? ''),
      expiresAt: DateTime.tryParse(json['expiresAt']?.toString() ?? ''),
      isCurrent: json['isCurrent'] == true,
    );
  }
}

class AccountClosureStatusEntity {
  final bool hasPendingRequest;
  final String? requestId;
  final String? reason;
  final DateTime? scheduledDeletionAt;
  final int coolingOffDays;

  const AccountClosureStatusEntity({
    this.hasPendingRequest = false,
    this.requestId,
    this.reason,
    this.scheduledDeletionAt,
    this.coolingOffDays = 14,
  });

  factory AccountClosureStatusEntity.fromJson(Map<String, dynamic> json) {
    final req = json['request'] is Map
        ? Map<String, dynamic>.from(json['request'] as Map)
        : null;
    return AccountClosureStatusEntity(
      hasPendingRequest: json['hasPendingRequest'] == true,
      requestId: req?['id']?.toString(),
      reason: req?['reason']?.toString(),
      scheduledDeletionAt:
          DateTime.tryParse(req?['scheduledDeletionAt']?.toString() ?? ''),
      coolingOffDays: (json['coolingOffDays'] is num)
          ? (json['coolingOffDays'] as num).toInt()
          : 14,
    );
  }
}
