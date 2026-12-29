import 'package:market_space/features/universal_listing/domain/entities/ule_attribute_data_type.dart';
import 'package:market_space/features/universal_listing/domain/entities/universal_listing_details.dart';

class UniversalListingDetailsParser {
  const UniversalListingDetailsParser._();

  static Map<String, dynamic> unwrapObject(dynamic raw) {
    if (raw is Map) {
      final map = Map<String, dynamic>.from(raw);
      if (map['data'] is Map) {
        return Map<String, dynamic>.from(map['data'] as Map);
      }
      return map;
    }
    return const <String, dynamic>{};
  }

  static List<dynamic> unwrapList(dynamic raw) {
    if (raw is List) return raw;
    if (raw is Map) {
      if (raw['data'] is List) return raw['data'] as List;
      if (raw['items'] is List) return raw['items'] as List;
      if (raw['data'] is Map && (raw['data'] as Map)['items'] is List) {
        return (raw['data'] as Map)['items'] as List;
      }
    }
    return const [];
  }

  static UleSectionDescriptor parseSection(Map<String, dynamic> json) {
    return UleSectionDescriptor(
      slug: (json['slug'] ?? '').toString(),
      nameAr: (json['nameAr'] ?? '').toString(),
      nameEn: (json['nameEn'] ?? '').toString(),
      themeVariant: (json['themeVariant'] ?? 'default_dark').toString(),
      defaultComponents: _asStringList(json['defaultComponents']),
      supportsQuantity: json['supportsQuantity'] == true,
      supportsDelivery: json['supportsDelivery'] == true,
      supportsLocationMap: json['supportsLocationMap'] == true,
    );
  }

