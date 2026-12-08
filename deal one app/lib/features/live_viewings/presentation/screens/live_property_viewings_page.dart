import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:market_space/core/design_system/deal_one_design_tokens.dart';
import 'package:market_space/core/errors/error_presenter.dart';
import 'package:market_space/core/navigation/providers/section_navigation_provider.dart';
import 'package:market_space/core/providers/core_providers.dart';
import 'package:market_space/core/routing/route_names.dart';
import 'package:market_space/features/live_viewings/application/providers/live_viewings_providers.dart';
import 'package:market_space/features/live_viewings/presentation/widgets/viewing_card_widget.dart';
import 'package:market_space/features/live_viewings/presentation/widgets/viewing_category_tabs_widget.dart';
import 'package:market_space/features/live_viewings/presentation/widgets/viewing_empty_state_widget.dart';
import 'package:market_space/features/live_viewings/presentation/widgets/viewing_error_widget.dart';
import 'package:market_space/features/live_viewings/presentation/widgets/viewing_filter_widget.dart';
import 'package:market_space/features/live_viewings/presentation/widgets/viewing_header_widget.dart';
import 'package:market_space/features/live_viewings/presentation/widgets/viewing_loading_widget.dart';
import 'package:market_space/features/live_viewings/presentation/widgets/viewing_search_widget.dart';

class LivePropertyViewingsPage extends ConsumerStatefulWidget {
  final String? initialPropertyId;

  const LivePropertyViewingsPage({super.key, this.initialPropertyId});

  @override
  ConsumerState<LivePropertyViewingsPage> createState() =>
      _LivePropertyViewingsPageState();
}

class _LivePropertyViewingsPageState
    extends ConsumerState<LivePropertyViewingsPage> {
  final _searchController = TextEditingController();
  final _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final ctrl = ref.read(liveViewingsControllerProvider.notifier);
      if (widget.initialPropertyId != null &&
          widget.initialPropertyId!.isNotEmpty) {
        final current = ref.read(liveViewingsControllerProvider).filter;
        ctrl.applyFilter(
          current.copyWith(propertyId: widget.initialPropertyId),
        );
      } else {
        ctrl.loadInitial();
      }
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 240) {
      ref.read(liveViewingsControllerProvider.notifier).loadMore();
    }
  }

  void _handleAddViewing(bool isArabic) {
    final session = ref.read(sessionProvider);
    if (!session.isAuthenticated) {
      context.push(RouteNames.login);
      return;
    }

    final capabilities = ref.read(accountCapabilitiesProvider);
    if (!capabilities.hasVerifiedListingManagementRole) {
      showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(
            isArabic ? 'صلاحية البائع مطلوبة' : 'Verified Seller Required',
          ),
          content: Text(
            isArabic
                ? 'إضافة المعاينات الحية متاحة فقط للبائعين الموثقين الذين يمتلكون عقارات منشورة على ديل وان.'
                : 'Creating live property viewings is available only for verified sellers with published properties.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: Text(isArabic ? 'إغلاق' : 'Close'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.of(ctx).pop();
                context.push(RouteNames.sellerVerification);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: DealOneTokens.navy,
                foregroundColor: Colors.white,
              ),
              child: Text(isArabic ? 'توثيق حساب بائع' : 'Become a Seller'),
            ),
          ],
        ),
      );
      return;
    }

    context.push(RouteNames.createLiveViewing);
  }

  @override
  Widget build(BuildContext context) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final state = ref.watch(liveViewingsControllerProvider);
    final session = ref.watch(sessionProvider);
    final ctrl = ref.read(liveViewingsControllerProvider.notifier);

    return Scaffold(
      backgroundColor: DealOneTokens.pageBgOf(context),
      appBar: AppBar(
        backgroundColor: DealOneTokens.cardSurfaceOf(context),
        elevation: 0,
        title: Text(
          isArabic ? 'المعاينات الحية' : 'Live Property Viewings',
          style: TextStyle(
            color: DealOneTokens.textPrimaryOf(context),
            fontWeight: FontWeight.w800,
            fontSize: 17,
          ),
        ),
        actions: [
          if (session.isAuthenticated)
            IconButton(
              tooltip: isArabic ? 'حجوزاتي' : 'My Bookings',
              onPressed: () => context.push(RouteNames.myLiveViewingBookings),
              icon: Icon(
                Icons.bookmark_added_outlined,
                color: DealOneTokens.textPrimaryOf(context),
              ),
            ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: ctrl.refresh,
        color: DealOneTokens.navy,
        child: CustomScrollView(
          controller: _scrollController,
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverToBoxAdapter(
              child: ViewingHeaderWidget(
                isArabic: isArabic,
                totalCount: state.pagination.total,
                isAuthenticated: session.isAuthenticated,
                onAddViewingTap: () => _handleAddViewing(isArabic),
                onMyBookingsTap: () =>
                    context.push(RouteNames.myLiveViewingBookings),
              ),
            ),
            SliverToBoxAdapter(
              child: ViewingSearchWidget(
                controller: _searchController,
                isArabic: isArabic,
                hasActiveFilters: state.filter.hasActiveFilters,
                onSubmitted: ctrl.setSearchQuery,
                onClear: () {
                  _searchController.clear();
                  ctrl.setSearchQuery('');
                },
                onFilterTap: () => ViewingFilterWidget.showModal(
                  context,
                  initialFilter: state.filter,
                  isArabic: isArabic,
                  onApply: ctrl.applyFilter,
                  onReset: ctrl.resetFilters,
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: ViewingCategoryTabsWidget(
                selectedTab: state.filter.timeframe,
                isArabic: isArabic,
                onSelectTab: ctrl.setTimeframe,
              ),
            ),
            if (state.status == LiveViewingsLoadStatus.loading ||
                state.status == LiveViewingsLoadStatus.initial)
              const SliverToBoxAdapter(child: ViewingLoadingWidget())
            else if (state.status == LiveViewingsLoadStatus.error)
              SliverFillRemaining(
                hasScrollBody: false,
                child: ViewingErrorWidget(
                  isArabic: isArabic,
                  message: state.error != null
                      ? ErrorPresenter.present(state.error!, isArabic: isArabic)
                          .message
                      : (isArabic ? 'حدث خطأ غير متوقع' : 'Unexpected error'),
                  onRetry: ctrl.refresh,
                ),
              )
            else if (state.status == LiveViewingsLoadStatus.empty ||
                state.items.isEmpty)
              SliverFillRemaining(
                hasScrollBody: false,
                child: ViewingEmptyStateWidget(
                  isArabic: isArabic,
                  actionLabel: state.filter.hasActiveFilters
                      ? (isArabic ? 'إعادة ضبط الفلاتر' : 'Reset Filters')
                      : null,
                  onAction: state.filter.hasActiveFilters
                      ? ctrl.resetFilters
                      : null,
                ),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 28),
                sliver: SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (context, index) {
                      if (index == state.items.length) {
                        return state.isLoadingMore
                            ? const Padding(
                                padding: EdgeInsets.symmetric(vertical: 16),
                                child: Center(
                                  child: CircularProgressIndicator(),
                                ),
                              )
                            : const SizedBox.shrink();
                      }
                      final viewing = state.items[index];
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 14),
                        child: ViewingCardWidget(
                          viewing: viewing,
                          isArabic: isArabic,
                          onTap: () => context.push(
                            RouteNames.liveViewingDetailFor(viewing.id),
                          ),
                          onOpenProperty: () => context.push(
                            RouteNames.listingDetailFor(viewing.propertyId),
                          ),
                        ),
                      );
                    },
                    childCount: state.items.length + 1,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
