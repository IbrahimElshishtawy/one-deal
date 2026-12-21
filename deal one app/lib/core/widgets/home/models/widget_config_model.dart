import 'package:flutter/foundation.dart';

/// Visibility rules controlling when a registered widget renders for a user.
@immutable
class WidgetVisibilityRules {
  final List<String> allowedRoles; // e.g. ['all'], ['buyer'], ['seller']
  final bool showInBuyerMode;
  final bool showInSellerMode;
  final String? minAppVersion;

  const WidgetVisibilityRules({
    this.allowedRoles = const ['all'],
    this.showInBuyerMode = true,
    this.showInSellerMode = true,
    this.minAppVersion,
  });

  factory WidgetVisibilityRules.fromJson(Map<String, dynamic>? json) {
    if (json == null) return const WidgetVisibilityRules();
    final roles = (json['allowedRoles'] as List<dynamic>?)
            ?.map((e) => e.toString().toLowerCase())
            .toList() ??
        const ['all'];
    return WidgetVisibilityRules(
      allowedRoles: roles.isEmpty ? const ['all'] : roles,
      showInBuyerMode: json['showInBuyerMode'] != false,
      showInSellerMode: json['showInSellerMode'] != false,
      minAppVersion: json['minAppVersion']?.toString(),
    );
  }

  Map<String, dynamic> toJson() => {
    'allowedRoles': allowedRoles,
    'showInBuyerMode': showInBuyerMode,
    'showInSellerMode': showInSellerMode,
    if (minAppVersion != null) 'minAppVersion': minAppVersion,
  };

  bool isVisibleFor({
    required bool isSellerMode,
    required bool isApprovedSeller,
  }) {
    if (isSellerMode && !showInSellerMode) return false;
    if (!isSellerMode && !showInBuyerMode) return false;
    if (allowedRoles.contains('all')) return true;
    if (isApprovedSeller && allowedRoles.contains('seller')) return true;
    if (!isSellerMode && allowedRoles.contains('buyer')) return true;
    return false;
  }
}

/// Configuration contract for a single Main/Section Widget managed from Admin.
@immutable
class AppWidgetConfig {
  final String id;
  final String widgetType;
  final String sectionId;
  final String titleAr;
  final String titleEn;
  final int order;
  final bool enabled;
  final int version;
  final Map<String, dynamic> displayConfig;
  final WidgetVisibilityRules visibilityRules;
  final Map<String, dynamic> content;

  const AppWidgetConfig({
    required this.id,
    required this.widgetType,
    required this.sectionId,
    this.titleAr = '',
    this.titleEn = '',
    this.order = 0,
    this.enabled = true,
    this.version = 1,
    this.displayConfig = const {},
    this.visibilityRules = const WidgetVisibilityRules(),
    this.content = const {},
  });

  factory AppWidgetConfig.fromJson(Map<String, dynamic> json) {
    return AppWidgetConfig(
      id: (json['id'] ?? '').toString(),
      widgetType: (json['widgetType'] ?? json['type'] ?? '').toString(),
      sectionId: (json['sectionId'] ?? 'home').toString(),
      titleAr: (json['titleAr'] ?? '').toString(),
      titleEn: (json['titleEn'] ?? '').toString(),
      order: (json['order'] as num?)?.toInt() ?? 0,
      enabled: json['enabled'] != false,
      version: (json['version'] as num?)?.toInt() ?? 1,
      displayConfig: (json['displayConfig'] as Map<String, dynamic>?) ?? const {},
      visibilityRules: WidgetVisibilityRules.fromJson(
        json['visibilityRules'] as Map<String, dynamic>?,
      ),
      content: (json['content'] as Map<String, dynamic>?) ?? const {},
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'widgetType': widgetType,
    'sectionId': sectionId,
    'titleAr': titleAr,
    'titleEn': titleEn,
    'order': order,
    'enabled': enabled,
    'version': version,
    'displayConfig': displayConfig,
    'visibilityRules': visibilityRules.toJson(),
    'content': content,
  };
}
