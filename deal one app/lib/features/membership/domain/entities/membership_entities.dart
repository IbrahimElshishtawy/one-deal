enum SectionMembershipStatus {
  notApplied,
  draft,
  pending,
  underReview,
  needsMoreInformation,
  approved,
  rejected,
  suspended,
  expired;

  static SectionMembershipStatus fromApi(String? raw) {
    switch ((raw ?? '').toUpperCase().trim()) {
      case 'DRAFT':
        return SectionMembershipStatus.draft;
      case 'PENDING':
        return SectionMembershipStatus.pending;
      case 'UNDER_REVIEW':
        return SectionMembershipStatus.underReview;
      case 'NEEDS_MORE_INFORMATION':
        return SectionMembershipStatus.needsMoreInformation;
      case 'APPROVED':
        return SectionMembershipStatus.approved;
      case 'REJECTED':
        return SectionMembershipStatus.rejected;
      case 'SUSPENDED':
        return SectionMembershipStatus.suspended;
      case 'EXPIRED':
        return SectionMembershipStatus.expired;
      default:
        return SectionMembershipStatus.notApplied;
    }
  }

  String label(bool isArabic) {
    switch (this) {
      case SectionMembershipStatus.notApplied:
        return isArabic ? 'غير مشترك' : 'Not Applied';
      case SectionMembershipStatus.draft:
        return isArabic ? 'مسودة طلب' : 'Draft';
      case SectionMembershipStatus.pending:
        return isArabic ? 'قيد الانتظار' : 'Pending Review';
      case SectionMembershipStatus.underReview:
        return isArabic ? 'قيد المراجعة' : 'Under Review';
      case SectionMembershipStatus.needsMoreInformation:
        return isArabic ? 'مطلوب معلومات إضافية' : 'More Info Needed';
      case SectionMembershipStatus.approved:
        return isArabic ? 'عضوية مفعّلة' : 'Approved';
      case SectionMembershipStatus.rejected:
        return isArabic ? 'مرفوض' : 'Rejected';
      case SectionMembershipStatus.suspended:
        return isArabic ? 'موقوف مؤقتاً' : 'Suspended';
      case SectionMembershipStatus.expired:
        return isArabic ? 'منتهي الصلاحية' : 'Expired';
    }
  }
}

class OnboardingFieldOption {
  final String value;
  final String labelAr;
  final String labelEn;

  const OnboardingFieldOption({
    required this.value,
    required this.labelAr,
    required this.labelEn,
  });

  factory OnboardingFieldOption.fromJson(Map<String, dynamic> json) {
    return OnboardingFieldOption(
      value: (json['value'] ?? '').toString(),
      labelAr: (json['labelAr'] ?? json['label_ar'] ?? '').toString(),
      labelEn: (json['labelEn'] ?? json['label_en'] ?? '').toString(),
    );
  }
}

class OnboardingFieldConfig {
  final String key;
  final String labelAr;
  final String labelEn;
  final String type;
  final bool required;
  final String? placeholderAr;
  final String? placeholderEn;
  final int? minLength;
  final int? maxLength;
  final List<OnboardingFieldOption> options;

  const OnboardingFieldConfig({
    required this.key,
    required this.labelAr,
    required this.labelEn,
    required this.type,
    required this.required,
    this.placeholderAr,
    this.placeholderEn,
    this.minLength,
    this.maxLength,
    this.options = const [],
  });

  String label(bool isArabic) => isArabic ? labelAr : labelEn;

  factory OnboardingFieldConfig.fromJson(Map<String, dynamic> json) {
    return OnboardingFieldConfig(
      key: (json['key'] ?? '').toString(),
      labelAr: (json['labelAr'] ?? '').toString(),
      labelEn: (json['labelEn'] ?? '').toString(),
      type: (json['type'] ?? 'text').toString(),
      required: json['required'] == true,
      placeholderAr: json['placeholderAr']?.toString(),
      placeholderEn: json['placeholderEn']?.toString(),
      minLength: json['minLength'] is num ? (json['minLength'] as num).toInt() : null,
      maxLength: json['maxLength'] is num ? (json['maxLength'] as num).toInt() : null,
      options: (json['options'] as List? ?? const [])
          .whereType<Map>()
          .map((e) => OnboardingFieldOption.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
    );
  }
}

class DocumentRequirementConfig {
  final String documentType;
  final String labelAr;
  final String labelEn;
  final String? descriptionAr;
  final String? descriptionEn;
  final bool required;
  final List<String> acceptedMimeTypes;
  final int maxFileSizeBytes;

