import 'package:flutter/foundation.dart';

/// Supported user roles for section-level navigation experiences.
enum AppUserRole {
  buyer('buyer'),
  seller('seller');

  final String wireValue;
  const AppUserRole(this.wireValue);

  static AppUserRole fromWire(String? value) {
    if (value?.trim().toLowerCase() == 'seller') return AppUserRole.seller;
    return AppUserRole.buyer;
  }
}

/// Canonical Deal One marketplace sections plus the global hub.
enum MarketplaceSection {
  global('deal_one', 'ديل وان', 'Deal One'),
  realEstate('real-estate', 'العقارات والأراضي', 'Real Estate'),
  homeAppliances('home-appliances', 'الأجهزة والديكور', 'Home & Living'),
  cars('cars', 'السيارات والصيانة', 'Cars'),
  services('home-services', 'الخدمات والهندسة', 'Services'),
  buildingMaterials('building-materials', 'مواد البناء والكهرباء', 'Building Materials'),
  fashion('fashion', 'الأزياء والإكسسوارات', 'Fashion');

  final String slug;
  final String labelAr;
  final String labelEn;
  const MarketplaceSection(this.slug, this.labelAr, this.labelEn);

  static const List<MarketplaceSection> sixSections = [
    realEstate,
    homeAppliances,
    cars,
    services,
    buildingMaterials,
    fashion,
  ];

  static MarketplaceSection fromSlug(String? raw) {
    final normalized = (raw ?? '').trim().toLowerCase();
    switch (normalized) {
      case 'real-estate':
      case 'real_estate':
      case 'realestate':
        return MarketplaceSection.realEstate;
      case 'home-appliances':
      case 'home_appliances':
      case 'appliances':
      case 'appliances-decor':
      case 'electronics-decor':
        return MarketplaceSection.homeAppliances;
      case 'cars':
      case 'automotive':
      case 'cars-maintenance':
        return MarketplaceSection.cars;
      case 'home-services':
      case 'home_services':
      case 'services':
      case 'services-engineering':
        return MarketplaceSection.services;
      case 'building-materials':
      case 'building_materials':
      case 'construction':
        return MarketplaceSection.buildingMaterials;
      case 'fashion':
      case 'fashion-accessories':
        return MarketplaceSection.fashion;
      default:
        return MarketplaceSection.global;
    }
  }
}

/// Single configurable navigation destination (used for Global Drawer,
/// Section Drawer, and Section Bottom Navigation).
@immutable
class NavigationDestinationConfig {
  final String id;
  final String labelAr;
  final String labelEn;
  final String? descriptionAr;
  final String? descriptionEn;
  final String iconKey;
  final String route;
  final int order;
  final bool visible;
  final bool enabled;
  final String? badgeKey;
  final bool requiresAuth;
  final bool requiresSellerCapability;
  final String? featureFlagKey;
  final String? group;

  const NavigationDestinationConfig({
    required this.id,
    required this.labelAr,
    required this.labelEn,
    this.descriptionAr,
    this.descriptionEn,
    required this.iconKey,
    required this.route,
    required this.order,
    this.visible = true,
    this.enabled = true,
    this.badgeKey,
    this.requiresAuth = false,
    this.requiresSellerCapability = false,
    this.featureFlagKey,
    this.group,
  });

