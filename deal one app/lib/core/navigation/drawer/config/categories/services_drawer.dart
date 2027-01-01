import 'package:market_space/core/navigation/drawer/config/shared_reels_drawer_sections.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:market_space/core/design_system/deal_one_design_tokens.dart';
import 'package:market_space/core/navigation/domain/account_capabilities.dart';
import 'package:market_space/core/navigation/drawer/models/drawer_item_config.dart';
import 'package:market_space/core/navigation/drawer/providers/drawer_badge_providers.dart';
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

/// Dedicated Buyer / Seller Section Drawer for **Engineering Services** (`services`).
///
/// Strict separation between:
/// - Buyer Section Drawer (11 items including Switch to Seller Mode)
/// - Seller Section Drawer (13 items including Switch to Buyer Mode, gated by RBAC)
class ServicesDrawer extends ConsumerWidget {
  final ValueChanged<String>? onRouteSelected;

  const ServicesDrawer({super.key, this.onRouteSelected});

  static const String slug = MapCategoryRegistry.servicesSlug;

  /// Preserved static item registry for [CategoryDrawerRegistry] compatibility.
  static List<DrawerItemConfig> items() => [
    ...buildBuyerReelsDrawerItems(slug),
    ...buildSellerReelsDrawerItems(slug),
    const DrawerItemConfig(
      id: 'drawer_srv_favorites',
      labelAr: 'المفضلة',
      labelEn: 'Favorites',
      icon: Icons.favorite_outline_rounded,
      routeName: RouteNames.homeServicesFavoritesName,
      route: RouteNames.homeServicesFavorites,
      categoryContext: slug,
      requiredCapability: NavigationCapability.none,
      visibilityRule: NavigationVisibilityRule.always,
      featureAvailable: true,
    ),
    DrawerItemConfig(
      id: 'drawer_srv_booking_history',
      labelAr: 'المواعيد والاستشارات',
      labelEn: 'Appointments & Consultations',
      icon: Icons.calendar_month_outlined,
      routeName: RouteNames.activityHubName,
      queryParameters: const {'tab': 'bookings', 'category': slug},
      route: RouteNames.activityHubFor(tab: 'bookings', categorySlug: slug),
      categoryContext: slug,
      requiredCapability: NavigationCapability.authenticated,
      visibilityRule: NavigationVisibilityRule.always,
      featureAvailable: true,
    ),
    const DrawerItemConfig(
      id: 'drawer_srv_transactions',
      labelAr: 'سجل المعاملات',
      labelEn: 'Transaction History',
      icon: Icons.receipt_long_outlined,
      routeName: RouteNames.buyerTransactionCenterName,
      route: RouteNames.buyerTransactionCenter,
      categoryContext: slug,
      requiredCapability: NavigationCapability.authenticated,
      visibilityRule: NavigationVisibilityRule.always,
      featureAvailable: true,
    ),
    DrawerItemConfig(
      id: 'drawer_srv_create_service',
      labelAr: 'إضافة خدمة جديدة',
      labelEn: 'Create Service',
      icon: Icons.add_circle_outline_rounded,
      routeName: RouteNames.createListingName,
      queryParameters: const {'category': slug, 'kind': 'service'},
      route: RouteNames.createListingFor(slug, listingKind: 'service'),
      categoryContext: slug,
      requiredCapability: NavigationCapability.manageEngineeringServices,
      visibilityRule: NavigationVisibilityRule.sellerOnly,
      featureAvailable: true,
    ),
    DrawerItemConfig(
      id: 'drawer_srv_incoming_requests',
      labelAr: 'طلبات الخدمة الواردة',
      labelEn: 'Incoming Service Requests',
      icon: Icons.inbox_outlined,
      routeName: RouteNames.engineeringSellerRequestsName,
      route: RouteNames.engineeringSellerRequests,
      categoryContext: slug,
      requiredCapability: NavigationCapability.manageEngineeringServices,
      visibilityRule: NavigationVisibilityRule.sellerOnly,
      featureAvailable: true,
      badgeProvider: drawerIncomingServiceRequestsCountProvider,
      badgeKey: 'incoming_bookings_services',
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

  void _openLocationSafely(BuildContext context, WidgetRef ref) {
    final hostContext = Scaffold.maybeOf(context)?.context ?? context;
    _closeDrawer(context);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (hostContext.mounted) {
        showLocationSelectorSheet(hostContext, ref);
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
    final avatarUrl =
        profile?.avatarUrl ?? capabilities.effectiveAccount?.logoUrl;

    final selectedGov = ref.watch(selectedGovernorateProvider);
    final selectedCity = ref.watch(selectedCityProvider);
    final locationLabel = selectedCity != null
        ? '${isArabic ? selectedGov?.nameAr ?? '' : selectedGov?.nameEn ?? ''} - ${isArabic ? selectedCity.nameAr : selectedCity.nameEn}'
        : selectedGov != null
            ? (isArabic ? selectedGov.nameAr : selectedGov.nameEn)
            : (isArabic ? 'تحديد الموقع' : 'Select Location');

    final isApprovedSeller = capabilities.canManageEngineeringServices;
    final modeOverride = ref.watch(engineeringServicesModeOverrideProvider);
    final activeMode = isApprovedSeller
        ? (modeOverride ?? RealEstateUserMode.seller)
        : RealEstateUserMode.buyer;
    final isSellerMode =
        isApprovedSeller && activeMode == RealEstateUserMode.seller;

    final screenWidth = MediaQuery.sizeOf(context).width;
    final drawerWidth = (screenWidth * 0.84).clamp(276.0, 356.0);
    final currentPath = GoRouter.maybeOf(context)
            ?.routerDelegate
            .currentConfiguration
            .uri
            .path ??
        '';
    bool isRouteActive(String route) =>
        currentPath.isNotEmpty && currentPath == route;

    return Drawer(
      key: const Key('deal_one_navigation_drawer_services'),
      width: drawerWidth,
      backgroundColor: DealOneTokens.pageBgOf(context),
      child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.only(bottom: AppSpacing.xl * 1.5),
          children: [
            // ===============================================================
            // HEADER — User Profile & Buyer/Seller Mode Switcher
            // ===============================================================
            KeyedSubtree(
              key: const Key('drawer_account_header'),
              child: Container(
                key: const Key('services_drawer_header'),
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
                                      Icons.engineering_rounded,
                                      color: Colors.white,
                                      size: 24,
                                    ),
                                  )
                                : const Icon(
                                    Icons.engineering_rounded,
                                    color: Colors.white,
                                    size: 24,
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
                              const SizedBox(height: 4),
                              Wrap(
                                spacing: 6,
                                runSpacing: 4,
                                children: [
                                  _HeaderBadge(
                                    key: const Key('services_drawer_mode_badge'),
                                    label: isSellerMode
                                        ? (isArabic ? 'وضع مقدم الخدمة' : 'Provider Mode')
                                        : (isArabic ? 'وضع المشتري' : 'Buyer Mode'),
                                    highlight: !isSellerMode,
                                  ),
                                  _HeaderBadge(
                                    key: const Key('services_drawer_section_badge'),
                                    label: isArabic
                                        ? 'الخدمات الهندسية'
                                        : 'Engineering Services',
                                  ),
                                ],
                              ),
                              const SizedBox(height: 5),
                              InkWell(
                                key: const Key(
                                  'services_drawer_change_location',
                                ),
                                onTap: () => _openLocationSafely(context, ref),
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
                      Container(
                        key: const Key('services_role_mode_switcher'),
                        padding: const EdgeInsets.all(3),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.10),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: _ModePill(
                                key: const Key('services_mode_buyer'),
                                label: isArabic ? 'كمشتري' : 'As Buyer',
                                selected: !isSellerMode,
                                onTap: () {
                                  ref
                                      .read(
                                        engineeringServicesModeOverrideProvider
                                            .notifier,
                                      )
                                      .state = RealEstateUserMode.buyer;
                                  _navigate(
                                    context,
                                    RouteNames.homeServices,
                                    replace: true,
                                  );
                                },
                              ),
                            ),
                            const SizedBox(width: 4),
                            Expanded(
                              child: _ModePill(
                                key: const Key('services_mode_seller'),
                                label: isArabic ? 'كمقدم خدمة' : 'As Provider',
                                selected: isSellerMode,
                                onTap: () {
                                  ref
                                      .read(
                                        engineeringServicesModeOverrideProvider
                                            .notifier,
                                      )
                                      .state = RealEstateUserMode.seller;
                                  _navigate(
                                    context,
                                    RouteNames.engineeringSellerDashboard,
                                    replace: true,
                                  );
                                },
                              ),
                            ),
                          ],
                        ),
                      )
                    else
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          key: const Key('services_drawer_join_seller'),
                          onPressed: () => _navigate(
                            context,
                            RouteNames.sectionOnboardingFor(slug),
                          ),
                          icon: const Icon(Icons.engineering_rounded, size: 17),
                          label: Text(
                            isArabic
                                ? 'انضم كمقدم خدمات هندسية'
                                : 'Join as Engineering Provider',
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
            // SECTION ITEMS — Buyer Mode vs Seller Mode
            // ===============================================================
            if (!isSellerMode) ...[
              // Group 1 — حسابي (My Account)
              _DrawerGroupHeader(
                key: const Key('services_drawer_buyer_account_group'),
                title: isArabic ? 'حسابي' : 'My Account',
                icon: Icons.person_outline_rounded,
              ),
              _DrawerTile(
                key: const Key('services_buyer_profile'),
                icon: Icons.person_outline_rounded,
                label: isArabic ? 'الملف الشخصي' : 'Profile',
                isActive: isRouteActive(RouteNames.engineeringProfile),
                onTap: () => _navigate(context, RouteNames.engineeringProfile),
              ),
              _DrawerTile(
                key: const Key('services_buyer_addresses'),
                icon: Icons.location_on_outlined,
                label: isArabic ? 'عناويني ومواقعي' : 'Addresses & Locations',
                isActive: isRouteActive(RouteNames.engineeringSavedLocations),
                onTap: () =>
                    _navigate(context, RouteNames.engineeringSavedLocations),
              ),
              _DrawerTile(
                key: const Key('services_buyer_favorites'),
                icon: Icons.favorite_outline_rounded,
                label: isArabic ? 'المفضلة' : 'Favorites',
                isActive: isRouteActive(RouteNames.engineeringFavorites),
                onTap: () =>
                    _navigate(context, RouteNames.engineeringFavorites),
              ),

              const Divider(height: 16, indent: 16, endIndent: 16),

              // Group 2 — إدارة التعاملات (Transaction Management)
              _DrawerGroupHeader(
                key: const Key('services_drawer_buyer_transactions_group'),
                title: isArabic ? 'إدارة التعاملات' : 'Transaction Management',
                icon: Icons.receipt_long_outlined,
              ),
              _DrawerTile(
                key: const Key('services_buyer_transactions'),
                icon: Icons.receipt_long_outlined,
                label: isArabic ? 'سجل التعاملات' : 'Transaction History',
                isActive: isRouteActive(RouteNames.engineeringTransactions),
                onTap: () =>
                    _navigate(context, RouteNames.engineeringTransactions),
              ),
              _DrawerTile(
                key: const Key('services_buyer_projects'),
                icon: Icons.architecture_rounded,
                label: isArabic ? 'مشاريعي الهندسية' : 'My Engineering Projects',
                isActive: isRouteActive(RouteNames.engineeringProjects),
                onTap: () =>
                    _navigate(context, RouteNames.engineeringProjects),
              ),
              _DrawerTile(
                key: const Key('services_buyer_appointments'),
                icon: Icons.calendar_month_outlined,
                label: isArabic
                    ? 'المعاينات والمواعيد'
                    : 'Inspections & Appointments',
                isActive: isRouteActive(RouteNames.engineeringAppointments),
                onTap: () =>
                    _navigate(context, RouteNames.engineeringAppointments),
              ),
              _DrawerTile(
                key: const Key('services_buyer_agreements'),
                icon: Icons.description_outlined,
                label: isArabic
                    ? 'الاتفاقات والمستندات'
                    : 'Agreements & Documents',
                isActive: isRouteActive(RouteNames.engineeringDocuments),
                onTap: () =>
                    _navigate(context, RouteNames.engineeringDocuments),
              ),
              _DrawerTile(
                key: const Key('services_buyer_comparison'),
                icon: Icons.compare_arrows_rounded,
                label: isArabic ? 'مقارنة الخدمات' : 'Service Comparison',
                isActive: isRouteActive(RouteNames.engineeringComparison),
                onTap: () =>
                    _navigate(context, RouteNames.engineeringComparison),
              ),
              _DrawerTile(
                key: const Key('services_buyer_reviews'),
                icon: Icons.star_outline_rounded,
                label: isArabic ? 'تقييماتي ومراجعاتي' : 'My Reviews',
                isActive: isRouteActive(RouteNames.engineeringReviews),
                onTap: () => _navigate(context, RouteNames.engineeringReviews),
              ),

              const Divider(height: 16, indent: 16, endIndent: 16),

              // Group 3 — إدارة مشاريعي (My Projects Management)
              _DrawerGroupHeader(
                key: const Key('services_drawer_buyer_projects_group'),
                title: isArabic ? 'إدارة مشاريعي' : 'My Projects Management',
                icon: Icons.engineering_outlined,
              ),
              _DrawerTile(
                key: const Key('services_buyer_project_budget'),
                icon: Icons.account_balance_wallet_outlined,
                label: isArabic
                    ? 'ميزانية وتكاليف مشاريعي'
                    : 'Project Budgets & Costs',
                isActive: isRouteActive(RouteNames.engineeringProjectBudget),
                onTap: () =>
                    _navigate(context, RouteNames.engineeringProjectBudget),
              ),
              _DrawerTile(
                key: const Key('services_buyer_project_library'),
                icon: Icons.folder_copy_outlined,
                label: isArabic ? 'مكتبتي الهندسية' : 'My Engineering Library',
                isActive: isRouteActive(RouteNames.engineeringProjectLibrary),
                onTap: () =>
                    _navigate(context, RouteNames.engineeringProjectLibrary),
              ),

              const Divider(height: 16, indent: 16, endIndent: 16),

              // Group 4 — المساعدة والإعدادات (Help & Settings)
              _DrawerGroupHeader(
                key: const Key('services_drawer_buyer_settings_group'),
                title: isArabic ? 'المساعدة والإعدادات' : 'Help & Settings',
                icon: Icons.settings_outlined,
              ),
              _DrawerTile(
                key: const Key('services_buyer_support'),
                icon: Icons.support_agent_rounded,
                label: isArabic ? 'الدعم والمساعدة' : 'Support & Help',
                isActive: isRouteActive(RouteNames.engineeringSupport),
                onTap: () => _navigate(context, RouteNames.engineeringSupport),
              ),
              _DrawerTile(
                key: const Key('services_buyer_disputes'),
                icon: Icons.gavel_rounded,
                label: isArabic ? 'النزاعات والشكاوى' : 'Disputes & Complaints',
                isActive: isRouteActive(RouteNames.engineeringDisputes),
                onTap: () => _navigate(context, RouteNames.engineeringDisputes),
              ),
              _DrawerTile(
                key: const Key('services_buyer_section_settings'),
                icon: Icons.tune_rounded,
                label: isArabic ? 'إعدادات القسم' : 'Section Settings',
                isActive: isRouteActive(RouteNames.engineeringSettings),
                onTap: () =>
                    _navigate(context, RouteNames.engineeringSettings),
              ),
              _DrawerTile(
                key: const Key('services_buyer_notification_settings'),
                icon: Icons.notifications_none_rounded,
                label: isArabic ? 'إعدادات الإشعارات' : 'Notification Settings',
                isActive:
                    isRouteActive(RouteNames.engineeringNotificationSettings),
                onTap: () => _navigate(
                  context,
                  RouteNames.engineeringNotificationSettings,
                ),
              ),
              _DrawerTile(
                key: const Key('services_buyer_security'),
                icon: Icons.shield_outlined,
                label: isArabic ? 'الأمان والخصوصية' : 'Security & Privacy',
                isActive: isRouteActive(RouteNames.engineeringSecurity),
                onTap: () => _navigate(context, RouteNames.engineeringSecurity),
              ),

              const Divider(height: 16, indent: 16, endIndent: 16),

              // Group 5 — تبديل الوضع (Mode Switch)
              _DrawerGroupHeader(
                key: const Key('services_drawer_buyer_mode_group'),
                title: isArabic ? 'تبديل الوضع' : 'Mode Switch',
                icon: Icons.swap_horiz_rounded,
              ),
              _DrawerTile(
                key: const Key('services_buyer_switch_to_seller'),
                icon: Icons.swap_horiz_rounded,
                label: isArabic
                    ? 'التحويل إلى وضع البائع'
                    : 'Switch to Seller Mode',
                onTap: () {
                  if (isApprovedSeller) {
                    ref
                        .read(engineeringServicesModeOverrideProvider.notifier)
                        .state = RealEstateUserMode.seller;
                    _navigate(
                      context,
                      RouteNames.engineeringSellerDashboard,
                      replace: true,
                    );
                  } else {
                    _navigate(context, RouteNames.sectionOnboardingFor(slug));
                  }
                },
              ),
            ] else ...[
              _DrawerGroupHeader(
                key: const Key('services_drawer_seller_group'),
                title: isArabic ? 'أدوات مقدم الخدمة' : 'Engineering Provider Menu',
                icon: Icons.engineering_outlined,
              ),
              _DrawerTile(
                key: const Key('services_seller_professional_profile'),
                icon: Icons.badge_outlined,
                label: isArabic ? 'الملف المهني' : 'Professional Profile',
                onTap: () => _navigate(context, RouteNames.profile),
              ),
              _DrawerTile(
                key: const Key('services_seller_office_profile'),
                icon: Icons.business_outlined,
                label: isArabic
                    ? 'ملف المكتب / الشركة'
                    : 'Office / Company Profile',
                onTap: () => _navigate(context, RouteNames.businessCenter),
              ),
              _DrawerTile(
                key: const Key('services_seller_specialties'),
                icon: Icons.verified_outlined,
                label: isArabic
                    ? 'التخصصات والاعتمادات'
                    : 'Specialties & Credentials',
                onTap: () => _navigate(context, RouteNames.sellerVerification),
              ),
              _DrawerTile(
                key: const Key('services_seller_portfolio'),
                icon: Icons.collections_bookmark_outlined,
                label: isArabic ? 'معرض الأعمال' : 'Portfolio',
                onTap: () => _navigate(
                  context,
                  RouteNames.sellerManagementFor(slug, 'services'),
                ),
              ),
              _DrawerTile(
                key: const Key('services_seller_team'),
                icon: Icons.groups_outlined,
                label: isArabic ? 'إدارة الفريق' : 'Team Management',
                onTap: () => _navigate(context, RouteNames.businessCenter),
              ),
              _DrawerTile(
                key: const Key('services_seller_availability'),
                icon: Icons.schedule_rounded,
                label: isArabic
                    ? 'التوافر والمواعيد'
                    : 'Availability & Appointments',
                onTap: () => _navigate(
                  context,
                  RouteNames.activityHubFor(tab: 'bookings', categorySlug: slug),
                ),
              ),
              _DrawerTile(
                key: const Key('services_seller_coverage'),
                icon: Icons.map_outlined,
                label: isArabic ? 'النطاق الجغرافي' : 'Geographic Coverage',
                onTap: () => _openLocationSafely(context, ref),
              ),
              _DrawerTile(
                key: const Key('services_seller_reviews'),
                icon: Icons.star_outline_rounded,
                label: isArabic ? 'التقييمات' : 'Reviews',
                onTap: () => _navigate(context, RouteNames.myActivity),
              ),
              _DrawerTile(
                key: const Key('services_seller_analytics'),
                icon: Icons.insights_rounded,
                label: isArabic ? 'التحليلات والتقارير' : 'Analytics & Reports',
                onTap: () => _navigate(
                  context,
                  RouteNames.engineeringSellerDashboard,
                  replace: true,
                ),
              ),
              _DrawerTile(
                key: const Key('services_seller_business_settings'),
                icon: Icons.settings_outlined,
                label: isArabic ? 'إعدادات النشاط' : 'Business Settings',
                onTap: () => _openSettingsSafely(context),
              ),
              _DrawerTile(
                key: const Key('services_seller_support'),
                icon: Icons.support_agent_rounded,
                label: isArabic ? 'الدعم الفني' : 'Support',
                onTap: () => _navigate(context, RouteNames.helpCenter),
              ),
              _DrawerTile(
                key: const Key('services_seller_notification_settings'),
                icon: Icons.notifications_none_rounded,
                label: isArabic ? 'إعدادات الإشعارات' : 'Notification Settings',
                onTap: () =>
                    _navigate(context, RouteNames.globalNotifications),
              ),
              _DrawerTile(
                key: const Key('services_seller_switch_to_buyer'),
                icon: Icons.swap_horiz_rounded,
                label: isArabic
                    ? 'التبديل إلى وضع المشتري'
                    : 'Switch to Buyer Mode',
                onTap: () {
                  ref
                      .read(engineeringServicesModeOverrideProvider.notifier)
                      .state = RealEstateUserMode.buyer;
                  _navigate(
                    context,
                    RouteNames.homeServices,
                    replace: true,
                  );
                },
              ),
            ],

            const Divider(height: 18, indent: 16, endIndent: 16),

            // ===============================================================
            // DEAL ONE NAVIGATION
            // ===============================================================
            KeyedSubtree(
              key: const Key('drawer_category_switcher_section'),
              child: _DrawerGroupHeader(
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
              key: const Key('drawer_category_real-estate'),
              icon: Icons.apartment_outlined,
              label: isArabic ? 'العقارات والأراضي' : 'Real Estate & Lands',
              onTap: () =>
                  _navigate(context, RouteNames.realEstate, replace: true),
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
              key: const Key('drawer_category_home-appliances'),
              icon: Icons.chair_outlined,
              label: isArabic ? 'الأجهزة والديكور' : 'Appliances & Decor',
              onTap: () =>
                  _navigate(context, RouteNames.homeAppliances, replace: true),
            ),
            _DrawerTile(
              key: const Key('drawer_category_cars'),
              icon: Icons.directions_car_outlined,
              label: isArabic ? 'السيارات والصيانة' : 'Cars & Maintenance',
              onTap: () => _navigate(context, RouteNames.cars, replace: true),
            ),
            _DrawerTile(
              key: const Key('drawer_category_fashion'),
              icon: Icons.checkroom_outlined,
              label: isArabic ? 'الأزياء والإكسسوارات' : 'Fashion & Accessories',
              onTap: () =>
                  _navigate(context, RouteNames.fashion, replace: true),
            ),

            if (session.isAuthenticated) ...[
              const Divider(height: 18, indent: 16, endIndent: 16),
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

class _HeaderBadge extends StatelessWidget {
  final String label;
  final bool highlight;

  const _HeaderBadge({
    super.key,
    required this.label,
    this.highlight = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: highlight
            ? DealOneTokens.amberWarm.withValues(alpha: 0.20)
            : Colors.white.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(
          color: highlight
              ? DealOneTokens.amberWarm.withValues(alpha: 0.55)
              : Colors.white.withValues(alpha: 0.18),
        ),
      ),
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          color: highlight ? DealOneTokens.amberWarm : Colors.white,
          fontSize: 10.5,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _DrawerTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool isDestructive;
  final bool isActive;

  const _DrawerTile({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
    this.isDestructive = false,
    this.isActive = false,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = AppColors.isDark(context);
    final fg = isDestructive
        ? const Color(0xFFEF4444)
        : isActive
            ? DealOneTokens.amberWarm
            : (isDark ? AppColors.darkTextPrimary : DealOneDesignColors.navy);

    return Container(
      margin: isActive
          ? const EdgeInsets.symmetric(horizontal: 8, vertical: 1)
          : EdgeInsets.zero,
      decoration: isActive
          ? BoxDecoration(
              color: DealOneTokens.amberWarm.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            )
          : null,
      child: ListTile(
        dense: true,
        visualDensity: const VisualDensity(vertical: -1),
        contentPadding: EdgeInsets.symmetric(horizontal: isActive ? 12 : 16),
        leading: Icon(icon, size: 20, color: fg),
        title: Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 13.5,
            fontWeight: isActive ? FontWeight.w800 : FontWeight.w600,
            color: fg,
          ),
        ),
        onTap: onTap,
      ),
    );
  }
}
