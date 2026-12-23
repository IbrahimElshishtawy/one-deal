import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:market_space/core/design_system/deal_one_design_tokens.dart';
import 'package:market_space/core/navigation/presentation/widgets/deal_one_curved_nav_bar.dart';
import 'package:market_space/core/navigation/presentation/widgets/deal_one_navigation_shell.dart';
import 'package:market_space/core/navigation/providers/section_navigation_provider.dart';
import 'package:market_space/core/routing/route_names.dart';
import 'package:market_space/features/appliances_decor/application/providers/electronics_decor_config_provider.dart';
import 'package:market_space/features/appliances_decor/presentation/screens/appliances_orders_screen.dart';
import 'package:market_space/features/appliances_decor/seller_studio/presentation/widgets/appliances_studio_more_tab.dart';
import 'package:market_space/features/appliances_decor/seller_studio/presentation/widgets/appliances_studio_overview_tab.dart';
import 'package:market_space/features/appliances_decor/seller_studio/presentation/widgets/appliances_studio_products_tab.dart';
import 'package:market_space/features/seller_center/domain/entities/my_ads_models.dart';
import 'package:market_space/features/seller_center/presentation/widgets/seller_interactions_tab.dart';

/// Appliances & Decor Seller Studio (Core v1) Navigation Shell.
/// 4-section navigation:
/// 0. الرئيسية (Overview)
/// 1. منتجاتي (Product Center)
/// 2. الطلبات (Order Operations)
/// 3. المزيد (Store Management, Settings, Notifications, Analytics)
class AppliancesSellerStudioShell extends ConsumerStatefulWidget {
  final int initialTabIndex;
  final MyAdsStatusFilter? initialAdsFilter;

  const AppliancesSellerStudioShell({
    super.key,
    this.initialTabIndex = 0,
    this.initialAdsFilter,
  });

  @override
  ConsumerState<AppliancesSellerStudioShell> createState() =>
      _AppliancesSellerStudioShellState();
}