  factory NavigationDestinationConfig.fromJson(Map<String, dynamic> json) {
    return NavigationDestinationConfig(
      id: (json['id'] ?? '').toString().trim(),
      labelAr: (json['labelAr'] ?? json['label'] ?? '').toString(),
      labelEn: (json['labelEn'] ?? json['label'] ?? '').toString(),
      descriptionAr: json['descriptionAr']?.toString(),
      descriptionEn: json['descriptionEn']?.toString(),
      iconKey: (json['iconKey'] ?? json['icon'] ?? 'circle').toString(),
      route: (json['route'] ?? '').toString().trim(),
      order: (json['order'] is num) ? (json['order'] as num).toInt() : 0,
      visible: json['visible'] is bool ? json['visible'] as bool : true,
      enabled: json['enabled'] is bool ? json['enabled'] as bool : true,
      badgeKey: json['badgeKey']?.toString(),
      requiresAuth: json['requiresAuth'] == true,
      requiresSellerCapability: json['requiresSellerCapability'] == true,
      featureFlagKey: json['featureFlagKey']?.toString(),
      group: json['group']?.toString(),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'labelAr': labelAr,
        'labelEn': labelEn,
        if (descriptionAr != null) 'descriptionAr': descriptionAr,
        if (descriptionEn != null) 'descriptionEn': descriptionEn,
        'iconKey': iconKey,
        'route': route,
        'order': order,
        'visible': visible,
        'enabled': enabled,
        if (badgeKey != null) 'badgeKey': badgeKey,
        'requiresAuth': requiresAuth,
        'requiresSellerCapability': requiresSellerCapability,
        if (featureFlagKey != null) 'featureFlagKey': featureFlagKey,
        if (group != null) 'group': group,
      };
}

/// Granular maintenance rule supporting global, section, feature, screen,
/// or navigation-level maintenance windows and role targeting.
@immutable
class MaintenanceRule {
  final String id;
  final String scope; // global | section | feature | screen | navigation
  final String? targetKey;
  final bool active;
  final String messageAr;
  final String messageEn;
  final DateTime? startsAt;
  final DateTime? endsAt;
  final List<String> affectedRoles; // empty = all roles

  const MaintenanceRule({
    required this.id,
    required this.scope,
    this.targetKey,
    required this.active,
    required this.messageAr,
    required this.messageEn,
    this.startsAt,
    this.endsAt,
    this.affectedRoles = const [],
  });

  bool isEffectiveAt(DateTime now, {AppUserRole? role}) {
    if (!active) return false;
    if (startsAt != null && now.isBefore(startsAt!)) return false;
    if (endsAt != null && now.isAfter(endsAt!)) return false;
    if (role != null &&
        affectedRoles.isNotEmpty &&
        !affectedRoles.contains('all') &&
        !affectedRoles.contains(role.wireValue)) {
      return false;
    }
    return true;
  }

  factory MaintenanceRule.fromJson(Map<String, dynamic> json) {
    return MaintenanceRule(
      id: (json['id'] ?? '').toString(),
      scope: (json['scope'] ?? 'global').toString().toLowerCase(),
      targetKey: json['targetKey']?.toString(),
      active: json['active'] == true,
      messageAr: (json['messageAr'] ?? 'هذه الخدمة تحت الصيانة مؤقتاً.').toString(),
      messageEn: (json['messageEn'] ?? 'This service is temporarily under maintenance.').toString(),
      startsAt: json['startsAt'] != null
          ? DateTime.tryParse(json['startsAt'].toString())
          : null,
      endsAt: json['endsAt'] != null
          ? DateTime.tryParse(json['endsAt'].toString())
          : null,
      affectedRoles: (json['affectedRoles'] is List)
          ? (json['affectedRoles'] as List).map((e) => e.toString().toLowerCase()).toList()
          : const [],
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'scope': scope,
        if (targetKey != null) 'targetKey': targetKey,
        'active': active,
        'messageAr': messageAr,
        'messageEn': messageEn,
        if (startsAt != null) 'startsAt': startsAt!.toIso8601String(),
        if (endsAt != null) 'endsAt': endsAt!.toIso8601String(),
        'affectedRoles': affectedRoles,
      };
}

/// Complete Navigation & App Experience configuration snapshot.
@immutable
class NavigationExperienceConfig {
  final int version;
  final String etag;
  final String environment;
  final List<NavigationDestinationConfig> globalDrawerItems;
  /// `Map<sectionSlug, Map<roleWireValue, List<NavigationDestinationConfig>>>`
  final Map<String, Map<String, List<NavigationDestinationConfig>>> sectionDrawers;
  /// `Map<sectionSlug, Map<roleWireValue, List<NavigationDestinationConfig>>>`
  final Map<String, Map<String, List<NavigationDestinationConfig>>> sectionBottomNavs;
  final List<MaintenanceRule> maintenanceRules;
  final Map<String, bool> featureFlags;
  final DateTime? updatedAt;

