import 'dart:convert';

class RemoteNavTab {
  final String id;
  final String labelAr;
  final String labelEn;
  final String icon;
  final String route;
  final int order;
  final bool visible;
  final bool enabled;
  final String audience;
  final String? badgeKey;

  const RemoteNavTab({
    required this.id,
    required this.labelAr,
    required this.labelEn,
    required this.icon,
    required this.route,
    required this.order,
    required this.visible,
    required this.enabled,
    required this.audience,
    this.badgeKey,
  });

  factory RemoteNavTab.fromJson(Map<String, dynamic> json) {
    return RemoteNavTab(
      id: (json['id'] ?? '').toString(),
      labelAr: (json['labelAr'] ?? '').toString(),
      labelEn: (json['labelEn'] ?? '').toString(),
      icon: (json['icon'] ?? 'home').toString(),
      route: (json['route'] ?? '/').toString(),
      order: (json['order'] as num?)?.toInt() ?? 0,
      visible: json['visible'] != false,
      enabled: json['enabled'] != false,
      audience: (json['audience'] ?? 'all').toString(),
      badgeKey: json['badgeKey']?.toString(),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'labelAr': labelAr,
    'labelEn': labelEn,
    'icon': icon,
    'route': route,
    'order': order,
    'visible': visible,
    'enabled': enabled,
    'audience': audience,
    'badgeKey': badgeKey,
  };
}

class RemoteLayoutElement {
  final String key;
  final String labelAr;
  final String labelEn;
  final String icon;
  final int order;
  final bool visible;
  final bool enabled;
  final String audience;

  const RemoteLayoutElement({
    required this.key,
    required this.labelAr,
    required this.labelEn,
    required this.icon,
    required this.order,
    required this.visible,
    required this.enabled,
    required this.audience,
  });

  factory RemoteLayoutElement.fromJson(Map<String, dynamic> json) {
    return RemoteLayoutElement(
      key: (json['key'] ?? '').toString(),
      labelAr: (json['labelAr'] ?? '').toString(),
      labelEn: (json['labelEn'] ?? '').toString(),
      icon: (json['icon'] ?? '').toString(),
      order: (json['order'] as num?)?.toInt() ?? 0,
      visible: json['visible'] != false,
      enabled: json['enabled'] != false,
      audience: (json['audience'] ?? 'all').toString(),
    );
  }
}

class RemoteMediaLimits {
  final int maxImagesPerListing;
  final int maxImageSizeMb;
  final int maxVideosPerListing;
  final int maxVideoSizeMb;
  final int maxVideoDurationSec;
  final int maxListingsPerSeller;

  const RemoteMediaLimits({
    this.maxImagesPerListing = 10,
    this.maxImageSizeMb = 15,
    this.maxVideosPerListing = 1,
    this.maxVideoSizeMb = 60,
    this.maxVideoDurationSec = 90,
    this.maxListingsPerSeller = 50,
  });

  factory RemoteMediaLimits.fromJson(Map<String, dynamic> json) {
    return RemoteMediaLimits(
      maxImagesPerListing:
          (json['maxImagesPerListing'] as num?)?.toInt() ?? 10,
      maxImageSizeMb: (json['maxImageSizeMb'] as num?)?.toInt() ?? 15,
      maxVideosPerListing: (json['maxVideosPerListing'] as num?)?.toInt() ?? 1,
      maxVideoSizeMb: (json['maxVideoSizeMb'] as num?)?.toInt() ?? 60,
      maxVideoDurationSec:
          (json['maxVideoDurationSec'] as num?)?.toInt() ?? 90,
      maxListingsPerSeller:
          (json['maxListingsPerSeller'] as num?)?.toInt() ?? 50,
    );
  }
}

class RemoteEmergencySwitches {
  final bool maintenanceMode;
  final String maintenanceMessageAr;
  final String maintenanceMessageEn;
  final bool disableListingCreation;
  final bool disableChat;
  final bool disableVideoUpload;
  final List<String> disabledSections;

  const RemoteEmergencySwitches({
    this.maintenanceMode = false,
    this.maintenanceMessageAr = '',
    this.maintenanceMessageEn = '',
    this.disableListingCreation = false,
    this.disableChat = false,
    this.disableVideoUpload = false,
    this.disabledSections = const [],
  });

  factory RemoteEmergencySwitches.fromJson(Map<String, dynamic> json) {
    return RemoteEmergencySwitches(
      maintenanceMode: json['maintenanceMode'] == true,
      maintenanceMessageAr: (json['maintenanceMessageAr'] ?? '').toString(),
      maintenanceMessageEn: (json['maintenanceMessageEn'] ?? '').toString(),
      disableListingCreation: json['disableListingCreation'] == true,
      disableChat: json['disableChat'] == true,
      disableVideoUpload: json['disableVideoUpload'] == true,
      disabledSections: (json['disabledSections'] as List<dynamic>? ?? const [])
          .map((e) => e.toString())
          .toList(),
    );
  }
}

class RemoteAppConfig {
  final int version;
  final String etag;
  final String minAppVersion;
  final String? maxAppVersion;
  final Map<String, dynamic> rawJson;
  final List<RemoteNavTab> buyerTabs;
  final List<RemoteNavTab> sellerTabs;
  final Map<String, List<RemoteNavTab>> sectionNavs;
  final Map<String, List<RemoteLayoutElement>> screenLayouts;
  final Map<String, bool> pageEnabledMap;
  final Map<String, String> themeTokens;
  final Map<String, String> texts;
  final RemoteMediaLimits mediaLimits;
  final RemoteEmergencySwitches emergencySwitches;
  final Map<String, bool> featureFlags;

