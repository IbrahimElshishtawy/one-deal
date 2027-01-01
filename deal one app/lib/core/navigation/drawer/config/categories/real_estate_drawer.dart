import 'package:market_space/core/navigation/drawer/config/shared_reels_drawer_sections.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:market_space/core/design_system/deal_one_design_tokens.dart';
import 'package:market_space/core/navigation/domain/account_capabilities.dart';
import 'package:market_space/core/navigation/drawer/models/drawer_item_config.dart';
import 'package:market_space/core/navigation/providers/section_navigation_provider.dart';
import 'package:market_space/core/providers/core_providers.dart';
import 'package:market_space/core/routing/route_names.dart';
import 'package:market_space/core/theme/app_colors.dart';
import 'package:market_space/core/theme/app_radii.dart';
import 'package:market_space/core/theme/app_spacing.dart';
import 'package:market_space/features/accounts/domain/entities/user_profile_entity.dart';
import 'package:market_space/features/accounts/presentation/providers/user_profile_providers.dart';
import 'package:market_space/features/accounts/presentation/widgets/profile_settings_sheet.dart';
import 'package:market_space/features/auth/presentation/providers/auth_providers.dart';
import 'package:market_space/features/listings/presentation/widgets/location_selector_sheet.dart';
import 'package:market_space/features/locations/presentation/providers/locations_providers.dart';
import 'package:market_space/features/maps/domain/entities/map_category_config.dart';
import 'package:market_space/shared/widgets/app_network_image.dart';

/// Dedicated 4-group Navigation Drawer for **Real Estate & Lands** (`real-estate`).
///
/// Group 1 — User Profile (avatar, name, location selector, buyer/seller switcher or join CTA)
/// Group 2 — Real Estate Tools (Live Viewings, Companies & Developers, Seller tools when active)
/// Group 3 — Deal One Navigation (Main Hub + other 5 sections)
/// Group 4 — Account & Support (Settings, Notifications, Help Center, Logout)
class RealEstateDrawer extends ConsumerWidget {
  final ValueChanged<String>? onRouteSelected;

  const RealEstateDrawer({super.key, this.onRouteSelected});

  static const String slug = MapCategoryRegistry.realEstateSlug;

  /// Preserved static item registry for [CategoryDrawerRegistry] compatibility.
  static List<DrawerItemConfig> items() => [
    ...buildBuyerReelsDrawerItems(slug),
    ...buildSellerReelsDrawerItems(slug),
    const DrawerItemConfig(
      id: 'drawer_re_favorites',
      labelAr: 'مفضلة العقارات',
      labelEn: 'Real Estate Favorites',
      icon: Icons.favorite_outline_rounded,
      routeName: RouteNames.realEstateFavoritesName,
      route: RouteNames.realEstateFavorites,
      categoryContext: slug,
      requiredCapability: NavigationCapability.none,
      visibilityRule: NavigationVisibilityRule.always,
      featureAvailable: true,
    ),
    const DrawerItemConfig(
      id: 'drawer_re_orders',
      labelAr: 'طلبات العقارات',
      labelEn: 'Real Estate Orders',
      icon: Icons.receipt_long_outlined,
      routeName: RouteNames.realEstateOrdersName,
      route: RouteNames.realEstateOrders,
      categoryContext: slug,
      requiredCapability: NavigationCapability.authenticated,
      visibilityRule: NavigationVisibilityRule.always,
      featureAvailable: true,
    ),
    DrawerItemConfig(
      id: 'drawer_re_create_listing',
      labelAr: 'إضافة عقار جديد',
      labelEn: 'Create Listing',
      icon: Icons.add_home_work_outlined,
      routeName: RouteNames.createListingName,
      queryParameters: const {'category': slug},
      route: RouteNames.createListingFor(slug),
      categoryContext: slug,
      requiredCapability: NavigationCapability.manageRealEstateListings,
      visibilityRule: NavigationVisibilityRule.sellerOnly,
      featureAvailable: true,
    ),
    DrawerItemConfig(
      id: 'drawer_re_listing_management',
      labelAr: 'إدارة العقارات',
      labelEn: 'Listing Management',
      icon: Icons.tune_rounded,
      routeName: RouteNames.sellerManagementName,
      pathParameters: const {'categorySlug': slug, 'mode': 'listings'},
      route: RouteNames.sellerManagementFor(slug, 'listings'),
      categoryContext: slug,
      requiredCapability: NavigationCapability.manageRealEstateListings,
      visibilityRule: NavigationVisibilityRule.sellerOnly,
      featureAvailable: true,
    ),
    const DrawerItemConfig(
      id: 'drawer_re_live_viewings',
      labelAr: 'المعاينات الحية',
      labelEn: 'Live Property Viewings',
      icon: Icons.live_tv_rounded,
      route: RouteNames.liveViewings,
      categoryContext: slug,
      visibilityRule: NavigationVisibilityRule.always,
      featureAvailable: true,
    ),
  ];

