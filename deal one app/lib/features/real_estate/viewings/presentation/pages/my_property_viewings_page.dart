import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:market_space/core/navigation/config/section_navigation_registry.dart';
import 'package:market_space/core/navigation/presentation/widgets/deal_one_section_bottom_nav.dart';
import 'package:market_space/core/routing/route_names.dart';
import 'package:market_space/features/real_estate/viewings/domain/entities/property_viewing.dart';
import 'package:market_space/features/real_estate/viewings/presentation/providers/property_viewings_providers.dart';
import 'package:market_space/features/real_estate/viewings/presentation/widgets/viewing_action_sheets.dart';
import 'package:market_space/features/real_estate/viewings/presentation/widgets/viewing_appointment_card.dart';
import 'package:market_space/features/real_estate/viewings/presentation/widgets/viewing_status_filter_pills.dart';
import 'package:market_space/features/real_estate/viewings/presentation/widgets/viewings_calendar_strip.dart';
import 'package:market_space/features/real_estate/viewings/presentation/widgets/viewings_top_header.dart';

/// My Property Viewings ("معايناتي") screen — Dark Mode Arabic RTL,
/// wired end-to-end to Deal One's Bookings/Viewings backend API.
class MyPropertyViewingsPage extends ConsumerStatefulWidget {
  const MyPropertyViewingsPage({super.key});

  @override
  ConsumerState<MyPropertyViewingsPage> createState() =>
      _MyPropertyViewingsPageState();
}