  const DocumentRequirementConfig({
    required this.documentType,
    required this.labelAr,
    required this.labelEn,
    this.descriptionAr,
    this.descriptionEn,
    required this.required,
    this.acceptedMimeTypes = const ['image/jpeg', 'image/png', 'application/pdf'],
    this.maxFileSizeBytes = 10485760,
  });

  String label(bool isArabic) => isArabic ? labelAr : labelEn;

  factory DocumentRequirementConfig.fromJson(Map<String, dynamic> json) {
    return DocumentRequirementConfig(
      documentType: (json['documentType'] ?? '').toString(),
      labelAr: (json['labelAr'] ?? '').toString(),
      labelEn: (json['labelEn'] ?? '').toString(),
      descriptionAr: json['descriptionAr']?.toString(),
      descriptionEn: json['descriptionEn']?.toString(),
      required: json['required'] == true,
      acceptedMimeTypes: (json['acceptedMimeTypes'] as List? ?? const [])
          .map((e) => e.toString())
          .toList(),
      maxFileSizeBytes: json['maxFileSizeBytes'] is num
          ? (json['maxFileSizeBytes'] as num).toInt()
          : 10485760,
    );
  }
}

class BusinessActivityTypeEntity {
  final String id;
  final String slug;
  final String nameAr;
  final String nameEn;
  final String? descriptionAr;
  final String? descriptionEn;
  final bool requiresCommercialRegister;
  final bool requiresTaxId;
  final bool requiresNationalId;
  final bool requiresProfessionalLicense;
  final List<String> allowedListingKinds;
  final List<String> dashboardTools;
  final List<OnboardingFieldConfig> fields;
  final List<DocumentRequirementConfig> documents;
  final List<String> permissions;

  const BusinessActivityTypeEntity({
    required this.id,
    required this.slug,
    required this.nameAr,
    required this.nameEn,
    this.descriptionAr,
    this.descriptionEn,
    this.requiresCommercialRegister = false,
    this.requiresTaxId = false,
    this.requiresNationalId = true,
    this.requiresProfessionalLicense = false,
    this.allowedListingKinds = const [],
    this.dashboardTools = const [],
    this.fields = const [],
    this.documents = const [],
    this.permissions = const [],
  });

  String name(bool isArabic) => isArabic ? nameAr : nameEn;
  String? description(bool isArabic) => isArabic ? descriptionAr : descriptionEn;

  factory BusinessActivityTypeEntity.fromJson(Map<String, dynamic> json) {
    return BusinessActivityTypeEntity(
      id: (json['id'] ?? '').toString(),
      slug: (json['slug'] ?? '').toString(),
      nameAr: (json['nameAr'] ?? json['name_ar'] ?? '').toString(),
      nameEn: (json['nameEn'] ?? json['name_en'] ?? '').toString(),
      descriptionAr: json['descriptionAr']?.toString(),
      descriptionEn: json['descriptionEn']?.toString(),
      requiresCommercialRegister: json['requiresCommercialRegister'] == true,
      requiresTaxId: json['requiresTaxId'] == true,
      requiresNationalId: json['requiresNationalId'] != false,
      requiresProfessionalLicense: json['requiresProfessionalLicense'] == true,
      allowedListingKinds: (json['allowedListingKinds'] as List? ?? const [])
          .map((e) => e.toString())
          .toList(),
      dashboardTools: (json['dashboardTools'] as List? ?? const [])
          .map((e) => e.toString())
          .toList(),
      fields: (json['fields'] as List? ?? const [])
          .whereType<Map>()
          .map((e) => OnboardingFieldConfig.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
      documents: (json['documents'] as List? ?? const [])
          .whereType<Map>()
          .map(
            (e) =>
                DocumentRequirementConfig.fromJson(Map<String, dynamic>.from(e)),
          )
          .toList(),
      permissions: (json['permissions'] as List? ?? const [])
          .map((e) => e.toString())
          .toList(),
    );
  }
}

class MarketplaceSectionEntity {
  final String id;
  final String slug;
  final String nameAr;
  final String nameEn;
  final String? descriptionAr;
  final String? descriptionEn;
  final String joinCtaAr;
  final String joinCtaEn;
  final bool onboardingEnabled;