class _AppliancesSellerStudioShellState
    extends ConsumerState<AppliancesSellerStudioShell> {
  late int _currentIndex;

  int _mapInitialIndex(int idx) {
    switch (idx) {
      case 0:
        return 0;
      case 1:
      case 2:
        return 1;
      case 3:
      case 5:
      case 6:
      case 7:
        return 2;
      case 4:
      case 8:
        return 3;
      default:
        return 0;
    }
  }

  @override
  void initState() {
    super.initState();
    _currentIndex = _mapInitialIndex(widget.initialTabIndex);
  }

  @override
  void didUpdateWidget(covariant AppliancesSellerStudioShell oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialTabIndex != widget.initialTabIndex) {
      setState(() {
        _currentIndex = _mapInitialIndex(widget.initialTabIndex);
      });
    }
  }

  void _openNotificationsSheet(bool isArabic) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: DealOneTokens.pageBgOf(context),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => SizedBox(
        height: MediaQuery.of(context).size.height * 0.82,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      isArabic
                          ? 'النشاط والإشعارات'
                          : 'Activity & Notifications',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: DealOneTokens.textPrimaryOf(context),
                      ),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),
            const Expanded(child: SellerInteractionsTab()),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final commerceData = ref.watch(sellerCommerceDashboardProvider).valueOrNull;
    final pendingOrdersBadge = commerceData?.pendingConfirmationCount ?? 0;
    final hasOutOfStockAlert = commerceData?.hasOutOfStockProducts ?? false;
    final insideGlobalShell = DealOneNavigationShellScope.isInsideShell(context);

    final title = switch (_currentIndex) {
      0 => isArabic ? 'استوديو البائع' : 'Seller Studio',
      1 => isArabic ? 'منتجاتي' : 'My Products',
      2 => isArabic ? 'الطلبات' : 'Orders',
      _ => isArabic ? 'المزيد والمتجر' : 'More & Store',
    };

    return Scaffold(
      backgroundColor: DealOneTokens.pageBgOf(context),
      extendBody: !insideGlobalShell,
      appBar: AppBar(
        backgroundColor: DealOneTokens.cardSurfaceOf(context),
        foregroundColor: DealOneTokens.textPrimaryOf(context),
        iconTheme: IconThemeData(color: DealOneTokens.textPrimaryOf(context)),
        elevation: 0,
        leading: insideGlobalShell
            ? null
            : IconButton(
                key: const Key('studio_back_to_section_button'),
                tooltip: isArabic
                    ? 'العودة لقسم الأجهزة والديكور'
                    : 'Back to Appliances & Decor',
                icon: const Icon(Icons.arrow_back_rounded),
                onPressed: () {
                  if (GoRouter.maybeOf(context)?.canPop() ?? false) {
                    context.pop();
                  } else {
                    context.go(RouteNames.homeAppliances);
                  }
                },
              ),
        title: Text(
          title,
          style: TextStyle(
            fontWeight: FontWeight.w800,
            color: DealOneTokens.textPrimaryOf(context),
          ),
        ),
        actions: [
          IconButton(
            key: const Key('studio_all_products_button'),
            tooltip: isArabic ? 'جميع منتجاتي (كل الأقسام)' : 'All My Products',
            icon: const Icon(Icons.apps_rounded),
            onPressed: () => context.push(RouteNames.sellerAllProducts),
          ),
          IconButton(
            key: const Key('studio_buyer_mode_button'),
            tooltip: isArabic ? 'التبديل لوضع المشتري' : 'Switch to Buyer Mode',
            icon: const Icon(Icons.swap_horiz_rounded),
            onPressed: () {
              ref.read(appliancesModeOverrideProvider.notifier).state =
                  RealEstateUserMode.buyer;
              context.go(RouteNames.homeAppliances);
            },
          ),
          IconButton(
            key: const Key('studio_settings_button'),
            tooltip: isArabic ? 'إعدادات المتجر' : 'Store Settings',
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => context.push(RouteNames.sellerSettings),
          ),
        ],
      ),
      bottomNavigationBar: insideGlobalShell
          ? null
          : DealOneCurvedNavBar(
              barKey: const Key('appliances_studio_bottom_nav'),
              activeIndex: _currentIndex,
              onItemTap: (idx) => setState(() => _currentIndex = idx),
              items: [
                DealOneCurvedNavItem(
                  id: 'studio_overview',
                  label: isArabic ? 'الرئيسية' : 'Overview',
                  icon: Icons.dashboard_outlined,
                  activeIcon: Icons.dashboard_rounded,
                ),
                DealOneCurvedNavItem(
                  id: 'studio_products',
                  label: isArabic ? 'منتجاتي' : 'Products',
                  icon: Icons.inventory_2_outlined,
                  activeIcon: Icons.inventory_2_rounded,
                  badgeCount: hasOutOfStockAlert ? 1 : 0,
                ),
                DealOneCurvedNavItem(
                  id: 'studio_orders',
                  label: isArabic ? 'الطلبات' : 'Orders',
                  icon: Icons.local_shipping_outlined,
                  activeIcon: Icons.local_shipping_rounded,
                  badgeCount: pendingOrdersBadge,
                ),
                DealOneCurvedNavItem(
                  id: 'studio_more',
                  label: isArabic ? 'المزيد' : 'More',
                  icon: Icons.storefront_outlined,
                  activeIcon: Icons.storefront_rounded,
                ),
              ],
            ),
      body: Column(
        children: [
          if (insideGlobalShell)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
              child: SegmentedButton<int>(
                showSelectedIcon: false,
                segments: [
                  ButtonSegment<int>(
                    value: 0,
                    label: Text(
                      isArabic ? 'الرئيسية' : 'Home',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  ButtonSegment<int>(
                    value: 1,
                    label: Text(
                      isArabic ? 'منتجاتي' : 'Products',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  ButtonSegment<int>(
                    value: 2,
                    label: Text(
                      isArabic ? 'الطلبات' : 'Orders',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  ButtonSegment<int>(
                    value: 3,
                    label: Text(
                      isArabic ? 'المزيد' : 'More',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
                selected: {_currentIndex},
                onSelectionChanged: (s) =>
                    setState(() => _currentIndex = s.first),
              ),
            ),
          Expanded(
            child: IndexedStack(
              index: _currentIndex,
              children: [
                AppliancesStudioOverviewTab(
                  onOpenProducts: () => setState(() => _currentIndex = 1),
                  onOpenOrders: () => setState(() => _currentIndex = 2),
                  onOpenStore: () => setState(() => _currentIndex = 3),
                  onOpenNotifications: () => _openNotificationsSheet(isArabic),
                ),
                AppliancesStudioProductsTab(
                  initialFilter: widget.initialAdsFilter,
                ),
                const AppliancesSellerOrdersScreen(embedded: true),
                AppliancesStudioMoreTab(
                  onOpenNotifications: () => _openNotificationsSheet(isArabic),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
