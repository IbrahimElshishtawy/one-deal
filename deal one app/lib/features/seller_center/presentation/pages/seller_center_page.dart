import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:market_space/core/design_system/deal_one_design_tokens.dart';
import 'package:market_space/core/design_system/deal_one_ui_states.dart';
import 'package:market_space/core/navigation/providers/section_navigation_provider.dart';
import 'package:market_space/core/navigation/presentation/widgets/deal_one_navigation_shell.dart';
import 'package:market_space/core/routing/route_names.dart';
import 'package:market_space/core/theme/app_colors.dart';
import 'package:market_space/core/theme/app_spacing.dart';
import 'package:market_space/features/seller_center/domain/entities/my_ads_models.dart';
import 'package:market_space/features/seller_center/presentation/widgets/seller_ads_tab.dart';
import 'package:market_space/features/seller_center/presentation/widgets/seller_analytics_tab.dart';
import 'package:market_space/features/seller_center/presentation/widgets/seller_chat_tab.dart';
import 'package:market_space/features/seller_center/presentation/widgets/seller_crm_tab.dart';
import 'package:market_space/features/seller_center/presentation/widgets/seller_dashboard_tab.dart';
import 'package:market_space/features/seller_center/presentation/widgets/seller_interactions_tab.dart';
import 'package:market_space/features/seller_center/presentation/widgets/seller_posts_tab.dart';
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
  late final TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(
      length: 9,
      initialIndex: widget.initialTabIndex.clamp(0, 8),
      vsync: this,
    );
    _tabController.addListener(_syncSectionNavigation);
  }

  @override
  void didUpdateWidget(covariant SellerCenterPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    final nextIndex = widget.initialTabIndex.clamp(0, 8);
    if (oldWidget.initialTabIndex != widget.initialTabIndex &&
        _tabController.index != nextIndex) {
      _tabController.animateTo(nextIndex);
    }
  }

  @override
  void dispose() {
    _tabController.removeListener(_syncSectionNavigation);
    _tabController.dispose();
    super.dispose();
  }

  void _syncSectionNavigation() {
    if (!mounted ||
        widget.sectionSlug != 'real-estate' ||
        _tabController.indexIsChanging) {
      return;
    }

    final tab = _tabController.index;
    if (tab != 0 && tab != 1 && tab != 4 && tab != 6) return;

    final uri = GoRouter.maybeOf(context)?.routerDelegate.currentConfiguration.uri;
    if (uri == null ||
        uri.path != RouteNames.sellerCenter ||
        uri.queryParameters['tab'] == '$tab') {
      return;
    }

    context.go(
      RouteNames.sellerCenterTabFor(sectionSlug: 'real-estate', tab: tab),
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

        final isDark = AppColors.isDark(context);
        final tabAccent = isDark ? Colors.white : DealOneTokens.navy;

        return Scaffold(
          backgroundColor: DealOneTokens.pageBgOf(context),
          bottomNavigationBar: const DealOneSellerTabBottomBar(activeIndex: 0),
          appBar: AppBar(
            backgroundColor: DealOneTokens.cardSurfaceOf(context),
            foregroundColor: DealOneTokens.textPrimaryOf(context),
            iconTheme: IconThemeData(
              color: DealOneTokens.textPrimaryOf(context),
            ),
            elevation: 0,
            leading:
                (GoRouter.maybeOf(context)?.canPop() ??
                    Navigator.of(context).canPop())
                ? null
                : IconButton(
                    tooltip: isArabic ? 'الرئيسية' : 'Home',
                    icon: const Icon(Icons.home_outlined),
                    onPressed: () =>
                        GoRouter.maybeOf(context)?.go(RouteNames.root),
                  ),
            title: Text(
              isArabic ? 'مركز البائع' : 'Seller Center',
              style: TextStyle(
                fontWeight: FontWeight.w800,
                color: DealOneTokens.textPrimaryOf(context),
              ),
            ),
            actions: [
              IconButton(
                key: const Key('seller_center_buyer_mode_button'),
                tooltip: isArabic
                    ? 'التبديل لوضع المشتري'
                    : 'Switch to Buyer Mode',
                icon: const Icon(Icons.person_search_outlined),
                onPressed: () {
                  if (widget.sectionSlug == 'real-estate') {
                    ref
                        .read(realEstateModeOverrideProvider.notifier)
                        .state = RealEstateUserMode.buyer;
                    context.go(RouteNames.realEstate);
                  } else {
                    context.go(RouteNames.root);
                  }
                },
              ),
              IconButton(
                key: const Key('seller_center_memberships_button'),
                tooltip: isArabic ? 'عضوياتي بالأقسام' : 'Section Memberships',
                icon: const Icon(Icons.storefront_outlined),
                onPressed: () => context.push(RouteNames.myMemberships),
              ),
              IconButton(
                key: const Key('seller_center_settings_button'),
                tooltip: isArabic ? 'إعدادات البائع' : 'Seller Settings',
                icon: const Icon(Icons.settings_outlined),
                onPressed: () => context.push(RouteNames.sellerSettings),
              ),
              IconButton(
                tooltip: isArabic ? 'تحديث الصلاحيات' : 'Refresh Permissions',
                icon: const Icon(Icons.refresh_rounded),
                onPressed: () =>
                    ref.invalidate(sellerVerificationBadgeProvider),
              ),
            ],
            bottom: TabBar(
              controller: _tabController,
              isScrollable: true,
              tabAlignment: TabAlignment.start,
              labelColor: tabAccent,
              unselectedLabelColor: DealOneTokens.textSecondaryOf(context),
              labelStyle: const TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 13.5,
              ),
              unselectedLabelStyle: const TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 13.5,
              ),
              indicatorColor: tabAccent,
              indicatorWeight: 2.5,
              tabs: [
                Tab(text: isArabic ? 'لوحة التحكم' : 'Dashboard'),
                Tab(text: isArabic ? 'إعلاناتي' : 'My Ads'),
                Tab(text: isArabic ? 'المنشورات' : 'Posts'),
                Tab(text: isArabic ? 'التفاعلات' : 'Interactions'),
                Tab(text: isArabic ? 'المحادثات' : 'Inbox'),
                Tab(text: isArabic ? 'سجل المبيعات' : 'Sales CRM'),
                Tab(text: isArabic ? 'طلبات الشراء' : 'Purchase Requests'),
                Tab(text: isArabic ? 'المعاينات' : 'Viewings'),
                Tab(text: isArabic ? 'التحليلات' : 'Analytics'),
              ],
            ),
          ),
          body: TabBarView(
            controller: _tabController,
            children: [
              SellerDashboardTab(
                onJumpToTab: (idx) => _tabController.animateTo(idx),
              ),
              SellerAdsTab(initialFilter: widget.initialAdsFilter),
              SellerPostsTab(
                onOpenAdvertisements: () => _tabController.animateTo(1),
              ),
              const SellerInteractionsTab(),
              const SellerChatTab(),
              const SellerCrmTab(),
              const SellerPurchaseRequestsTab(),
              const SellerViewingsTab(),
              const SellerAnalyticsTab(),
            ],
          ),
        );
      },
    );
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