  const NavigationExperienceConfig({
    required this.version,
    required this.etag,
    this.environment = 'production',
    required this.globalDrawerItems,
    required this.sectionDrawers,
    required this.sectionBottomNavs,
    this.maintenanceRules = const [],
    this.featureFlags = const {},
    this.updatedAt,
  });

  factory NavigationExperienceConfig.fromJson(Map<String, dynamic> json) {
    List<NavigationDestinationConfig> parseList(dynamic raw) {
      if (raw is! List) return const [];
      return raw
          .whereType<Map>()
          .map((e) => NavigationDestinationConfig.fromJson(Map<String, dynamic>.from(e)))
          .where((item) => item.id.isNotEmpty)
          .toList();
    }

    Map<String, Map<String, List<NavigationDestinationConfig>>> parseSectionMap(dynamic raw) {
      final result = <String, Map<String, List<NavigationDestinationConfig>>>{};
      if (raw is! Map) return result;
      raw.forEach((sectionKey, roleMap) {
        if (roleMap is Map) {
          final parsedRoles = <String, List<NavigationDestinationConfig>>{};
          roleMap.forEach((roleKey, items) {
            parsedRoles[roleKey.toString().toLowerCase()] = parseList(items);
          });
          result[sectionKey.toString()] = parsedRoles;
        }
      });
      return result;
    }

    final rawFlags = <String, bool>{};
    if (json['featureFlags'] is Map) {
      (json['featureFlags'] as Map).forEach((k, v) {
        if (v is bool) rawFlags[k.toString()] = v;
      });
    }

    final rawRules = (json['maintenanceRules'] is List)
        ? (json['maintenanceRules'] as List)
            .whereType<Map>()
            .map((e) => MaintenanceRule.fromJson(Map<String, dynamic>.from(e)))
            .toList()
        : const <MaintenanceRule>[];

    return NavigationExperienceConfig(
      version: (json['version'] is num) ? (json['version'] as num).toInt() : 0,
      etag: (json['etag'] ?? 'local-default').toString(),
      environment: (json['environment'] ?? 'production').toString(),
      globalDrawerItems: parseList(json['globalDrawerItems']),
      sectionDrawers: parseSectionMap(json['sectionDrawers']),
      sectionBottomNavs: parseSectionMap(json['sectionBottomNavs']),
      maintenanceRules: rawRules,
      featureFlags: rawFlags,
      updatedAt: json['updatedAt'] != null
          ? DateTime.tryParse(json['updatedAt'].toString())
          : null,
    );
  }

  Map<String, dynamic> toJson() => {
        'version': version,
        'etag': etag,
        'environment': environment,
        'globalDrawerItems': globalDrawerItems.map((e) => e.toJson()).toList(),
        'sectionDrawers': sectionDrawers.map(
          (sec, roles) => MapEntry(
            sec,
            roles.map((r, items) => MapEntry(r, items.map((i) => i.toJson()).toList())),
          ),
        ),
        'sectionBottomNavs': sectionBottomNavs.map(
          (sec, roles) => MapEntry(
            sec,
            roles.map((r, items) => MapEntry(r, items.map((i) => i.toJson()).toList())),
          ),
        ),
        'maintenanceRules': maintenanceRules.map((e) => e.toJson()).toList(),
        'featureFlags': featureFlags,
        if (updatedAt != null) 'updatedAt': updatedAt!.toIso8601String(),
      };
}

enum NavigationLoadStatus {
  initial,
  loading,
  ready,
  offlineCached,
  offlineDefaults,
  error,
}

@immutable
class NavigationDiagnosticEvent {
  final String code;
  final String message;
  final String? sectionSlug;
  final String? route;
  final String? appVersion;
  final DateTime timestamp;
  final Map<String, dynamic> metadata;

  const NavigationDiagnosticEvent({
    required this.code,
    required this.message,
    this.sectionSlug,
    this.route,
    this.appVersion,
    required this.timestamp,
    this.metadata = const {},
  });

  Map<String, dynamic> toJson() => {
        'code': code,
        'message': message,
        if (sectionSlug != null) 'sectionSlug': sectionSlug,
        if (route != null) 'route': route,
        if (appVersion != null) 'appVersion': appVersion,
        'timestamp': timestamp.toIso8601String(),
        'metadata': metadata,
      };
}
