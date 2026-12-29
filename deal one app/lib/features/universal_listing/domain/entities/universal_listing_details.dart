import 'package:market_space/features/universal_listing/domain/entities/ule_attribute_data_type.dart';

class UleSectionDescriptor {
  final String slug;
  final String nameAr;
  final String nameEn;
  final String themeVariant;
  final List<String> defaultComponents;
  final bool supportsQuantity;
  final bool supportsDelivery;
  final bool supportsLocationMap;

  const UleSectionDescriptor({
    required this.slug,
    required this.nameAr,
    required this.nameEn,
    required this.themeVariant,
    required this.defaultComponents,
    required this.supportsQuantity,
    required this.supportsDelivery,
    required this.supportsLocationMap,
  });
}

class UleTemplateSectionSlot {
  final String componentKey;
  final int sortOrder;
  final bool visible;

  const UleTemplateSectionSlot({
    required this.componentKey,
    required this.sortOrder,
    required this.visible,
  });
}

class UlePageTemplateSnapshot {
  final String? templateId;
  final String? versionId;
  final int versionNumber;
  final List<UleTemplateSectionSlot> sections;

  const UlePageTemplateSnapshot({
    this.templateId,
    this.versionId,
    required this.versionNumber,
    required this.sections,
  });
}

class UleBasicInfo {
  final String title;
  final String description;
  final String listingKind;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final int viewsCount;
  final bool isPinned;

  const UleBasicInfo({
    required this.title,
    required this.description,
    required this.listingKind,
    this.createdAt,
    this.updatedAt,
    required this.viewsCount,
    required this.isPinned,
  });
}

class UleCategoryInfo {
  final String id;
  final String slug;
  final String nameAr;
  final String nameEn;

  const UleCategoryInfo({
    required this.id,
    required this.slug,
    required this.nameAr,
    required this.nameEn,
  });
}

class UlePricingInfo {
  final double amount;
  final String currency;
  final bool negotiable;
  final bool installmentAvailable;

  const UlePricingInfo({
    required this.amount,
    required this.currency,
    required this.negotiable,
    required this.installmentAvailable,
  });
}

class UleAvailabilityInfo {
  final String status;
  final int? availableQuantity;
  final DateTime? expiresAt;

  const UleAvailabilityInfo({
    required this.status,
    this.availableQuantity,
    this.expiresAt,
  });
}

class UleLocationInfo {
  final String? country;
  final String? governorateName;
  final String? cityName;
  final String? districtName;
  final double? latitude;
  final double? longitude;

  const UleLocationInfo({
    this.country,
    this.governorateName,
    this.cityName,
    this.districtName,
    this.latitude,
    this.longitude,
  });

  String get formattedLabel {
    final parts = [districtName, cityName, governorateName]
        .where((p) => p != null && p.trim().isNotEmpty)
        .map((p) => p!.trim())
        .toList();
    return parts.join('، ');
  }
}

class UleMediaItem {
  final String id;
  final String mediaType;
  final String publicUrl;
  final String? thumbnailUrl;
  final int sortOrder;
  final bool isPrimary;

  const UleMediaItem({
    required this.id,
    required this.mediaType,
    required this.publicUrl,
    this.thumbnailUrl,
    required this.sortOrder,
    required this.isPrimary,
  });

  bool get isVideo => mediaType.toLowerCase() == 'video';
}

class UleDynamicAttributeItem {
  final String key;
  final String labelAr;
  final String labelEn;
  final UleAttributeDataType dataType;
  final String? unit;
  final dynamic value;

  const UleDynamicAttributeItem({
    required this.key,
    required this.labelAr,
    required this.labelEn,
    required this.dataType,
    this.unit,
    required this.value,
  });
}

class UleDynamicAttributeGroup {
  final String groupId;
  final String code;
  final String nameAr;
  final String nameEn;
  final int sortOrder;
  final List<UleDynamicAttributeItem> items;

  const UleDynamicAttributeGroup({
    required this.groupId,
    required this.code,
    required this.nameAr,
    required this.nameEn,
    required this.sortOrder,
    required this.items,
  });
}

class UleDynamicAttributes {
  final List<UleDynamicAttributeGroup> groups;
  final List<UleDynamicAttributeItem> ungrouped;