  void _closeDrawer(BuildContext context) {
    final scaffoldState = Scaffold.maybeOf(context);
    if (scaffoldState != null && scaffoldState.isDrawerOpen) {
      Navigator.of(context).pop();
    }
  }

  void _navigate(BuildContext context, String route, {bool replace = false}) {
    _closeDrawer(context);
    if (onRouteSelected != null) {
      onRouteSelected!(route);
      return;
    }
    if (replace || RouteNames.isShellBranchLocation(route)) {
      context.go(route);
    } else {
      context.push(route);
    }
  }

  void _openSettingsSafely(BuildContext context) {
    final hostContext = Scaffold.maybeOf(context)?.context ?? context;
    _closeDrawer(context);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (hostContext.mounted) {
        showProfileSettingsSheet(hostContext);
      }
    });
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final isDark = AppColors.isDark(context);
    final capabilities = ref.watch(accountCapabilitiesProvider);
    final session = ref.watch(sessionProvider);
    UserProfileEntity? profile;
    if (session.isAuthenticated) {
      try {
        profile = ref.watch(userProfileProvider).valueOrNull;
      } catch (_) {
        profile = null;
      }
    }
    final cachedName = session.isAuthenticated
        ? ref.watch(activeUserDisplayNameProvider)?.trim()
        : null;
    final userName = !session.isAuthenticated
        ? (isArabic ? 'مرحباً بك في ديل وان' : 'Welcome to Deal One')
        : (profile?.fullName.trim().isNotEmpty == true)
        ? profile!.fullName.trim()
        : (cachedName?.isNotEmpty == true)
        ? cachedName!
        : (isArabic ? 'مستخدم Deal One' : 'Deal One User');
    final avatarUrl = profile?.avatarUrl ?? capabilities.effectiveAccount?.logoUrl;

    final selectedGov = ref.watch(selectedGovernorateProvider);
    final selectedCity = ref.watch(selectedCityProvider);
    final locationLabel = selectedCity != null
        ? '${isArabic ? selectedGov?.nameAr ?? '' : selectedGov?.nameEn ?? ''} - ${isArabic ? selectedCity.nameAr : selectedCity.nameEn}'
        : selectedGov != null
        ? (isArabic ? selectedGov.nameAr : selectedGov.nameEn)
        : (isArabic ? 'تحديد الموقع' : 'Select Location');

    final isApprovedSeller = capabilities.canManageRealEstateListings;
    final modeOverride = ref.watch(realEstateModeOverrideProvider);
    final activeMode = isApprovedSeller
        ? (modeOverride ?? RealEstateUserMode.seller)
        : RealEstateUserMode.buyer;

    final screenWidth = MediaQuery.sizeOf(context).width;
    final drawerWidth = (screenWidth * 0.84).clamp(276.0, 356.0);

    return Drawer(
      key: const Key('deal_one_navigation_drawer_real-estate'),
      width: drawerWidth,
      backgroundColor: DealOneTokens.pageBgOf(context),
      child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.only(bottom: AppSpacing.xl),
          children: [
            // ===============================================================
            // GROUP 1 — User Profile
            // ===============================================================
            KeyedSubtree(
              key: const Key('drawer_account_header'),
              child: Container(
                key: const Key('real_estate_drawer_group_profile'),
              margin: const EdgeInsets.fromLTRB(
                AppSpacing.md,
                AppSpacing.sm,
                AppSpacing.md,
                AppSpacing.sm,
              ),
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                color: isDark ? AppColors.darkSurface : DealOneTokens.navy,
                borderRadius: AppRadii.lg,
                border: isDark
                    ? Border.all(color: AppColors.darkBorder)
                    : null,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      ClipOval(
                        child: Container(
                          width: 46,
                          height: 46,
                          color: Colors.white.withValues(alpha: 0.14),
                          child: avatarUrl != null && avatarUrl.isNotEmpty
                              ? AppNetworkImage(
                                  imageUrl: avatarUrl,
                                  width: 46,
                                  height: 46,
                                  variantSize: ImageVariantSize.thumbnail,
                                  fit: BoxFit.cover,
                                  errorWidget: const Icon(
                                    Icons.person_rounded,
                                    color: Colors.white,
                                    size: 26,
                                  ),
                                )
                              : const Icon(
                                  Icons.person_rounded,
                                  color: Colors.white,
                                  size: 26,
                                ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              userName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 3),
                            InkWell(
                              key: const Key('real_estate_drawer_change_location'),
                              onTap: () => showLocationSelectorSheet(context, ref),
                              borderRadius: BorderRadius.circular(8),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(
                                    Icons.location_on_rounded,
                                    size: 14,
                                    color: DealOneTokens.amberWarm,
                                  ),
                                  const SizedBox(width: 4),
                                  Flexible(
                                    child: Text(
                                      locationLabel,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        color: Colors.white.withValues(
                                          alpha: 0.85,
                                        ),
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    isArabic ? '• تغيير' : '• Change',
                                    style: const TextStyle(
                                      color: DealOneTokens.amberWarm,
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 12),

                  if (!session.isAuthenticated)
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        key: const Key('drawer_guest_signin_btn'),
                        onPressed: () => _navigate(context, RouteNames.login),
                        icon: const Icon(Icons.login_rounded, size: 18),
                        label: Text(isArabic ? 'تسجيل الدخول' : 'Sign In'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor: DealOneTokens.navy,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      ),
                    )
                  else if (isApprovedSeller)
                    // [كمشتري | كبائع] Mode Switcher for verified Real Estate sellers
                    Container(
                      key: const Key('real_estate_role_mode_switcher'),
                      padding: const EdgeInsets.all(3),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.10),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: _ModePill(
                              key: const Key('real_estate_mode_buyer'),
                              label: isArabic ? 'كمشتري' : 'As Buyer',
                              selected: activeMode == RealEstateUserMode.buyer,
                              onTap: () {
                                ref
                                    .read(
                                      realEstateModeOverrideProvider.notifier,
                                    )
                                    .state = RealEstateUserMode.buyer;
                                _navigate(context, RouteNames.realEstate);
                              },
                            ),
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: _ModePill(
                              key: const Key('real_estate_mode_seller'),
                              label: isArabic ? 'كبائع' : 'As Seller',
                              selected: activeMode == RealEstateUserMode.seller,
                              onTap: () {
                                ref
                                    .read(
                                      realEstateModeOverrideProvider.notifier,
                                    )
                                    .state = RealEstateUserMode.seller;
                                _navigate(
                                  context,
                                  RouteNames.sellerCenterTabFor(
                                    sectionSlug: slug,
                                    tab: 0,
                                  ),
                                );
                              },
                            ),
                          ),
                        ],
                      ),
                    )
                  else
                    // Join as Real Estate Seller CTA for buyer-only accounts
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        key: const Key('real_estate_drawer_join_seller'),
                        onPressed: () => _navigate(
                          context,
                          RouteNames.sectionOnboardingFor(slug),
                        ),
                        icon: const Icon(Icons.storefront_rounded, size: 17),
                        label: Text(
                          isArabic
                              ? 'انضم كتاجر عقارات'
                              : 'Join as Real Estate Seller',
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: DealOneTokens.amberWarm,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(vertical: 9),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              ),
            ),

            // ===============================================================
            // GROUP 2 — Real Estate Tools
            // ===============================================================
            _DrawerGroupHeader(
              key: const Key('real_estate_drawer_group_tools'),
              title: isArabic ? 'أدوات العقارات' : 'Real Estate Tools',
              icon: Icons.home_work_outlined,
            ),
            _DrawerTile(
              key: const Key('drawer_tool_explore'),
              icon: Icons.explore_outlined,
              label: isArabic
                  ? 'استكشف العقارات (جولات • مشاريع • لقطة)'
                  : 'Explore (Reels • Projects • Deals)',
              onTap: () => _navigate(context, RouteNames.realEstateExplore),
            ),
            _DrawerTile(
              key: const Key('drawer_tool_live_viewings'),
              icon: Icons.live_tv_rounded,
              label: isArabic ? 'المعاينات الحية' : 'Live Viewings',
              onTap: () => _navigate(context, RouteNames.liveViewings),
            ),
            _DrawerTile(
              key: const Key('drawer_tool_developers'),
              icon: Icons.apartment_rounded,
              label: isArabic
                  ? 'الشركات والمطورين العقاريين'
                  : 'Real Estate Companies & Developers',
              onTap: () => _navigate(context, RouteNames.realEstateDevelopers),
            ),
            if (activeMode == RealEstateUserMode.buyer) ...[
              _DrawerTile(
                key: const Key('drawer_re_buyer_favorites'),
                icon: Icons.favorite_outline_rounded,
                label: isArabic ? 'المفضلة العقارية' : 'Real Estate Favorites',
                onTap: () => _navigate(context, RouteNames.realEstateFavorites),
              ),
              _DrawerTile(
                key: const Key('drawer_re_buyer_compare'),
                icon: Icons.compare_arrows_rounded,
                label: isArabic
                    ? 'العقارات المحفوظة للمقارنة'
                    : 'Compare Properties',
                onTap: () => _navigate(context, RouteNames.compare),
              ),
              _DrawerTile(
                key: const Key('drawer_re_buyer_recently_viewed'),
                icon: Icons.history_rounded,
                label: isArabic ? 'سجل المشاهدة' : 'Recently Viewed',
                onTap: () =>
                    _navigate(context, RouteNames.realEstateRecentlyViewed),
              ),
              _DrawerTile(
                key: const Key('drawer_re_buyer_search_request'),
                icon: Icons.manage_search_rounded,
                label: isArabic
                    ? 'طلبات البحث العقاري'
                    : 'Property Search Requests',
                onTap: () => _navigate(context, RouteNames.realEstateOrders),
              ),
              _DrawerTile(
                key: const Key('drawer_re_buyer_offers'),
                icon: Icons.request_quote_outlined,
                label: isArabic
                    ? 'عروض الأسعار والتفاوض'
                    : 'Offers & Negotiations',
                onTap: () =>
                    _navigate(context, RouteNames.buyerTransactionCenter),
              ),
              _DrawerTile(
                key: const Key('drawer_re_buyer_contracts'),
                icon: Icons.description_outlined,
                label: isArabic
                    ? 'العقود والمستندات'
                    : 'Contracts & Documents',
                onTap: () => _navigate(context, RouteNames.realEstateContracts),
              ),
              _DrawerTile(
                key: const Key('drawer_re_buyer_transactions'),
                icon: Icons.receipt_long_outlined,
                label: isArabic ? 'سجل المعاملات' : 'Transactions History',
                onTap: () =>
                    _navigate(context, RouteNames.realEstateTransactions),
              ),
              _DrawerTile(
                key: const Key('drawer_re_buyer_support'),
                icon: Icons.support_agent_rounded,
                label: isArabic ? 'الدعم الفني' : 'Technical Support',
                onTap: () => _navigate(context, RouteNames.realEstateSupport),
              ),
            ],
            if (isApprovedSeller && activeMode == RealEstateUserMode.seller) ...[
              _DrawerTile(
                key: const Key('drawer_item_drawer_re_create_listing'),
                icon: Icons.add_home_work_outlined,
                label: isArabic ? 'إضافة عقار جديد' : 'Add Property',
                onTap: () => _navigate(context, RouteNames.createListingFor(slug)),
              ),
              _DrawerTile(
                key: const Key('drawer_item_drawer_re_listing_management'),
                icon: Icons.tune_rounded,
                label: isArabic ? 'إدارة العقارات' : 'Manage Listings',
                onTap: () => _navigate(
                  context,
                  RouteNames.sellerManagementFor(slug, 'listings'),
                ),
              ),
            ],

            const Divider(height: 18, indent: 16, endIndent: 16),

            // ===============================================================
            // GROUP 3 — Deal One Navigation
            // ===============================================================
            KeyedSubtree(
              key: const Key('drawer_category_switcher_section'),
              child: _DrawerGroupHeader(
                key: const Key('real_estate_drawer_group_navigation'),
                title: isArabic ? 'أقسام ديل وان' : 'Deal One Navigation',
                icon: Icons.explore_outlined,
              ),
            ),
            _DrawerTile(
              key: const Key('drawer_nav_main_hub'),
              icon: Icons.home_outlined,
              label: isArabic
                  ? 'العودة إلى الرئيسية العامة لـ Deal One'
                  : 'Back to Deal One Main Hub',
              onTap: () => _navigate(context, RouteNames.root, replace: true),
            ),
            _DrawerTile(
              key: const Key('drawer_category_cars'),
              icon: Icons.directions_car_outlined,
              label: isArabic ? 'السيارات' : 'Cars',
              onTap: () => _navigate(context, RouteNames.cars, replace: true),
            ),
            _DrawerTile(
              key: const Key('drawer_category_building-materials'),
              icon: Icons.construction_outlined,
              label: isArabic ? 'مواد البناء' : 'Building Materials',
              onTap: () => _navigate(
                context,
                RouteNames.buildingMaterials,
                replace: true,
              ),
            ),
            _DrawerTile(
              key: const Key('drawer_category_services'),
              icon: Icons.engineering_outlined,
              label: isArabic ? 'الخدمات' : 'Services',
              onTap: () =>
                  _navigate(context, RouteNames.homeServices, replace: true),
            ),
            _DrawerTile(
              key: const Key('drawer_category_home-appliances'),
              icon: Icons.kitchen_outlined,
              label: isArabic ? 'الأجهزة المنزلية' : 'Home Appliances',
              onTap: () =>
                  _navigate(context, RouteNames.homeAppliances, replace: true),
            ),
            _DrawerTile(
              key: const Key('drawer_category_fashion'),
              icon: Icons.checkroom_outlined,
              label: isArabic ? 'الأزياء والإكسسوارات' : 'Fashion & Accessories',
              onTap: () => _navigate(
                context,
                RouteNames.fashion,
                replace: true,
              ),
            ),

            const Divider(height: 18, indent: 16, endIndent: 16),

            // ===============================================================
            // GROUP 4 — Account & Support
            // ===============================================================
            _DrawerGroupHeader(
              key: const Key('real_estate_drawer_group_account'),
              title: isArabic ? 'الحساب والدعم' : 'Account & Support',
              icon: Icons.manage_accounts_outlined,
            ),
            _DrawerTile(
              key: const Key('drawer_account_settings'),
              icon: Icons.settings_outlined,
              label: isArabic ? 'إعدادات الحساب' : 'Account Settings',
              onTap: () => _openSettingsSafely(context),
            ),
            _DrawerTile(
              key: const Key('drawer_account_notifications'),
              icon: Icons.notifications_none_rounded,
              label: isArabic ? 'الإشعارات' : 'Notifications',
              onTap: () => _navigate(context, RouteNames.globalNotifications),
            ),
            _DrawerTile(
              key: const Key('drawer_account_help'),
              icon: Icons.help_outline_rounded,
              label: isArabic ? 'مركز المساعدة' : 'Help Center',
              onTap: () => _navigate(context, RouteNames.helpCenter),
            ),
            if (session.isAuthenticated)
              _DrawerTile(
                key: const Key('drawer_account_logout'),
                icon: Icons.logout_rounded,
                label: isArabic ? 'تسجيل الخروج' : 'Sign Out',
                isDestructive: true,
                onTap: () async {
                  final router = GoRouter.maybeOf(context);
                  _closeDrawer(context);
                  await ref.read(authControllerProvider.notifier).logout();
                  router?.go(RouteNames.signUp);
                },
              ),
          ],
        ),
      ),
    );
  }
}

class _ModePill extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _ModePill({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? DealOneTokens.amberWarm : Colors.transparent,
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 8),
          child: Text(
            label,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: Colors.white,
              fontSize: 12.5,
              fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }
}

class _DrawerGroupHeader extends StatelessWidget {
  final String title;
  final IconData icon;

  const _DrawerGroupHeader({
    super.key,
    required this.title,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
      child: Row(
        children: [
          Icon(icon, size: 16, color: AppColors.textMutedOf(context)),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                color: AppColors.textMutedOf(context),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DrawerTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool isDestructive;

  const _DrawerTile({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
    this.isDestructive = false,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = AppColors.isDark(context);
    final fg = isDestructive
        ? const Color(0xFFEF4444)
        : (isDark ? AppColors.darkTextPrimary : DealOneDesignColors.navy);

    return ListTile(
      dense: true,
      visualDensity: const VisualDensity(vertical: -1),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16),
      leading: Icon(icon, size: 20, color: fg),
      title: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontSize: 13.5,
          fontWeight: FontWeight.w600,
          color: fg,
        ),
      ),
      onTap: onTap,
    );
  }
}
