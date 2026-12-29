import 'package:material_ui/material_ui.dart';

enum NavigationUserRole {
  guest,
  customer,
  seller,
  admin,
}

enum NavigationPageType {
  homepage,
  categoryListing,
  productDetails,
  searchResults,
  storeProfile,
  sellerDashboard,
  orders,
  chat,
  checkout,
  transactionDetails,
  userProfile,
  settings,
}

@immutable
class ContextNavItem {
  final String id;
  final String labelAr;
  final String labelEn;
  final IconData icon;
  final IconData activeIcon;
  final String route;
  final bool requiresAuth;
  final Set<NavigationUserRole> allowedRoles;

  const ContextNavItem({
    required this.id,
    required this.labelAr,
    required this.labelEn,
    required this.icon,
    required this.activeIcon,
    required this.route,
    this.requiresAuth = false,
    this.allowedRoles = const {
      NavigationUserRole.guest,
      NavigationUserRole.customer,
      NavigationUserRole.seller,
      NavigationUserRole.admin,
    },
  });
}

@immutable
class NavigationContext {
  final String location;
  final NavigationPageType pageType;
  final String? sectionSlug;
  final NavigationUserRole role;
  final bool isAuthenticated;

  const NavigationContext({
    required this.location,
    required this.pageType,
    this.sectionSlug,
    required this.role,
    required this.isAuthenticated,
  });
}

@immutable
class ResolvedNavigationConfig {
  final bool showBottomNav;
  final bool showBackToSection;
  final String? sectionSlug;
  final NavigationPageType pageType;
  final List<ContextNavItem> items;

  const ResolvedNavigationConfig({
    required this.showBottomNav,
    required this.showBackToSection,
    required this.sectionSlug,
    required this.pageType,
    required this.items,
  });
}