class _MyPropertyViewingsPageState
    extends ConsumerState<MyPropertyViewingsPage> {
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
      ref.read(propertyViewingsProvider.notifier).loadMore();
    }
  }

  @override
  void dispose() {
    _scrollController
      ..removeListener(_onScroll)
      ..dispose();
    super.dispose();
  }

  Future<void> _openDirections(PropertyViewing viewing) async {
    final Uri uri;
    if (viewing.latitude != null && viewing.longitude != null) {
      uri = Uri.parse(
        'https://www.google.com/maps/search/?api=1&query=${viewing.latitude},${viewing.longitude}',
      );
    } else {
      final query = Uri.encodeComponent(viewing.locationText);
      uri = Uri.parse(
        'https://www.google.com/maps/search/?api=1&query=$query',
      );
    }

    final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!launched && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تعذر فتح تطبيق الخرائط على جهازك')),
      );
    }
  }

  void _openChat(PropertyViewing viewing) {
    context.push(
      '${RouteNames.conversations}?section=real-estate&listingId=${Uri.encodeComponent(viewing.propertyId)}',
    );
  }

  Future<void> _handleReschedule(PropertyViewing viewing) async {
    final params = await showModalBottomSheet<RescheduleViewingParams>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => RescheduleViewingBottomSheet(viewing: viewing),
    );
    if (params == null || !mounted) return;
    final ok = await ref
        .read(propertyViewingsProvider.notifier)
        .rescheduleViewing(params);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok
              ? 'تم إرسال طلب تعديل الموعد بنجاح'
              : 'تعذر تعديل الموعد، يرجى المحاولة مرة أخرى',
        ),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _handleCancel(PropertyViewing viewing) async {
    final params = await showModalBottomSheet<CancelViewingParams>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => CancelViewingBottomSheet(viewing: viewing),
    );
    if (params == null || !mounted) return;
    final ok = await ref
        .read(propertyViewingsProvider.notifier)
        .cancelViewing(params);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok
              ? 'تم إلغاء موعد المعاينة بنجاح'
              : 'تعذر إلغاء الموعد، يرجى المحاولة مرة أخرى',
        ),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _handleReview(PropertyViewing viewing) async {
    final result = await showModalBottomSheet<({int rating, String comment})>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => ViewingReviewBottomSheet(viewing: viewing),
    );
    if (result == null || !mounted) return;
    final ok = await ref
        .read(propertyViewingsProvider.notifier)
        .submitReview(
          viewingId: viewing.id,
          rating: result.rating,
          comment: result.comment,
        );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok ? 'شكراً لتقييمك! تم حفظ تقييم المعاينة' : 'تعذر إرسال التقييم',
        ),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(propertyViewingsProvider);
    final bottomClearance = MediaQuery.paddingOf(context).bottom + 100;
    final visibleItems = state.filteredItems;

    return Scaffold(
      backgroundColor: const Color(0xFF0E1116),
      extendBody: true,
      bottomNavigationBar: const DealOneSectionBottomNav(
        sectionId: 'real-estate',
        activeTabId: SectionNavigationRegistry.myBookingsTabId,
      ),
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          color: const Color(0xFFF59E0B),
          backgroundColor: const Color(0xFF1A1D21),
          onRefresh: () =>
              ref.read(propertyViewingsProvider.notifier).loadInitial(),
          child: CustomScrollView(
            controller: _scrollController,
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              // Module 1: Top Header
              SliverToBoxAdapter(
                child: ViewingsTopHeader(
                  isCalendarView: state.isCalendarView,
                  unreadNotificationsCount: 0,
                  onToggleCalendar: () => ref
                      .read(propertyViewingsProvider.notifier)
                      .toggleCalendarView(),
                  onNotificationsTap: () =>
                      context.push(RouteNames.globalNotifications),
                ),
              ),

              // Module 2: Status Filter Pills
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.only(top: 6, bottom: 14),
                  child: ViewingStatusFilterPills(
                    activeTab: state.activeTab,
                    counts: state.counts,
                    onTabSelected: (tab) => ref
                        .read(propertyViewingsProvider.notifier)
                        .selectTab(tab),
                  ),
                ),
              ),

              // Optional Calendar Strip when toggled
              if (state.isCalendarView)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 14),
                    child: ViewingsCalendarStrip(
                      viewings: state.items,
                      selectedDate: state.selectedCalendarDate,
                      onDateSelected: (date) => ref
                          .read(propertyViewingsProvider.notifier)
                          .selectCalendarDate(date),
                    ),
                  ),
                ),

              // Main Content States
              if (state.isLoading && state.items.isEmpty)
                SliverPadding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  sliver: SliverList.separated(
                    itemCount: 3,
                    separatorBuilder: (_, _) => const SizedBox(height: 14),
                    itemBuilder: (_, _) => const _ViewingCardSkeleton(),
                  ),
                )
              else if (state.error != null && state.items.isEmpty)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: _ViewingsErrorState(
                    onRetry: () => ref.invalidate(propertyViewingsProvider),
                  ),
                )
              else if (visibleItems.isEmpty)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: _ViewingsEmptyState(
                    tab: state.activeTab,
                    onExploreTap: () => context.go(RouteNames.realEstate),
                  ),
                )
              else
                SliverPadding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  sliver: SliverList.separated(
                    itemCount: visibleItems.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 14),
                    itemBuilder: (context, index) {
                      final viewing = visibleItems[index];
                      return ViewingAppointmentCard(
                        viewing: viewing,
                        onPropertyTap: () =>
                            context.push('/listings/${viewing.propertyId}'),
                        onDirectionsTap: () => _openDirections(viewing),
                        onChatTap: () => _openChat(viewing),
                        onRescheduleTap: () => _handleReschedule(viewing),
                        onCancelTap: () => _handleCancel(viewing),
                        onReviewTap: () => _handleReview(viewing),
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

class _ViewingCardSkeleton extends StatelessWidget {
  const _ViewingCardSkeleton();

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
              _shimmerBox(72, 24, radius: 12),
              const Spacer(),
              _shimmerBox(110, 24, radius: 8),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              _shimmerBox(82, 76, radius: 12),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _shimmerBox(double.infinity, 16),
                    const SizedBox(height: 8),
                    _shimmerBox(140, 12),
                    const SizedBox(height: 10),
                    _shimmerBox(100, 16),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(child: _shimmerBox(double.infinity, 36, radius: 10)),
              const SizedBox(width: 8),
              Expanded(child: _shimmerBox(double.infinity, 36, radius: 10)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _shimmerBox(double width, double height, {double radius = 6}) {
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

class _ViewingsEmptyState extends StatelessWidget {
  final ViewingFilterTab tab;
  final VoidCallback onExploreTap;

  const _ViewingsEmptyState({required this.tab, required this.onExploreTap});

  String get _title {
    switch (tab) {
      case ViewingFilterTab.upcoming:
        return 'لا توجد معاينات قادمة حالياً';
      case ViewingFilterTab.pending:
        return 'لا توجد معاينات قيد التأكيد';
      case ViewingFilterTab.completed:
        return 'لا توجد معاينات مكتملة بعد';
      case ViewingFilterTab.cancelled:
        return 'لا توجد معاينات ملغاة';
    }
  }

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
              Icons.calendar_month_rounded,
              color: Color(0xFFF59E0B),
              size: 34,
            ),
          ),
          const SizedBox(height: 14),
          Text(
            _title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'استكشف العقارات المتاحة واحجز موعد معاينة ميدانية أو فيديو بكل سهولة.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Color(0xFF94A3B8), fontSize: 13),
          ),
          const SizedBox(height: 18),
          ElevatedButton(
            onPressed: onExploreTap,
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFF59E0B),
              foregroundColor: const Color(0xFF111827),
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: const Text(
              'تصفح العقارات',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}

class _ViewingsErrorState extends StatelessWidget {
  final VoidCallback onRetry;

  const _ViewingsErrorState({required this.onRetry});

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
            'تعذر تحميل مواعيد المعاينة',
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
