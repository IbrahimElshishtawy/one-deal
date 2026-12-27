import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:market_space/core/navigation/config/section_navigation_registry.dart';
import 'package:market_space/core/navigation/presentation/widgets/deal_one_section_bottom_nav.dart';
import 'package:market_space/core/routing/route_names.dart';
import 'package:market_space/features/real_estate/requests/domain/entities/property_request.dart';
import 'package:market_space/features/real_estate/requests/presentation/providers/property_requests_providers.dart';
import 'package:market_space/features/real_estate/requests/presentation/widgets/property_request_card.dart';
import 'package:market_space/features/real_estate/requests/presentation/widgets/property_request_sheets.dart';
import 'package:market_space/features/real_estate/requests/presentation/widgets/property_requests_top_header.dart';
import 'package:market_space/features/real_estate/requests/presentation/widgets/request_status_filter_pills.dart';

/// My Property Requests & Offers ("طلباتي") screen — Dark Mode Arabic RTL,
/// wired end-to-end to Deal One's Purchase Requests & Buyer Requests APIs.
class MyPropertyRequestsPage extends ConsumerStatefulWidget {
  const MyPropertyRequestsPage({super.key});

  @override
  ConsumerState<MyPropertyRequestsPage> createState() =>
      _MyPropertyRequestsPageState();
}

class _MyPropertyRequestsPageState
    extends ConsumerState<MyPropertyRequestsPage> {
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    final pos = _scrollController.position;
    if (pos.pixels >= pos.maxScrollExtent - 240) {
      ref.read(propertyRequestsProvider.notifier).loadMore();
    }
  }

  @override
  void dispose() {
    _scrollController
      ..removeListener(_onScroll)
      ..dispose();
    super.dispose();
  }

  Future<void> _openCreateRequestSheet() async {
    final result = await showModalBottomSheet<Object>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const CustomPropertyRequestFormSheet(),
    );
    if (result is! CreateCustomSearchRequestParams || !mounted) return;
    final ok = await ref
        .read(propertyRequestsProvider.notifier)
        .createCustomRequest(result);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok
              ? 'تم إرسال طلب البحث الخاص بنجاح'
              : 'تعذر إرسال الطلب، يرجى المحاولة مرة أخرى',
        ),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _openEditRequestSheet(PropertyRequest request) async {
    final result = await showModalBottomSheet<Object>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => CustomPropertyRequestFormSheet(existing: request),
    );
    if (result is! UpdateCustomSearchRequestParams || !mounted) return;
    final ok = await ref
        .read(propertyRequestsProvider.notifier)
        .updateCustomRequest(result);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok
              ? 'تم تحديث طلب البحث الخاص بنجاح'
              : 'تعذر تحديث الطلب، يرجى المحاولة مرة أخرى',
        ),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _openMatchedOffers(PropertyRequest request) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => MatchedOffersBottomSheet(
        request: request,
        onOpenListing: (listingId) {
          if (listingId.isNotEmpty) context.push('/listings/$listingId');
        },
      ),
    );
  }

  void _openQuoteDetails(PropertyRequest request) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => QuoteDetailsBottomSheet(
        request: request,
        onChatTap: () => _openChat(request),
        onOpenListingTap: request.listingId != null &&
                request.listingId!.isNotEmpty
            ? () => context.push('/listings/${request.listingId}')
            : null,
      ),
    );
  }

  void _openChat(PropertyRequest request) {
    final listingParam = request.listingId != null &&
            request.listingId!.isNotEmpty
        ? '&listingId=${Uri.encodeComponent(request.listingId!)}'
        : '';
    context.push('${RouteNames.conversations}?section=real-estate$listingParam');
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(propertyRequestsProvider);
    final bottomClearance = MediaQuery.paddingOf(context).bottom + 100;

    return Scaffold(
      backgroundColor: const Color(0xFF0E1116),
      extendBody: true,
      bottomNavigationBar: const DealOneSectionBottomNav(
        sectionId: 'real-estate',
        activeTabId: SectionNavigationRegistry.ordersTabId,
      ),
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          color: const Color(0xFFF59E0B),
          backgroundColor: const Color(0xFF1A1D21),
          onRefresh: () =>
              ref.read(propertyRequestsProvider.notifier).loadInitial(),
          child: CustomScrollView(
            controller: _scrollController,
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              // Module 1: Top Header
              SliverToBoxAdapter(
                child: PropertyRequestsTopHeader(
                  unreadNotificationsCount: 0,
                  onNewRequestTap: _openCreateRequestSheet,
                  onNotificationsTap: () =>
                      context.push(RouteNames.globalNotifications),
                ),
              ),

              // Module 2: Status Filter Pills
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.only(top: 6, bottom: 14),
                  child: RequestStatusFilterPills(
                    activeTab: state.activeTab,
                    counts: state.counts,
                    onTabSelected: (tab) => ref
                        .read(propertyRequestsProvider.notifier)
                        .selectTab(tab),
                  ),
                ),
              ),

              // Content States
              if (state.isLoading && state.items.isEmpty)
                SliverPadding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  sliver: SliverList.separated(
                    itemCount: 3,
                    separatorBuilder: (_, _) => const SizedBox(height: 14),
                    itemBuilder: (_, _) => const _RequestCardSkeleton(),
                  ),
                )
              else if (state.error != null && state.items.isEmpty)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: _RequestsErrorState(
                    onRetry: () => ref.invalidate(propertyRequestsProvider),
                  ),
                )
              else if (state.items.isEmpty)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: _RequestsEmptyState(
                    tab: state.activeTab,
                    onCreateTap: _openCreateRequestSheet,
                  ),
                )
              else
                SliverPadding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  sliver: SliverList.separated(
                    itemCount: state.items.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 14),
                    itemBuilder: (context, index) {
                      final req = state.items[index];
                      return PropertyRequestCard(
                        request: req,
                        onDetailsTap: () => _openQuoteDetails(req),
                        onChatTap: () => _openChat(req),
                        onBrowseOffersTap: () => _openMatchedOffers(req),
                        onEditRequestTap: () => _openEditRequestSheet(req),
                      );
                    },
                  ),
                ),

              if (state.isLoadingMore)
                const SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.symmetric(vertical: 16),
                    child: Center(
                      child: CircularProgressIndicator(
                        color: Color(0xFFF59E0B),
                        strokeWidth: 2.4,
                      ),
                    ),
                  ),
                ),

              SliverToBoxAdapter(child: SizedBox(height: bottomClearance)),
            ],
          ),
        ),
      ),
    );
  }
}