  const MarketplaceSectionEntity({
    required this.id,
    required this.slug,
    required this.nameAr,
    required this.nameEn,
    this.descriptionAr,
    this.descriptionEn,
    required this.joinCtaAr,
    required this.joinCtaEn,
    this.onboardingEnabled = true,
  });

  String name(bool isArabic) => isArabic ? nameAr : nameEn;
  String joinCta(bool isArabic) => isArabic ? joinCtaAr : joinCtaEn;

  factory MarketplaceSectionEntity.fromJson(Map<String, dynamic> json) {
    return MarketplaceSectionEntity(
      id: (json['id'] ?? '').toString(),
      slug: (json['slug'] ?? '').toString(),
      nameAr: (json['nameAr'] ?? json['name_ar'] ?? '').toString(),
      nameEn: (json['nameEn'] ?? json['name_en'] ?? '').toString(),
      descriptionAr: json['descriptionAr']?.toString(),
      descriptionEn: json['descriptionEn']?.toString(),
      joinCtaAr: (json['joinCtaAr'] ?? 'قدّم طلب للانضمام').toString(),
      joinCtaEn: (json['joinCtaEn'] ?? 'Apply to join').toString(),
      onboardingEnabled: json['onboardingEnabled'] != false,
    );
  }
}

class SectionOnboardingConfigEntity {
  final MarketplaceSectionEntity section;
  final List<BusinessActivityTypeEntity> activityTypes;

  const SectionOnboardingConfigEntity({
    required this.section,
    required this.activityTypes,
  });

  factory SectionOnboardingConfigEntity.fromJson(Map<String, dynamic> json) {
    final secMap = json['section'] is Map
        ? Map<String, dynamic>.from(json['section'] as Map)
        : <String, dynamic>{};
    return SectionOnboardingConfigEntity(
      section: MarketplaceSectionEntity.fromJson(secMap),
      activityTypes: (json['activityTypes'] as List? ?? const [])
          .whereType<Map>()
          .map(
            (e) => BusinessActivityTypeEntity.fromJson(
              Map<String, dynamic>.from(e),
            ),
          )
          .toList(),
    );
  }
}

class MembershipDocumentEntity {
  final String id;
  final String documentType;
  final String originalFileName;
  final String mimeType;
  final String fileUrl;
  final String status;

  const MembershipDocumentEntity({
    required this.id,
    required this.documentType,
    required this.originalFileName,
    required this.mimeType,
    required this.fileUrl,
    required this.status,
  });

  factory MembershipDocumentEntity.fromJson(Map<String, dynamic> json) {
    return MembershipDocumentEntity(
      id: (json['id'] ?? '').toString(),
      documentType: (json['documentType'] ?? '').toString(),
      originalFileName: (json['originalFileName'] ?? '').toString(),
      mimeType: (json['mimeType'] ?? '').toString(),
      fileUrl: (json['fileUrl'] ?? '').toString(),
      status: (json['status'] ?? 'UPLOADED').toString(),
    );
  }
}

class MembershipApplicationEntity {
  final String id;
  final String sectionId;
  final String activityTypeId;
  final SectionMembershipStatus status;
  final Map<String, dynamic> applicationData;
  final List<String> requestedInfoFields;
  final String? requestedInfoMessage;
  final String? rejectionReason;
  final DateTime? submittedAt;
  final DateTime? reviewedAt;
  final List<MembershipDocumentEntity> documents;

  const MembershipApplicationEntity({
    required this.id,
    required this.sectionId,
    required this.activityTypeId,
    required this.status,
    this.applicationData = const {},
    this.requestedInfoFields = const [],
    this.requestedInfoMessage,
    this.rejectionReason,
    this.submittedAt,
    this.reviewedAt,
    this.documents = const [],
  });

