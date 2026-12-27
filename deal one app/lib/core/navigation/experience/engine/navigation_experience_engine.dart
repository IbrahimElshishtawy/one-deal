import 'package:market_space/core/navigation/domain/account_capabilities.dart';
import 'package:market_space/core/navigation/experience/domain/navigation_experience_models.dart';
import 'package:market_space/core/navigation/experience/engine/navigation_route_validator.dart';
import 'package:market_space/core/navigation/experience/engine/navigation_safe_defaults.dart';

/// Result returned by [NavigationExperienceEngine] including any diagnostic
/// warnings generated during sanitization/fallback.
class ResolvedNavigationSlice {
  final List<NavigationDestinationConfig> items;
  final bool usedFallback;
  final List<NavigationDiagnosticEvent> diagnostics;

  const ResolvedNavigationSlice({
    required this.items,
    this.usedFallback = false,
    this.diagnostics = const [],
  });
}

/// Pure, testable Navigation & App Experience Configuration Engine.
///
/// Guarantees:
/// 1. Remote config can NEVER activate a non-existent route.
/// 2. Remote config can NEVER bypass [AccountCapabilities] or auth checks.
/// 3. Invalid/empty remote slices safely fall back to [NavigationSafeDefaults].
/// 4. Maintenance rules are evaluated with time windows and role targeting.
class NavigationExperienceEngine {
  final NavigationExperienceConfig _safeDefaults;

  NavigationExperienceEngine({NavigationExperienceConfig? safeDefaults})
      : _safeDefaults = safeDefaults ?? NavigationSafeDefaults.build();

  /// Resolves the highest-priority active [MaintenanceRule] for the given context.
  MaintenanceRule? resolveActiveMaintenance({
    required NavigationExperienceConfig config,
    MarketplaceSection section = MarketplaceSection.global,
    AppUserRole role = AppUserRole.buyer,
    String? featureKey,
    String? screenRoute,
    DateTime? now,
  }) {
    final currentTime = now ?? DateTime.now().toUtc();
    // Priority: global -> section -> screen -> feature -> navigation
    for (final rule in config.maintenanceRules) {
      if (!rule.isEffectiveAt(currentTime, role: role)) continue;
      if (rule.scope == 'global') return rule;
    }
    for (final rule in config.maintenanceRules) {
      if (!rule.isEffectiveAt(currentTime, role: role)) continue;
      if (rule.scope == 'section' &&
          rule.targetKey != null &&
          MarketplaceSection.fromSlug(rule.targetKey) == section) {
        return rule;
      }
      if (rule.scope == 'screen' &&
          screenRoute != null &&
          rule.targetKey == screenRoute) {
        return rule;
      }
      if (rule.scope == 'feature' &&
          featureKey != null &&
          rule.targetKey == featureKey) {
        return rule;
      }
      if (rule.scope == 'navigation' &&
          (rule.targetKey == null ||
              rule.targetKey == 'all' ||
              rule.targetKey == section.slug)) {
        return rule;
      }
    }
    return null;
  }

  /// Resolves Global Drawer items (validated, permission-filtered, ordered).
  ResolvedNavigationSlice resolveGlobalDrawer({
    required NavigationExperienceConfig config,
    required AccountCapabilities capabilities,
    DateTime? now,
  }) {
    final diagnostics = <NavigationDiagnosticEvent>[];
    final source = config.globalDrawerItems.isNotEmpty
        ? config.globalDrawerItems
        : _safeDefaults.globalDrawerItems;

    final filtered = _filterAndSort(
      items: source,
      section: MarketplaceSection.global,
      role: AppUserRole.buyer,
      capabilities: capabilities,
      config: config,
      diagnostics: diagnostics,
      now: now,
    );

    if (filtered.isEmpty) {
      diagnostics.add(
        NavigationDiagnosticEvent(
          code: 'INVALID_GLOBAL_DRAWER_FALLBACK',
          message: 'Remote global drawer produced 0 valid items; fell back to safe defaults.',
          sectionSlug: MarketplaceSection.global.slug,
          timestamp: now ?? DateTime.now().toUtc(),
        ),
      );
      return ResolvedNavigationSlice(
        items: _filterAndSort(
          items: _safeDefaults.globalDrawerItems,
          section: MarketplaceSection.global,
          role: AppUserRole.buyer,
          capabilities: capabilities,
          config: _safeDefaults,
          diagnostics: <NavigationDiagnosticEvent>[],
          now: now,
        ),
        usedFallback: true,
        diagnostics: diagnostics,
      );
    }

    return ResolvedNavigationSlice(
      items: filtered,
      usedFallback: config.globalDrawerItems.isEmpty,
      diagnostics: diagnostics,
    );
  }