  const RemoteAppConfig({
    required this.version,
    required this.etag,
    required this.minAppVersion,
    this.maxAppVersion,
    required this.rawJson,
    required this.buyerTabs,
    required this.sellerTabs,
    required this.sectionNavs,
    required this.screenLayouts,
    required this.pageEnabledMap,
    required this.themeTokens,
    required this.texts,
    required this.mediaLimits,
    required this.emergencySwitches,
    required this.featureFlags,
  });

  factory RemoteAppConfig.safeDefaults() {
    return const RemoteAppConfig(
      version: 0,
      etag: 'local-default',
      minAppVersion: '1.0.0',
      rawJson: {},
      buyerTabs: [],
      sellerTabs: [],
      sectionNavs: {},
      screenLayouts: {},
      pageEnabledMap: {},
      themeTokens: {},
      texts: {},
      mediaLimits: RemoteMediaLimits(),
      emergencySwitches: RemoteEmergencySwitches(),
      featureFlags: {},
    );
  }

  factory RemoteAppConfig.fromJson(Map<String, dynamic> json) {
    final nav = (json['navigation'] as Map<String, dynamic>?) ?? const {};
    final buyerTabs = (nav['buyerTabs'] as List<dynamic>? ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(RemoteNavTab.fromJson)
        .toList()
      ..sort((a, b) => a.order.compareTo(b.order));

    final sellerTabs = (nav['sellerTabs'] as List<dynamic>? ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(RemoteNavTab.fromJson)
        .toList()
      ..sort((a, b) => a.order.compareTo(b.order));

    final sectionNavsRaw =
        (nav['sectionNavs'] as Map<String, dynamic>?) ?? const {};
    final sectionNavs = <String, List<RemoteNavTab>>{};
    for (final entry in sectionNavsRaw.entries) {
      final list = (entry.value as List<dynamic>? ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(RemoteNavTab.fromJson)
          .toList()
        ..sort((a, b) => a.order.compareTo(b.order));
      sectionNavs[entry.key] = list;
    }

    final layoutsRaw =
        (json['screenLayouts'] as Map<String, dynamic>?) ?? const {};
    final screenLayouts = <String, List<RemoteLayoutElement>>{};
    for (final entry in layoutsRaw.entries) {
      final list = (entry.value as List<dynamic>? ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(RemoteLayoutElement.fromJson)
          .toList()
        ..sort((a, b) => a.order.compareTo(b.order));
      screenLayouts[entry.key] = list;
    }

    final pageEnabledMap = <String, bool>{};
    for (final p in (json['pages'] as List<dynamic>? ?? const [])) {
      if (p is Map<String, dynamic> && p['route'] != null) {
        pageEnabledMap[p['route'].toString()] = p['enabled'] != false;
      }
    }

    final themeRaw = (json['themeTokens'] as Map<String, dynamic>?) ?? const {};
    final textsRaw = (json['texts'] as Map<String, dynamic>?) ?? const {};
    final flagsRaw =
        (json['featureFlags'] as Map<String, dynamic>?) ?? const {};

    return RemoteAppConfig(
      version: (json['version'] as num?)?.toInt() ?? 0,
      etag: (json['etag'] ?? '').toString(),
      minAppVersion: (json['minAppVersion'] ?? '1.0.0').toString(),
      maxAppVersion: json['maxAppVersion']?.toString(),
      rawJson: json,
      buyerTabs: buyerTabs,
      sellerTabs: sellerTabs,
      sectionNavs: sectionNavs,
      screenLayouts: screenLayouts,
      pageEnabledMap: pageEnabledMap,
      themeTokens: themeRaw.map((k, v) => MapEntry(k, v.toString())),
      texts: textsRaw.map((k, v) => MapEntry(k, v.toString())),
      mediaLimits: RemoteMediaLimits.fromJson(
        (json['mediaLimits'] as Map<String, dynamic>?) ?? const {},
      ),
      emergencySwitches: RemoteEmergencySwitches.fromJson(
        (json['emergencySwitches'] as Map<String, dynamic>?) ?? const {},
      ),
      featureFlags: flagsRaw.map((k, v) => MapEntry(k, v == true)),
    );
  }

  String toJsonString() => jsonEncode(rawJson);

  bool isFeatureEnabled(String key, {bool defaultValue = true}) {
    return featureFlags[key] ?? defaultValue;
  }

  bool isElementVisible(
    String groupKey,
    String elementKey, {
    bool defaultValue = true,
  }) {
    final list = screenLayouts[groupKey];
    if (list == null || list.isEmpty) return defaultValue;
    for (final item in list) {
      if (item.key == elementKey) return item.visible;
    }
    return false;
  }

  bool isElementEnabled(
    String groupKey,
    String elementKey, {
    bool defaultValue = true,
  }) {
    final list = screenLayouts[groupKey];
    if (list == null || list.isEmpty) return defaultValue;
    for (final item in list) {
      if (item.key == elementKey) return item.visible && item.enabled;
    }
    return false;
  }

  bool isPageEnabled(String route, {bool defaultValue = true}) {
    return pageEnabledMap[route] ?? defaultValue;
  }

  bool isSectionDisabled(String slug) {
    return emergencySwitches.disabledSections.contains(slug);
  }
}
