import 'package:flutter/foundation.dart';
import 'package:market_space/features/accounts/domain/entities/account_entity.dart';
import 'package:market_space/features/maps/domain/entities/map_category_config.dart';

/// Authoritative navigation capabilities resolved strictly from Backend
/// session, account verification, account type, and member role permissions.
///
/// No synthetic backend roles or permissions are invented here; all rules
/// map directly to existing backend models (`Account`, `AccountMember`,
/// `AccountTenantGuard.resolveRolePermissions`, and V1 module availability).
enum NavigationCapability {
  none,
  authenticated,
  verifiedSeller,
  manageRealEstateListings,
  manageEngineeringServices,
  manageBuildingMaterialsProducts,
  manageAppliancesListings,
  manageAutomotiveListings,
  manageAutomotiveMaintenanceServices,
  manageFashionListings,
  useSavedCart,
}

/// Visibility rule for a dynamic navigation item.
enum NavigationVisibilityRule {
  /// Always visible in the section bar.
  always,

  /// Visible only when the user does NOT have the section's seller capability.
  buyerOnly,

  /// Visible only when the user HAS the section's verified seller capability.
  sellerOnly,

  /// Visible only when the underlying backend capability/feature is supported.
  whenSupported,
}

/// Immutable snapshot of the current user's verified capabilities derived from
/// authoritative Backend account data (`GET /api/v1/accounts/my-accounts`).
@immutable
class AccountCapabilities {
  final bool isAuthenticated;
  final bool isLoading;
  final UserAccountEntity? activeAccount;
  final List<UserAccountEntity> accounts;

  /// Whether backend V1 Saved Basket (`GET/POST /api/v1/cart`) is enabled.
  /// Confirmed supported for Appliances & Decor and Fashion & Accessories
  /// (`commerceMode: V1_SAVED_BASKET`, `checkoutSupported: false`).
  final bool isCartSupported;

  /// Authoritative per-section approved slugs from `GET /api/v1/me/section-memberships`.
  /// When non-null, strictly isolates section permissions so approval in one
  /// section never leaks into another section.
  final Set<String>? approvedSectionSlugs;

  const AccountCapabilities({
    required this.isAuthenticated,
    this.isLoading = false,
    this.activeAccount,
    this.accounts = const [],
    this.isCartSupported = true,
    this.approvedSectionSlugs,
  });

  const AccountCapabilities.guest({this.isCartSupported = true})
      : isAuthenticated = false,
        isLoading = false,
        activeAccount = null,
        accounts = const [],
        approvedSectionSlugs = null;

  const AccountCapabilities.loading({this.isCartSupported = true})
      : isAuthenticated = true,
        isLoading = true,
        activeAccount = null,
        accounts = const [],
        approvedSectionSlugs = null;

  /// Resolves the authoritative backend role permissions matching
  /// `backend/src/modules/auth/guards/account-tenant.guard.ts`.
  static Set<String> permissionsForRole(String role) {
    switch (role.toLowerCase().trim()) {
      case 'owner':
        return const {
          '*',
          'account:manage',
          'team:manage',
          'listings:manage',
          'listings:create',
          'listings:edit',
          'chat:respond',
        };
      case 'manager':
        return const {
          'team:view',
          'listings:manage',
          'listings:create',
          'listings:edit',
          'chat:respond',
        };
      case 'lister':
        return const {
          'listings:create',
          'listings:edit',
        };
      case 'responder':
        return const {
          'chat:respond',
        };
      default:
        return const {};
    }
  }

  /// Active account evaluated for seller permissions.
  UserAccountEntity? get effectiveAccount {
    if (!isAuthenticated) return null;
    if (activeAccount != null) return activeAccount;
    if (accounts.isEmpty) return null;
    for (final acc in accounts) {
      if (acc.isActive && acc.isVerified) return acc;
    }
    return accounts.first;
  }

  /// Resolved backend permissions for the active account membership.
  Set<String> get activePermissions {
    final acc = effectiveAccount;
    if (acc == null || !acc.isActive) return const {};
    return permissionsForRole(acc.role);
  }