  /// Resolves Section Drawer items for one of the 12 (Section x Role) experiences.
  ResolvedNavigationSlice resolveSectionDrawer({
    required NavigationExperienceConfig config,
    required MarketplaceSection section,
    required AppUserRole requestedRole,
    required AccountCapabilities capabilities,
    DateTime? now,
  }) {
    final effectiveRole = _enforceRoleCapability(section, requestedRole, capabilities);
    final diagnostics = <NavigationDiagnosticEvent>[];
    final remoteItems = config.sectionDrawers[section.slug]?[effectiveRole.wireValue];
    final fallbackItems =
        _safeDefaults.sectionDrawers[section.slug]?[effectiveRole.wireValue] ?? const [];

    final source = (remoteItems != null && remoteItems.isNotEmpty)
        ? remoteItems
        : fallbackItems;

    final filtered = _filterAndSort(
      items: source,
      section: section,
      role: effectiveRole,
      capabilities: capabilities,
      config: config,
      diagnostics: diagnostics,
      now: now,
    );

    if (filtered.isEmpty && fallbackItems.isNotEmpty) {
      diagnostics.add(
        NavigationDiagnosticEvent(
          code: 'INVALID_SECTION_DRAWER_FALLBACK',
          message: 'Section drawer fell back to local defaults.',
          sectionSlug: section.slug,
          timestamp: now ?? DateTime.now().toUtc(),
          metadata: {'role': effectiveRole.wireValue},
        ),
      );
      return ResolvedNavigationSlice(
        items: _filterAndSort(
          items: fallbackItems,
          section: section,
          role: effectiveRole,
          capabilities: capabilities,
          config: _safeDefaults,
          diagnostics: <NavigationDiagnosticEvent>[],
          now: now,
        ),
        usedFallback: true,
        diagnostics: diagnostics,
      );
    }

    return ResolvedNavigationSlice(
      items: filtered,
      usedFallback: remoteItems == null || remoteItems.isEmpty,
      diagnostics: diagnostics,
    );
  }