class _RequestCardSkeleton extends StatelessWidget {
  const _RequestCardSkeleton();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF1A1D21),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF2A2F36)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _box(92, 24, radius: 12),
              const Spacer(),
              _box(64, 14),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              _box(82, 76, radius: 12),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _box(double.infinity, 16),
                    const SizedBox(height: 8),
                    _box(150, 12),
                    const SizedBox(height: 10),
                    _box(100, 16),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(child: _box(double.infinity, 38, radius: 10)),
              const SizedBox(width: 10),
              Expanded(child: _box(double.infinity, 38, radius: 10)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _box(double width, double height, {double radius = 6}) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: const Color(0xFF262B33),
        borderRadius: BorderRadius.circular(radius),
      ),
    );
  }
}

class _RequestsEmptyState extends StatelessWidget {
  final PropertyRequestFilterTab tab;
  final VoidCallback onCreateTap;

  const _RequestsEmptyState({required this.tab, required this.onCreateTap});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 32),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 68,
            height: 68,
            decoration: BoxDecoration(
              color: const Color(0xFFF59E0B).withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.receipt_long_rounded,
              color: Color(0xFFF59E0B),
              size: 34,
            ),
          ),
          const SizedBox(height: 14),
          const Text(
            'لا توجد طلبات حالياً',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'أنشئ طلب بحث عقاري خاص ليصلك أفضل العروض من المطورين والوكلاء المعتمدين.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Color(0xFF94A3B8), fontSize: 13),
          ),
          const SizedBox(height: 18),
          ElevatedButton.icon(
            onPressed: onCreateTap,
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFF59E0B),
              foregroundColor: const Color(0xFF111827),
              padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            icon: const Icon(Icons.add_rounded, size: 18),
            label: const Text(
              'إنشاء طلب جديد',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}

class _RequestsErrorState extends StatelessWidget {
  final VoidCallback onRetry;

  const _RequestsErrorState({required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 32),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(
            Icons.error_outline_rounded,
            color: Color(0xFFEF4444),
            size: 46,
          ),
          const SizedBox(height: 12),
          const Text(
            'تعذر تحميل الطلبات والعروض',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 14),
          ElevatedButton(
            onPressed: onRetry,
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFF59E0B),
              foregroundColor: const Color(0xFF111827),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: const Text(
              'إعادة المحاولة',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}