  /// True when the active account is active, backend-verified (`approved`),
  /// and the user's membership role permits creating/managing listings.
  bool get hasVerifiedListingManagementRole {
    final acc = effectiveAccount;
    if (!isAuthenticated || acc == null) return false;
    if (!acc.isActive || !acc.isVerified) return false;
    final perms = permissionsForRole(acc.role);
    return perms.contains('*') ||
        perms.contains('listings:manage') ||
        perms.contains('listings:create');
  }

  /// True when the active account can respond to incoming bookings / RFQs
  /// (`owner`, `manager`, or `responder` on a verified active account).
  bool get canRespondAsProvider {
    final acc = effectiveAccount;
    if (!isAuthenticated || acc == null) return false;
    if (!acc.isActive || !acc.isVerified) return false;
    final perms = permissionsForRole(acc.role);
    return perms.contains('*') || perms.contains('chat:respond');
  }

  String get normalizedAccountType =>
      (effectiveAccount?.accountType ?? '').toLowerCase().trim();

  bool _isSectionAllowedByMembership(String sectionSlug) {
    if (approvedSectionSlugs == null) return true;
    return approvedSectionSlugs!.contains(sectionSlug);
  }

  /// Category-specific seller activation derived strictly from backend
  /// per-section membership (`approvedSectionSlugs`) when available, with
  /// backward-compatible fallback to `accountType` + `verificationStatus`.
  bool get canManageRealEstateListings =>
      hasVerifiedListingManagementRole &&
      _isSectionAllowedByMembership(MapCategoryRegistry.realEstateSlug) &&
      const {'individual', 'office', 'company'}.contains(normalizedAccountType);

  bool get canManageEngineeringServices =>
      hasVerifiedListingManagementRole &&
      _isSectionAllowedByMembership(MapCategoryRegistry.servicesSlug) &&
      const {'individual', 'office', 'company'}.contains(normalizedAccountType);

  bool get canManageBuildingMaterialsProducts =>
      hasVerifiedListingManagementRole &&
      _isSectionAllowedByMembership(MapCategoryRegistry.buildingMaterialsSlug) &&
      const {'company', 'factory', 'store'}.contains(normalizedAccountType);

  bool get canManageAppliancesListings =>
      hasVerifiedListingManagementRole &&
      _isSectionAllowedByMembership(MapCategoryRegistry.homeAppliancesSlug) &&
      const {'individual', 'store', 'company', 'factory'}
          .contains(normalizedAccountType);

  /// Automotive car/parts sales capability (individuals, showrooms/stores, companies).
  /// Strictly separated from [canManageAutomotiveMaintenanceServices].
  bool get canManageAutomotiveListings =>
      hasVerifiedListingManagementRole &&
      _isSectionAllowedByMembership(MapCategoryRegistry.carsSlug) &&
      const {'individual', 'store', 'company'}.contains(normalizedAccountType);

  /// Automotive maintenance & workshop service capability (service offices/centers & companies).
  /// Strictly separated from [canManageAutomotiveListings].
  bool get canManageAutomotiveMaintenanceServices =>
      hasVerifiedListingManagementRole &&
      _isSectionAllowedByMembership(MapCategoryRegistry.carsSlug) &&
      const {'company', 'office'}.contains(normalizedAccountType);

  bool get canManageFashionListings =>
      hasVerifiedListingManagementRole &&
      _isSectionAllowedByMembership(MapCategoryRegistry.fashionSlug) &&
      const {'individual', 'store', 'company', 'factory'}
          .contains(normalizedAccountType);

  /// Checks whether the user holds a specific [NavigationCapability].
  bool hasCapability(NavigationCapability capability) {
    switch (capability) {
      case NavigationCapability.none:
        return true;
      case NavigationCapability.authenticated:
        return isAuthenticated;
      case NavigationCapability.verifiedSeller:
        return hasVerifiedListingManagementRole;
      case NavigationCapability.manageRealEstateListings:
        return canManageRealEstateListings;
      case NavigationCapability.manageEngineeringServices:
        return canManageEngineeringServices;
      case NavigationCapability.manageBuildingMaterialsProducts:
        return canManageBuildingMaterialsProducts;
      case NavigationCapability.manageAppliancesListings:
        return canManageAppliancesListings;
      case NavigationCapability.manageAutomotiveListings:
        return canManageAutomotiveListings;
      case NavigationCapability.manageAutomotiveMaintenanceServices:
        return canManageAutomotiveMaintenanceServices;
      case NavigationCapability.manageFashionListings:
        return canManageFashionListings;
      case NavigationCapability.useSavedCart:
        return isCartSupported;
    }
  }

