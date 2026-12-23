import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:market_space/core/design_system/deal_one_design_tokens.dart';
import 'package:market_space/core/design_system/deal_one_ui_states.dart';
import 'package:market_space/core/navigation/presentation/widgets/deal_one_curved_nav_bar.dart';
import 'package:market_space/core/navigation/presentation/widgets/deal_one_navigation_shell.dart';
import 'package:market_space/core/navigation/providers/section_navigation_provider.dart';
import 'package:market_space/core/routing/route_names.dart';
import 'package:market_space/core/theme/app_spacing.dart';
import 'package:market_space/features/appliances_decor/application/providers/electronics_decor_config_provider.dart';
import 'package:market_space/features/seller_center/application/providers/seller_center_providers.dart';
import 'package:market_space/features/seller_center/domain/entities/my_ads_models.dart';
import 'package:market_space/features/seller_center/presentation/widgets/seller_ads_tab.dart';
import 'package:market_space/features/seller_center/presentation/widgets/seller_analytics_tab.dart';
import 'package:market_space/features/seller_center/presentation/widgets/seller_chat_tab.dart';
import 'package:market_space/features/seller_center/presentation/widgets/seller_commerce_dashboard_tab.dart';
import 'package:market_space/features/seller_center/presentation/widgets/seller_crm_tab.dart';
import 'package:market_space/features/seller_center/presentation/widgets/seller_dashboard_tab.dart';
import 'package:market_space/features/seller_center/presentation/widgets/seller_interactions_tab.dart';
import 'package:market_space/features/appliances_decor/presentation/screens/appliances_orders_screen.dart';
import 'package:market_space/features/appliances_decor/presentation/widgets/appliances_inventory_tab.dart';
import 'package:market_space/features/appliances_decor/seller_studio/presentation/pages/appliances_seller_studio_shell.dart';
import 'package:market_space/features/orders/presentation/screens/seller_orders_screen.dart';
import 'package:market_space/features/purchase_requests/presentation/widgets/seller_purchase_requests_tab.dart';
import 'package:market_space/features/live_viewings/presentation/widgets/seller_viewings_tab.dart';
import 'package:market_space/features/seller_verification/application/providers/seller_verification_providers.dart';
import 'package:market_space/features/seller_verification/domain/enums/seller_verification_enums.dart';
import 'package:market_space/shared/widgets/app_loading_indicator.dart';

/// Unified Deal One Seller Center.
/// Strictly enforces backend-verified `canAccessSellerDashboard` and `APPROVED` status
/// before exposing any seller management tab.
class SellerCenterPage extends ConsumerStatefulWidget {
  final int initialTabIndex;
  final MyAdsStatusFilter? initialAdsFilter;
  final String? sectionSlug;

  const SellerCenterPage({
    super.key,
    this.initialTabIndex = 0,
    this.initialAdsFilter,
    this.sectionSlug,
  });

  @override
  ConsumerState<SellerCenterPage> createState() => _SellerCenterPageState();
}