  /// Resolves Section Bottom Navigation (up to 5 destinations) for one of the 12
  /// (Section x Role) experiences.
  ResolvedNavigationSlice resolveSectionBottomNav({
    required NavigationExperienceConfig config,
    required MarketplaceSection section,
    required AppUserRole requestedRole,
    required AccountCapabilities capabilities,
    DateTime? now,
  }) {
    final effectiveRole = _enforceRoleCapability(section, requestedRole, capabilities);
    final diagnostics = <NavigationDiagnosticEvent>[];
    final remoteItems = config.sectionBottomNavs[section.slug]?[effectiveRole.wireValue];
    final fallbackItems =
        _safeDefaults.sectionBottomNavs[section.slug]?[effectiveRole.wireValue] ?? const [];

    final source = (remoteItems != null && remoteItems.isNotEmpty)
        ? remoteItems
        : fallbackItems;

    final filtered = _filterAndSort(
      items: source,
      section: section,
      role: effectiveRole,
      capabilities: capabilities,
      config: config,
      diagnostics: diagnostics,
      now: now,
    ).take(5).toList();

    // Bottom navigation requires at least 2 valid destinations.
    if (filtered.length < 2 && fallbackItems.length >= 2) {
      diagnostics.add(
        NavigationDiagnosticEvent(
          code: 'INVALID_BOTTOM_NAV_FALLBACK',
          message: 'Section bottom nav had fewer than 2 valid destinations; fell back to local defaults.',
          sectionSlug: section.slug,
          timestamp: now ?? DateTime.now().toUtc(),
          metadata: {'role': effectiveRole.wireValue, 'validCount': filtered.length},
        ),
      );
      return ResolvedNavigationSlice(
        items: _filterAndSort(
          items: fallbackItems,
          section: section,
          role: effectiveRole,
          capabilities: capabilities,
          config: _safeDefaults,
          diagnostics: <NavigationDiagnosticEvent>[],
          now: now,
        ).take(5).toList(),
        usedFallback: true,
        diagnostics: diagnostics,
      );
    }

    return ResolvedNavigationSlice(
      items: filtered,
      usedFallback: remoteItems == null || remoteItems.isEmpty,
      diagnostics: diagnostics,
    );
  }

  AppUserRole _enforceRoleCapability(
    MarketplaceSection section,
    AppUserRole requestedRole,
    AccountCapabilities capabilities,
  ) {
    if (requestedRole == AppUserRole.buyer) return AppUserRole.buyer;
    return _canActAsSellerInSection(section, capabilities)
        ? AppUserRole.seller
        : AppUserRole.buyer;
  }

  bool _canActAsSellerInSection(
    MarketplaceSection section,
    AccountCapabilities capabilities,
  ) {
    if (!capabilities.isAuthenticated) return false;
    switch (section) {
      case MarketplaceSection.realEstate:
        return capabilities.hasCapability(NavigationCapability.manageRealEstateListings);
      case MarketplaceSection.homeAppliances:
        return capabilities.hasCapability(NavigationCapability.manageAppliancesListings);
      case MarketplaceSection.cars:
        return capabilities.hasCapability(NavigationCapability.manageAutomotiveListings);
      case MarketplaceSection.services:
        return capabilities.hasCapability(NavigationCapability.manageEngineeringServices);
      case MarketplaceSection.buildingMaterials:
        return capabilities.hasCapability(NavigationCapability.manageBuildingMaterialsProducts);
      case MarketplaceSection.fashion:
        return capabilities.hasCapability(NavigationCapability.manageFashionListings);
      case MarketplaceSection.global:
        return capabilities.hasCapability(NavigationCapability.verifiedSeller);
    }
  }

  List<NavigationDestinationConfig> _filterAndSort({
    required List<NavigationDestinationConfig> items,
    required MarketplaceSection section,
    required AppUserRole role,
    required AccountCapabilities capabilities,
    required NavigationExperienceConfig config,
    required List<NavigationDiagnosticEvent> diagnostics,
    DateTime? now,
  }) {
    final result = <NavigationDestinationConfig>[];
    for (final item in items) {
      if (!item.visible || !item.enabled) continue;
      if (item.requiresAuth && !capabilities.isAuthenticated) continue;
      if (item.requiresSellerCapability &&
          !_canActAsSellerInSection(section, capabilities)) {
        continue;
      }
      if (item.featureFlagKey != null &&
          config.featureFlags[item.featureFlagKey!] == false) {
        continue;
      }
      if (!NavigationRouteValidator.isValidRoute(item.route)) {
        diagnostics.add(
          NavigationDiagnosticEvent(
            code: 'INVALID_ROUTE_BLOCKED',
            message: 'Blocked invalid route "${item.route}" for item "${item.id}".',
            sectionSlug: section.slug,
            route: item.route,
            timestamp: now ?? DateTime.now().toUtc(),
          ),
        );
        continue;
      }
      result.add(item);
    }
    result.sort((a, b) => a.order.compareTo(b.order));
    return result;
  }
}