  factory MembershipApplicationEntity.fromJson(Map<String, dynamic> json) {
    return MembershipApplicationEntity(
      id: (json['id'] ?? '').toString(),
      sectionId: (json['sectionId'] ?? '').toString(),
      activityTypeId: (json['activityTypeId'] ?? '').toString(),
      status: SectionMembershipStatus.fromApi(json['status']?.toString()),
      applicationData: json['applicationData'] is Map
          ? Map<String, dynamic>.from(json['applicationData'] as Map)
          : const {},
      requestedInfoFields: (json['requestedInfoFields'] as List? ?? const [])
          .map((e) => e.toString())
          .toList(),
      requestedInfoMessage: json['requestedInfoMessage']?.toString(),
      rejectionReason: json['rejectionReason']?.toString(),
      submittedAt: json['submittedAt'] != null
          ? DateTime.tryParse(json['submittedAt'].toString())
          : null,
      reviewedAt: json['reviewedAt'] != null
          ? DateTime.tryParse(json['reviewedAt'].toString())
          : null,
      documents: (json['documents'] as List? ?? const [])
          .whereType<Map>()
          .map(
            (e) =>
                MembershipDocumentEntity.fromJson(Map<String, dynamic>.from(e)),
          )
          .toList(),
    );
  }
}

class SectionMembershipItemEntity {
  final MarketplaceSectionEntity section;
  final SectionMembershipStatus status;
  final bool isApproved;
  final String? activityNameAr;
  final String? activityNameEn;
  final String? activitySlug;
  final String? suspensionReason;
  final MembershipApplicationEntity? latestApplication;
  final List<String> permissions;
  final List<String> dashboardTools;

  const SectionMembershipItemEntity({
    required this.section,
    required this.status,
    required this.isApproved,
    this.activityNameAr,
    this.activityNameEn,
    this.activitySlug,
    this.suspensionReason,
    this.latestApplication,
    this.permissions = const [],
    this.dashboardTools = const [],
  });

  String? activityName(bool isArabic) =>
      isArabic ? activityNameAr : activityNameEn;

  bool hasPermission(String code) => isApproved && permissions.contains(code);

  factory SectionMembershipItemEntity.fromJson(Map<String, dynamic> json) {
    final secMap = json['section'] is Map
        ? Map<String, dynamic>.from(json['section'] as Map)
        : <String, dynamic>{};
    final memMap = json['membership'] is Map
        ? Map<String, dynamic>.from(json['membership'] as Map)
        : null;
    final actMap = memMap != null && memMap['activityType'] is Map
        ? Map<String, dynamic>.from(memMap['activityType'] as Map)
        : null;
    final appMap = json['latestApplication'] is Map
        ? Map<String, dynamic>.from(json['latestApplication'] as Map)
        : null;

    return SectionMembershipItemEntity(
      section: MarketplaceSectionEntity.fromJson(secMap),
      status: SectionMembershipStatus.fromApi(json['status']?.toString()),
      isApproved: json['isApproved'] == true,
      activityNameAr: actMap?['nameAr']?.toString(),
      activityNameEn: actMap?['nameEn']?.toString(),
      activitySlug: actMap?['slug']?.toString(),
      suspensionReason: memMap?['suspensionReason']?.toString(),
      latestApplication:
          appMap != null ? MembershipApplicationEntity.fromJson(appMap) : null,
      permissions: (json['permissions'] as List? ?? const [])
          .map((e) => e.toString())
          .toList(),
      dashboardTools: (json['dashboardTools'] as List? ?? const [])
          .map((e) => e.toString())
          .toList(),
    );
  }
}

class MySectionMembershipsSnapshot {
  final List<SectionMembershipItemEntity> items;
  final List<String> approvedSections;

  const MySectionMembershipsSnapshot({
    this.items = const [],
    this.approvedSections = const [],
  });

  SectionMembershipItemEntity? bySlug(String slug) {
    final clean = slug.trim().toLowerCase();
    for (final item in items) {
      if (item.section.slug == clean) return item;
    }
    return null;
  }

  bool isApprovedIn(String slug) => approvedSections.contains(slug.trim().toLowerCase());

  factory MySectionMembershipsSnapshot.fromJson(Map<String, dynamic> json) {
    return MySectionMembershipsSnapshot(
      items: (json['items'] as List? ?? const [])
          .whereType<Map>()
          .map(
            (e) => SectionMembershipItemEntity.fromJson(
              Map<String, dynamic>.from(e),
            ),
          )
          .toList(),
      approvedSections: (json['approvedSections'] as List? ?? const [])
          .map((e) => e.toString())
          .toList(),
    );
  }
}