class _SellerCenterPageState extends ConsumerState<SellerCenterPage>
    with SingleTickerProviderStateMixin {
  late int _navIndex; // 0=Home, 1=Properties, 2=Add(action), 3=Requests, 4=Chat
  int _homeSubIndex = 0; // 0=Overview, 1=Analytics
  int _requestsSubIndex = 0; // 0=Viewings, 1=Offers/PurchaseRequests, 2=Deals CRM

  void _applyLegacyTabIndex(int idx) {
    switch (idx) {
      case 0:
        _navIndex = 0;
        _homeSubIndex = 0;
      case 8:
        _navIndex = 0;
        _homeSubIndex = 1;
      case 1:
      case 2:
        _navIndex = 1;
      case 3:
        _navIndex = 3;
      case 7:
        _navIndex = 3;
        _requestsSubIndex = 0;
      case 6:
        _navIndex = 3;
        _requestsSubIndex = 1;
      case 5:
        _navIndex = 3;
        _requestsSubIndex = 2;
      case 4:
        _navIndex = 4;
      default:
        _navIndex = 0;
        _homeSubIndex = 0;
    }
  }

  @override
  void initState() {
    super.initState();
    _applyLegacyTabIndex(widget.initialTabIndex);
    if (widget.sectionSlug != null) {
      Future.microtask(() {
        if (!mounted) return;
        ref.read(activeSellerDepartmentProvider.notifier).state =
            widget.sectionSlug;
      });
    }
  }

  @override
  void didUpdateWidget(covariant SellerCenterPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialTabIndex != widget.initialTabIndex) {
      setState(() => _applyLegacyTabIndex(widget.initialTabIndex));
    }
    if (oldWidget.sectionSlug != widget.sectionSlug &&
        widget.sectionSlug != null) {
      Future.microtask(() {
        if (!mounted) return;
        ref.read(activeSellerDepartmentProvider.notifier).state =
            widget.sectionSlug;
      });
    }
  }

  void _openInteractionsSheet(bool isArabic) {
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
                          ? 'الإشعارات والتفاعلات'
                          : 'Notifications & Interactions',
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
    final verificationAsync = ref.watch(sellerVerificationBadgeProvider);

    return verificationAsync.when(
      loading: () => Scaffold(
        backgroundColor: DealOneTokens.pageBgOf(context),
        appBar: AppBar(title: Text(isArabic ? 'مركز البائع' : 'Seller Center')),
        body: const Center(child: DealOneDotLoader(dotSize: 9)),
      ),
      error: (err, _) => Scaffold(
        backgroundColor: DealOneTokens.pageBgOf(context),
        appBar: AppBar(title: Text(isArabic ? 'مركز البائع' : 'Seller Center')),
        body: DealOneErrorStateView(
          error: err,
          onRetry: () => ref.invalidate(sellerVerificationBadgeProvider),
        ),
      ),
      data: (snapshot) {
        final hasAccess =
            snapshot != null &&
            snapshot.sellerStatus == VerificationStatus.approved &&
            snapshot.capabilities.canAccessSellerDashboard;

        if (!hasAccess) {
          return _SellerAccessGateView(
            status: snapshot?.sellerStatus ?? VerificationStatus.notSubmitted,
            suspensionReason: snapshot?.sellerSuspensionReason,
            onRefresh: () => ref.invalidate(sellerVerificationBadgeProvider),
          );
        }

        final activeSectionSlug =
            ref.watch(effectiveSellerDepartmentProvider) ?? widget.sectionSlug;
        final isCommerceSection = activeSectionSlug == 'home-appliances';
        if (isCommerceSection) {
          return AppliancesSellerStudioShell(
            initialTabIndex: widget.initialTabIndex,
            initialAdsFilter: widget.initialAdsFilter,
          );
        }
        final commerceData = isCommerceSection
            ? ref.watch(sellerCommerceDashboardProvider).valueOrNull
            : null;
        final pendingOrdersBadge = commerceData?.pendingConfirmationCount ?? 0;
        final unreadChatBadge = commerceData?.unreadMessagesCount ?? 0;
        final hasOutOfStockAlert = commerceData?.hasOutOfStockProducts ?? false;

        return Scaffold(
          backgroundColor: DealOneTokens.pageBgOf(context),
          extendBody: true,
          appBar: AppBar(
            backgroundColor: DealOneTokens.cardSurfaceOf(context),
            foregroundColor: DealOneTokens.textPrimaryOf(context),
            iconTheme: IconThemeData(
              color: DealOneTokens.textPrimaryOf(context),
            ),
            elevation: 0,
            automaticallyImplyLeading:
                GoRouter.maybeOf(context)?.canPop() ??
                Navigator.of(context).canPop(),
            title: Text(
              isArabic ? 'مركز البائع' : 'Seller Center',
              style: TextStyle(
                fontWeight: FontWeight.w800,
                color: DealOneTokens.textPrimaryOf(context),
              ),
            ),
            actions: [
              IconButton(
                key: const Key('seller_center_all_products_button'),
                tooltip: isArabic
                    ? 'جميع منتجاتي (كل الأقسام)'
                    : 'All My Products',
                icon: const Icon(Icons.apps_rounded),
                onPressed: () => context.push(RouteNames.sellerAllProducts),
              ),
              if (!isCommerceSection)
                IconButton(
                  key: const Key('seller_center_search_button'),
                  tooltip: isArabic ? 'بحث في عقاراتي' : 'Search My Listings',
                  icon: const Icon(Icons.search_rounded),
                  onPressed: () {
                    setState(() => _navIndex = 1);
                  },
                ),
              IconButton(
                key: const Key('seller_center_buyer_mode_button'),
                tooltip: isArabic
                    ? 'التبديل لوضع المشتري'
                    : 'Switch to Buyer Mode',
                icon: const Icon(Icons.swap_horiz_rounded),
                onPressed: () {
                  if (activeSectionSlug == 'real-estate') {
                    ref
                        .read(realEstateModeOverrideProvider.notifier)
                        .state = RealEstateUserMode.buyer;
                    context.go(RouteNames.realEstate);
                  } else if (activeSectionSlug == 'home-appliances') {
                    ref
                        .read(appliancesModeOverrideProvider.notifier)
                        .state = RealEstateUserMode.buyer;
                    context.go(RouteNames.homeAppliances);
                  } else {
                    context.go(RouteNames.root);
                  }
                },
              ),
              IconButton(
                key: const Key('seller_center_interactions_button'),
                tooltip: isArabic
                    ? 'الإشعارات والتفاعلات'
                    : 'Notifications & Interactions',
                icon: const Icon(Icons.notifications_outlined),
                onPressed: () => _openInteractionsSheet(isArabic),
              ),
              IconButton(
                key: const Key('seller_center_settings_button'),
                tooltip: isArabic ? 'إعدادات المتجر' : 'Store Settings',
                icon: const Icon(Icons.settings_outlined),
                onPressed: () => context.push(RouteNames.sellerSettings),
              ),
            ],
          ),
          bottomNavigationBar: DealOneNavigationShellScope.isInsideShell(context)
              ? null
              : DealOneCurvedNavBar(
                  barKey: const Key('seller_center_bottom_nav'),
                  activeIndex: _navIndex,
                  onItemTap: (idx) {
                    if (idx == 2) {
                      final target =
                          activeSectionSlug != null &&
                              activeSectionSlug.isNotEmpty
                          ? '${RouteNames.createListing}?categorySlug=$activeSectionSlug'
                          : RouteNames.createListing;
                      context.push(target);
                      return;
                    }
                    setState(() => _navIndex = idx);
                  },
                  items: [
                    DealOneCurvedNavItem(
                      id: 'home',
                      label: isArabic ? 'الرئيسية' : 'Home',
                      icon: Icons.dashboard_outlined,
                      activeIcon: Icons.dashboard,
                    ),
                    DealOneCurvedNavItem(
                      id: 'products',
                      label: isCommerceSection
                          ? (isArabic ? 'منتجاتي' : 'Products')
                          : (isArabic ? 'عقاراتي' : 'Properties'),
                      icon: isCommerceSection
                          ? Icons.inventory_2_outlined
                          : Icons.home_work_outlined,
                      activeIcon: isCommerceSection
                          ? Icons.inventory_2
                          : Icons.home_work,
                      badgeCount: hasOutOfStockAlert ? 1 : 0,
                    ),
                    DealOneCurvedNavItem(
                      id: 'add',
                      label: isArabic ? 'إضافة' : 'Add',
                      icon: Icons.add_rounded,
                      activeIcon: Icons.add_rounded,
                    ),
                    DealOneCurvedNavItem(
                      id: 'orders',
                      label: isArabic ? 'الطلبات' : 'Requests',
                      icon: Icons.assignment_outlined,
                      activeIcon: Icons.assignment,
                      badgeCount: pendingOrdersBadge,
                    ),
                    DealOneCurvedNavItem(
                      id: 'chat',
                      label: isArabic ? 'المحادثات' : 'Chat',
                      icon: Icons.chat_bubble_outline,
                      activeIcon: Icons.chat_bubble,
                      badgeCount: unreadChatBadge,
                    ),
                  ],
                ),
          body: _buildTwoLevelBody(isArabic, activeSectionSlug),
        );
      },
    );
  }

  Widget _buildTwoLevelBody(bool isArabic, String? activeSectionSlug) {
    final isCommerceSection = activeSectionSlug == 'home-appliances';

    if (_navIndex == 0) {
      return Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: SegmentedButton<int>(
              showSelectedIcon: false,
              segments: [
                ButtonSegment<int>(
                  value: 0,
                  label: Text(
                    isArabic ? 'نظرة عامة' : 'Overview',
                    maxLines: 1,
                    softWrap: false,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                ButtonSegment<int>(
                  value: 1,
                  label: Text(
                    isArabic ? 'التحليلات' : 'Analytics',
                    maxLines: 1,
                    softWrap: false,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (isCommerceSection)
                  ButtonSegment<int>(
                    value: 2,
                    label: Text(
                      isArabic ? 'المخزون' : 'Inventory',
                      maxLines: 1,
                      softWrap: false,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
              ],
              selected: {
                (!isCommerceSection && _homeSubIndex == 2) ? 0 : _homeSubIndex,
              },
              onSelectionChanged: (s) =>
                  setState(() => _homeSubIndex = s.first),
            ),
          ),
          Expanded(
            child: _homeSubIndex == 0
                ? (isCommerceSection
                      ? SellerCommerceDashboardTab(
                          onOpenOrders: () => setState(() => _navIndex = 3),
                          onOpenProducts: () => setState(() => _navIndex = 1),
                        )
                      : SellerDashboardTab(
                          onJumpToTab: (idx) =>
                              setState(() => _applyLegacyTabIndex(idx)),
                        ))
                : (_homeSubIndex == 2 && isCommerceSection)
                    ? const AppliancesInventoryTab()
                    : const SellerAnalyticsTab(),
          ),
        ],
      );
    }

    if (_navIndex == 1) {
      return SellerAdsTab(initialFilter: widget.initialAdsFilter);
    }

    if (_navIndex == 3) {
      if (activeSectionSlug == kHomeAppliancesDepartmentSlug) {
        return const AppliancesSellerOrdersScreen(embedded: true);
      }
      if (isCommerceSection) {
        return SellerOrdersScreen(
          key: ValueKey('seller_orders_$activeSectionSlug'),
          categorySlug: activeSectionSlug ?? 'home-appliances',
          embedded: true,
        );
      }
      return Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: SizedBox(
              width: double.infinity,
              child: SegmentedButton<int>(
                showSelectedIcon: false,
                segments: [
                  ButtonSegment<int>(
                    value: 0,
                    label: Text(
                      isArabic ? 'المعاينات' : 'Viewings',
                      maxLines: 1,
                      softWrap: false,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  ButtonSegment<int>(
                    value: 1,
                    label: Text(
                      isArabic ? 'عروض الأسعار' : 'Offers',
                      maxLines: 1,
                      softWrap: false,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  ButtonSegment<int>(
                    value: 2,
                    label: Text(
                      isArabic ? 'سجل الصفقات' : 'Deals',
                      maxLines: 1,
                      softWrap: false,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
                selected: {_requestsSubIndex},
                onSelectionChanged: (s) =>
                    setState(() => _requestsSubIndex = s.first),
              ),
            ),
          ),
          Expanded(
            child: switch (_requestsSubIndex) {
              0 => const SellerViewingsTab(),
              1 => const SellerPurchaseRequestsTab(),
              _ => const SellerCrmTab(),
            },
          ),
        ],
      );
    }

    return const SellerChatTab();
  }
}

class _SellerAccessGateView extends StatelessWidget {
  final VerificationStatus status;
  final String? suspensionReason;
  final VoidCallback onRefresh;

  const _SellerAccessGateView({
    required this.status,
    this.suspensionReason,
    required this.onRefresh,
  });

  @override
  Widget build(BuildContext context) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;

    final (
      IconData icon,
      String title,
      String desc,
      String cta,
      String route,
    ) = switch (status) {
      VerificationStatus.pending || VerificationStatus.underReview => (
        Icons.hourglass_top_rounded,
        isArabic ? 'طلب التوثيق قيد المراجعة' : 'Verification Under Review',
        isArabic
            ? 'أدوات مركز البائع مغلقة حتى يتم اعتماد طلب التوثيق من الإدارة.'
            : 'Seller Center tools remain locked until your verification is approved.',
        isArabic ? 'متابعة حالة الطلب' : 'Track Application',
        RouteNames.sellerVerificationTracking,
      ),
      VerificationStatus.suspended => (
        Icons.block_rounded,
        isArabic ? 'تم إيقاف صلاحيات البائع' : 'Seller Privileges Suspended',
        suspensionReason?.isNotEmpty == true
            ? suspensionReason!
            : (isArabic
                  ? 'تم تعليق صلاحيات البيع مؤقتاً. يمكنك الاستمرار في التصفح كمشتري.'
                  : 'Your seller privileges are suspended. Buyer features remain active.'),
        isArabic ? 'عرض التفاصيل' : 'View Details',
        RouteNames.sellerVerificationTracking,
      ),
      VerificationStatus.rejected || VerificationStatus.needsChanges => (
        Icons.edit_document,
        isArabic ? 'مطلوب تعديل طلب التوثيق' : 'Action Required on Application',
        isArabic
            ? 'يرجى مراجعة ملاحظات الإدارة وإعادة إرسال المستندات المطلوبة.'
            : 'Please review the admin feedback and resubmit your application.',
        isArabic ? 'مراجعة الطلب' : 'Review Application',
        RouteNames.sellerVerificationTracking,
      ),
      VerificationStatus.expired => (
        Icons.event_busy_rounded,
        isArabic ? 'انتهت صلاحية التوثيق' : 'Verification Expired',
        isArabic
            ? 'يرجى تجديد توثيق حسابك لاستعادة صلاحيات مركز البائع.'
            : 'Please renew your verification to restore Seller Center access.',
        isArabic ? 'تجديد التوثيق' : 'Renew Verification',
        RouteNames.sellerVerificationTracking,
      ),
      _ => (
        Icons.verified_user_outlined,
        isArabic ? 'مركز البائع للحسابات الموثقة فقط' : 'Verified Sellers Only',
        isArabic
            ? 'قدّم طلب توثيق كبائع لتفعيل إدارة الإعلانات والمحادثات وسجل المبيعات.'
            : 'Complete seller verification to unlock advertisements, inbox, CRM, and analytics.',
        isArabic ? 'توثيق حساب البائع' : 'Become a Verified Seller',
        RouteNames.sellerVerification,
      ),
    };

    return Scaffold(
      backgroundColor: DealOneTokens.pageBgOf(context),
      appBar: AppBar(
        backgroundColor: DealOneTokens.cardSurfaceOf(context),
        foregroundColor: DealOneTokens.textPrimaryOf(context),
        iconTheme: IconThemeData(color: DealOneTokens.textPrimaryOf(context)),
        elevation: 0,
        title: Text(
          isArabic ? 'مركز البائع' : 'Seller Center',
          style: TextStyle(
            fontWeight: FontWeight.w800,
            color: DealOneTokens.textPrimaryOf(context),
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            onPressed: onRefresh,
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: DealOneEmptyStateView(
          icon: icon,
          title: title,
          description: desc,
          actionLabel: cta,
          actionIcon: Icons.arrow_forward_rounded,
          onAction: () => context.push(route),
        ),
      ),
    );
  }
}