  const UleDynamicAttributes({
    required this.groups,
    required this.ungrouped,
  });

  bool get isEmpty => groups.isEmpty && ungrouped.isEmpty;
}

class UleSellerSummary {
  final String accountId;
  final String displayName;
  final String accountType;
  final String? avatarUrl;
  final bool isVerified;

  const UleSellerSummary({
    required this.accountId,
    required this.displayName,
    required this.accountType,
    this.avatarUrl,
    required this.isVerified,
  });
}

class UleDeliveryInfo {
  final bool supported;
  final bool deliveryAvailable;
  final bool installationAvailable;
  final String? returnPolicy;

  const UleDeliveryInfo({
    required this.supported,
    required this.deliveryAvailable,
    required this.installationAvailable,
    this.returnPolicy,
  });
}

class UleReviewItem {
  final String id;
  final int rating;
  final String? comment;
  final String? sellerReply;
  final DateTime? createdAt;

  const UleReviewItem({
    required this.id,
    required this.rating,
    this.comment,
    this.sellerReply,
    this.createdAt,
  });
}

class UleReviewsSummary {
  final double averageRating;
  final int totalCount;
  final List<UleReviewItem> recent;

  const UleReviewsSummary({
    required this.averageRating,
    required this.totalCount,
    required this.recent,
  });
}

class UleRelatedListingItem {
  final String id;
  final String title;
  final double price;
  final String currency;
  final String listingKind;
  final String? cityName;
  final String? governorateName;
  final String? thumbnailUrl;

  const UleRelatedListingItem({
    required this.id,
    required this.title,
    required this.price,
    required this.currency,
    required this.listingKind,
    this.cityName,
    this.governorateName,
    this.thumbnailUrl,
  });
}

class UleEvaluatedAction {
  final UleActionType actionType;
  final bool allowed;
  final bool enabled;
  final String? reasonCode;
  final String labelAr;
  final String labelEn;
  final bool requiresAuth;
  final String? workflowCode;
  final int priority;

  const UleEvaluatedAction({
    required this.actionType,
    required this.allowed,
    required this.enabled,
    this.reasonCode,
    required this.labelAr,
    required this.labelEn,
    required this.requiresAuth,
    this.workflowCode,
    required this.priority,
  });
}

class UleViewerState {
  final bool isAuthenticated;
  final bool isOwner;
  final bool isFavorite;

  const UleViewerState({
    required this.isAuthenticated,
    required this.isOwner,
    required this.isFavorite,
  });
}

class UleActionExecutionResult {
  final String transactionId;
  final String transactionType;
  final String currentStatus;
  final String sectionSlug;
  final UleActionType actionType;
  final double authoritativeUnitPrice;
  final int quantity;
  final double totalAmount;
  final String currency;
  final bool idempotentReplay;

  const UleActionExecutionResult({
    required this.transactionId,
    required this.transactionType,
    required this.currentStatus,
    required this.sectionSlug,
    required this.actionType,
    required this.authoritativeUnitPrice,
    required this.quantity,
    required this.totalAmount,
    required this.currency,
    required this.idempotentReplay,
  });
}

class UniversalListingDetails {
  final String id;
  final String sectionSlug;
  final UleSectionDescriptor section;
  final UlePageTemplateSnapshot template;
  final UleBasicInfo basicInfo;
  final UleCategoryInfo category;
  final UlePricingInfo pricing;
  final UleAvailabilityInfo availability;
  final UleLocationInfo location;
  final List<UleMediaItem> media;
  final UleDynamicAttributes dynamicAttributes;
  final UleSellerSummary seller;
  final UleDeliveryInfo delivery;
  final UleReviewsSummary reviews;
  final List<UleRelatedListingItem> relatedListings;
  final List<UleEvaluatedAction> actions;
  final UleViewerState viewerState;

  const UniversalListingDetails({
    required this.id,
    required this.sectionSlug,
    required this.section,
    required this.template,
    required this.basicInfo,
    required this.category,
    required this.pricing,
    required this.availability,
    required this.location,
    required this.media,
    required this.dynamicAttributes,
    required this.seller,
    required this.delivery,
    required this.reviews,
    required this.relatedListings,
    required this.actions,
    required this.viewerState,
  });
}