  static UniversalListingDetails parseDetails(Map<String, dynamic> json) {
    final sectionMap = _asMap(json['section']);
    final templateMap = _asMap(json['template']);
    final layoutSchema = _asMap(templateMap['layoutSchema']);
    final basicMap = _asMap(json['basicInfo']);
    final categoryMap = _asMap(json['category']);
    final pricingMap = _asMap(json['pricing']);
    final availabilityMap = _asMap(json['availability']);
    final locationMap = _asMap(json['location']);
    final dynamicAttrsMap = _asMap(json['dynamicAttributes']);
    final sellerMap = _asMap(json['seller']);
    final deliveryMap = _asMap(json['delivery']);
    final reviewsMap = _asMap(json['reviews']);
    final viewerMap = _asMap(json['viewerState']);

    return UniversalListingDetails(
      id: (json['id'] ?? '').toString(),
      sectionSlug: (json['sectionSlug'] ?? '').toString(),
      section: parseSection(sectionMap),
      template: UlePageTemplateSnapshot(
        templateId: templateMap['templateId']?.toString(),
        versionId: templateMap['versionId']?.toString(),
        versionNumber: _asInt(templateMap['versionNumber']),
        sections: _asMapList(layoutSchema['sections'])
            .map(
              (s) => UleTemplateSectionSlot(
                componentKey: (s['componentKey'] ?? '').toString(),
                sortOrder: _asInt(s['sortOrder']),
                visible: s['visible'] != false,
              ),
            )
            .toList()
          ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder)),
      ),
      basicInfo: UleBasicInfo(
        title: (basicMap['title'] ?? '').toString(),
        description: (basicMap['description'] ?? '').toString(),
        listingKind: (basicMap['listingKind'] ?? 'product').toString(),
        createdAt: _asDateTime(basicMap['createdAt']),
        updatedAt: _asDateTime(basicMap['updatedAt']),
        viewsCount: _asInt(basicMap['viewsCount']),
        isPinned: basicMap['isPinned'] == true,
      ),
      category: UleCategoryInfo(
        id: (categoryMap['id'] ?? '').toString(),
        slug: (categoryMap['slug'] ?? '').toString(),
        nameAr: (categoryMap['nameAr'] ?? '').toString(),
        nameEn: (categoryMap['nameEn'] ?? '').toString(),
      ),
      pricing: UlePricingInfo(
        amount: _asDouble(pricingMap['amount']),
        currency: (pricingMap['currency'] ?? 'EGP').toString(),
        negotiable: pricingMap['negotiable'] == true,
        installmentAvailable: pricingMap['installmentAvailable'] == true,
      ),
      availability: UleAvailabilityInfo(
        status: (availabilityMap['status'] ?? 'available').toString(),
        availableQuantity: availabilityMap['availableQuantity'] is num
            ? (availabilityMap['availableQuantity'] as num).toInt()
            : null,
        expiresAt: _asDateTime(availabilityMap['expiresAt']),
      ),
      location: UleLocationInfo(
        country: locationMap['country']?.toString(),
        governorateName: locationMap['governorateName']?.toString(),
        cityName: locationMap['cityName']?.toString(),
        districtName: locationMap['districtName']?.toString(),
        latitude: locationMap['latitude'] is num
            ? (locationMap['latitude'] as num).toDouble()
            : null,
        longitude: locationMap['longitude'] is num
            ? (locationMap['longitude'] as num).toDouble()
            : null,
      ),
      media: _asMapList(json['media'])
          .map(
            (m) => UleMediaItem(
              id: (m['id'] ?? '').toString(),
              mediaType: (m['mediaType'] ?? 'image').toString(),
              publicUrl: (m['publicUrl'] ?? '').toString(),
              thumbnailUrl: m['thumbnailUrl']?.toString(),
              sortOrder: _asInt(m['sortOrder']),
              isPrimary: m['isPrimary'] == true,
            ),
          )
          .where((m) => m.publicUrl.isNotEmpty)
          .toList(),
      dynamicAttributes: UleDynamicAttributes(
        groups: _asMapList(dynamicAttrsMap['groups'])
            .map(
              (g) => UleDynamicAttributeGroup(
                groupId: (g['groupId'] ?? '').toString(),
                code: (g['code'] ?? '').toString(),
                nameAr: (g['nameAr'] ?? '').toString(),
                nameEn: (g['nameEn'] ?? '').toString(),
                sortOrder: _asInt(g['sortOrder']),
                items: _asMapList(g['items']).map(_parseAttrItem).toList(),
              ),
            )
            .toList(),
        ungrouped:
            _asMapList(dynamicAttrsMap['ungrouped']).map(_parseAttrItem).toList(),
      ),
      seller: UleSellerSummary(
        accountId: (sellerMap['accountId'] ?? '').toString(),
        displayName: (sellerMap['displayName'] ?? '').toString(),
        accountType: (sellerMap['accountType'] ?? 'individual').toString(),
        avatarUrl: sellerMap['avatarUrl']?.toString(),
        isVerified: sellerMap['isVerified'] == true,
      ),
      delivery: UleDeliveryInfo(
        supported: deliveryMap['supported'] == true,
        deliveryAvailable: deliveryMap['deliveryAvailable'] == true,
        installationAvailable: deliveryMap['installationAvailable'] == true,
        returnPolicy: deliveryMap['returnPolicy']?.toString(),
      ),
      reviews: UleReviewsSummary(
        averageRating: _asDouble(reviewsMap['averageRating']),
        totalCount: _asInt(reviewsMap['totalCount']),
        recent: _asMapList(reviewsMap['recent'])
            .map(
              (r) => UleReviewItem(
                id: (r['id'] ?? '').toString(),
                rating: _asInt(r['rating']),
                comment: r['comment']?.toString(),
                sellerReply: r['sellerReply']?.toString(),
                createdAt: _asDateTime(r['createdAt']),
              ),
            )
            .toList(),
      ),
      relatedListings: _asMapList(json['relatedListings'])
          .map(parseRelatedItem)
          .toList(),
      actions: _asMapList(json['actions']).map(parseAction).toList(),
      viewerState: UleViewerState(
        isAuthenticated: viewerMap['isAuthenticated'] == true,
        isOwner: viewerMap['isOwner'] == true,
        isFavorite: viewerMap['isFavorite'] == true,
      ),
    );
  }

  static UleEvaluatedAction parseAction(Map<String, dynamic> a) {
    return UleEvaluatedAction(
      actionType: UleActionType.fromApi(a['actionType']?.toString()),
      allowed: a['allowed'] == true,
      enabled: a['enabled'] == true,
      reasonCode: a['reasonCode']?.toString(),
      labelAr: (a['labelAr'] ?? '').toString(),
      labelEn: (a['labelEn'] ?? '').toString(),
      requiresAuth: a['requiresAuth'] != false,
      workflowCode: a['workflowCode']?.toString(),
      priority: _asInt(a['priority']),
    );
  }

  static UleRelatedListingItem parseRelatedItem(Map<String, dynamic> item) {
    return UleRelatedListingItem(
      id: (item['id'] ?? '').toString(),
      title: (item['title'] ?? '').toString(),
      price: _asDouble(item['price']),
      currency: (item['currency'] ?? 'EGP').toString(),
      listingKind: (item['listingKind'] ?? 'product').toString(),
      cityName: item['cityName']?.toString(),
      governorateName: item['governorateName']?.toString(),
      thumbnailUrl: item['thumbnailUrl']?.toString(),
    );
  }

  static UleDynamicAttributeItem _parseAttrItem(Map<String, dynamic> item) {
    return UleDynamicAttributeItem(
      key: (item['key'] ?? '').toString(),
      labelAr: (item['labelAr'] ?? '').toString(),
      labelEn: (item['labelEn'] ?? '').toString(),
      dataType: UleAttributeDataType.fromApi(item['dataType']?.toString()),
      unit: item['unit']?.toString(),
      value: item['value'],
    );
  }

  static Map<String, dynamic> _asMap(dynamic raw) {
    if (raw is Map) return Map<String, dynamic>.from(raw);
    return const <String, dynamic>{};
  }

  static List<Map<String, dynamic>> _asMapList(dynamic raw) {
    if (raw is! List) return const [];
    return raw
        .whereType<Map>()
        .map((m) => Map<String, dynamic>.from(m))
        .toList();
  }

  static List<String> _asStringList(dynamic raw) {
    if (raw is! List) return const [];
    return raw.map((e) => e.toString()).toList();
  }

  static int _asInt(dynamic raw) {
    if (raw is num) return raw.toInt();
    return int.tryParse(raw?.toString() ?? '') ?? 0;
  }

  static double _asDouble(dynamic raw) {
    if (raw is num) return raw.toDouble();
    return double.tryParse(raw?.toString() ?? '') ?? 0.0;
  }

  static DateTime? _asDateTime(dynamic raw) {
    if (raw == null) return null;
    return DateTime.tryParse(raw.toString());
  }
}