  /// Resolves the seller capability required for a given canonical category slug.
  static NavigationCapability sellerCapabilityForSection(String sectionId) {
    final normalized = MapCategoryRegistry.normalizeSlug(sectionId);
    switch (normalized) {
      case MapCategoryRegistry.realEstateSlug:
        return NavigationCapability.manageRealEstateListings;
      case MapCategoryRegistry.servicesSlug:
        return NavigationCapability.manageEngineeringServices;
      case MapCategoryRegistry.buildingMaterialsSlug:
        return NavigationCapability.manageBuildingMaterialsProducts;
      case MapCategoryRegistry.homeAppliancesSlug:
        return NavigationCapability.manageAppliancesListings;
      case MapCategoryRegistry.carsSlug:
        return NavigationCapability.manageAutomotiveMaintenanceServices;
      case MapCategoryRegistry.fashionSlug:
        return NavigationCapability.manageFashionListings;
      default:
        return NavigationCapability.none;
    }
  }

  /// Returns true if the current user is an activated seller/provider for [sectionId].
  bool isActivatedSellerForSection(String sectionId) {
    final normalized = MapCategoryRegistry.normalizeSlug(sectionId);
    if (approvedSectionSlugs != null) {
      return isAuthenticated && approvedSectionSlugs!.contains(normalized);
    }
    if (normalized == MapCategoryRegistry.carsSlug) {
      return canManageAutomotiveListings ||
          canManageAutomotiveMaintenanceServices;
    }
    final cap = sellerCapabilityForSection(normalized);
    if (cap == NavigationCapability.none) return false;
    return hasCapability(cap);
  }

  /// Resolves the best default category slug for this seller when creating
  /// a listing from a global entry point (never blindly hardcoding real-estate).
  String get preferredSellerSectionSlug {
    if (approvedSectionSlugs != null && approvedSectionSlugs!.isNotEmpty) {
      return approvedSectionSlugs!.first;
    }
    if (canManageRealEstateListings) return MapCategoryRegistry.realEstateSlug;
    if (canManageEngineeringServices) return MapCategoryRegistry.servicesSlug;
    if (canManageBuildingMaterialsProducts) {
      return MapCategoryRegistry.buildingMaterialsSlug;
    }
    if (canManageAppliancesListings) {
      return MapCategoryRegistry.homeAppliancesSlug;
    }
    if (canManageAutomotiveListings || canManageAutomotiveMaintenanceServices) {
      return MapCategoryRegistry.carsSlug;
    }
    if (canManageFashionListings) return MapCategoryRegistry.fashionSlug;
    return MapCategoryRegistry.realEstateSlug;
  }

  /// Resolves the preferred section slug for incoming maintenance/service bookings.
  String get preferredServiceBookingsSectionSlug {
    if (isActivatedSellerForSection(MapCategoryRegistry.carsSlug) &&
        !isActivatedSellerForSection(MapCategoryRegistry.servicesSlug)) {
      return MapCategoryRegistry.carsSlug;
    }
    return MapCategoryRegistry.servicesSlug;
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is AccountCapabilities &&
        other.isAuthenticated == isAuthenticated &&
        other.isLoading == isLoading &&
        other.isCartSupported == isCartSupported &&
        other.accounts.length == accounts.length &&
        setEquals(other.approvedSectionSlugs, approvedSectionSlugs) &&
        other.effectiveAccount?.id == effectiveAccount?.id &&
        other.effectiveAccount?.accountType == effectiveAccount?.accountType &&
        other.effectiveAccount?.verificationStatus ==
            effectiveAccount?.verificationStatus &&
        other.effectiveAccount?.isActive == effectiveAccount?.isActive &&
        other.effectiveAccount?.role == effectiveAccount?.role;
  }

  @override
  int get hashCode => Object.hash(
        isAuthenticated,
        isLoading,
        isCartSupported,
        accounts.length,
        approvedSectionSlugs == null
            ? null
            : Object.hashAllUnordered(approvedSectionSlugs!),
        effectiveAccount?.id,
        effectiveAccount?.accountType,
        effectiveAccount?.verificationStatus,
        effectiveAccount?.isActive,
        effectiveAccount?.role,
      );
}
