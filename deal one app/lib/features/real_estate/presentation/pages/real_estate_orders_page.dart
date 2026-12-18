import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart' as intl;

import 'package:market_space/core/design_system/deal_one_design_tokens.dart';
import 'package:market_space/core/design_system/deal_one_section_chrome.dart';
import 'package:market_space/core/design_system/deal_one_ui_states.dart';
import 'package:market_space/core/navigation/domain/category_scope.dart';
import 'package:market_space/core/navigation/drawer/config/categories/real_estate_drawer.dart';
import 'package:market_space/core/navigation/presentation/widgets/deal_one_section_bottom_nav.dart';
import 'package:market_space/core/providers/core_providers.dart';
import 'package:market_space/core/routing/route_names.dart';
import 'package:market_space/core/security/auth_action_guard.dart';
import 'package:market_space/core/theme/app_colors.dart';
import 'package:market_space/core/utils/responsive_utils.dart';
import 'package:market_space/features/conversations/presentation/providers/conversations_providers.dart';
import 'package:market_space/features/real_estate/presentation/providers/real_estate_orders_provider.dart';
import 'package:market_space/shared/widgets/app_loading_indicator.dart';
import 'package:market_space/shared/widgets/app_network_image.dart';

/// Category-Scoped Real Estate Orders Center (`طلبات العقارات`).
/// Aggregates all real estate transactions (purchase, rental, reservations,
/// property viewings, live viewings, quotations/RFQs, and real-estate orders)
/// strictly scoped to [scope] without affecting the Global Orders Center.
class RealEstateOrdersPage extends ConsumerStatefulWidget {
  final CategoryScope scope;

  const RealEstateOrdersPage({
    super.key,
    this.scope = CategoryScope.realEstate,
  });

  @override
  ConsumerState<RealEstateOrdersPage> createState() =>
      _RealEstateOrdersPageState();
}

class _RealEstateOrdersPageState extends ConsumerState<RealEstateOrdersPage> {
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 280) {
      ref.read(scopedRealEstateOrdersProvider(widget.scope).notifier).loadMore();
    }
  }

  Future<void> _openSellerChat(RealEstateOrderRecord record) async {
    final listingId = record.listingId;
    if (listingId == null || listingId.isEmpty) return;
    if (!AuthActionGuard.requireAuth(context, ref)) return;
    final session = ref.read(sessionProvider);
    try {
      final conv = await ref
          .read(conversationsRepositoryProvider)
          .startOrGetConversation(listingId, currentUserId: session.userId);
      if (mounted) {
        context.push('/conversations/${conv.id}', extra: conv);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(e.toString())));
      }
    }
  }

  Future<void> _confirmCancel(
    RealEstateOrderRecord record,
    bool isArabic,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(isArabic ? 'تأكيد الإلغاء' : 'Confirm Cancellation'),
        content: Text(
          isArabic
              ? 'هل أنت متأكد من رغبتك في إلغاء "${record.title}"؟'
              : 'Are you sure you want to cancel "${record.title}"?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(isArabic ? 'تراجع' : 'Keep'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFDC2626),
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(isArabic ? 'إلغاء الطلب' : 'Cancel Order'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    try {
      await ref
          .read(scopedRealEstateOrdersProvider(widget.scope).notifier)
          .cancelRecord(record);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              isArabic ? 'تم إلغاء الطلب بنجاح' : 'Request cancelled',
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(e.toString())));
      }
    }
  }

  void _openDetails(RealEstateOrderRecord record) {
    if (record.source == RealEstateRecordSource.liveViewing &&
        record.viewingId != null &&
        record.viewingId!.isNotEmpty) {
      context.push(RouteNames.liveViewingDetailFor(record.viewingId!));
      return;
    }
    if (record.listingId != null && record.listingId!.isNotEmpty) {
      context.push('/listings/${record.listingId}');
    }
  }

  @override
  Widget build(BuildContext context) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final hPad = context.horizontalScreenPadding;
    final session = ref.watch(sessionProvider);
    final state = ref.watch(scopedRealEstateOrdersProvider(widget.scope));
    final notifier = ref.read(
      scopedRealEstateOrdersProvider(widget.scope).notifier,
    );

    final title = widget.scope.isRealEstate
        ? (isArabic ? 'طلبات العقارات' : 'Real Estate Orders')
        : (isArabic
              ? 'طلبات ${widget.scope.localizedTitle(true)}'
              : '${widget.scope.localizedTitle(false)} Orders');

    return Scaffold(
      key: Key('scoped_orders_page_${widget.scope.categorySlug ?? 'global'}'),
      backgroundColor: isDark
          ? AppColors.darkBackground
          : DealOneDesignColors.canvasLight,
      extendBody: true,
      drawer: widget.scope.isRealEstate ? const RealEstateDrawer() : null,
      bottomNavigationBar: widget.scope.isScoped
          ? DealOneSectionBottomNav(
              sectionId: widget.scope.categorySlug!,
              activeTabId: 'orders',
            )
          : null,
      body: SafeArea(
        bottom: false,
        child: !session.isAuthenticated
            ? Column(
                children: [
                  _OrdersHeader(
                    title: title,
                    subtitle: isArabic
                        ? 'الشراء، الإيجار، الحجوزات والمعاينات'
                        : 'Purchases, rentals, reservations & viewings',
                    onRefresh: null,
                  ),
                  Expanded(
                    child: DealOneEmptyStateView(
                      icon: Icons.receipt_long_rounded,
                      title: isArabic
                          ? 'سجّل الدخول لمتابعة طلباتك العقارية'
                          : 'Sign in to view your real estate orders',
                      description: isArabic
                          ? 'تابع طلبات الشراء والإيجار وحجوزات الوحدات ومواعيد المعاينات في مكان واحد.'
                          : 'Track purchases, rentals, unit reservations, and property viewings in one place.',
                      actionLabel: isArabic ? 'تسجيل الدخول' : 'Sign In',
                      onAction: () => context.push(RouteNames.login),
                    ),
                  ),
                  const SizedBox(height: 92),
                ],
              )
            : RefreshIndicator(
                color: DealOneDesignColors.navy,
                onRefresh: () => notifier.loadInitial(),
                child: CustomScrollView(
                  key: PageStorageKey<String>(
                    'scoped_orders_scroll_${widget.scope.categorySlug ?? 'global'}',
                  ),
                  controller: _scrollController,
                  physics: const AlwaysScrollableScrollPhysics(),
                  slivers: [
                    SliverToBoxAdapter(
                      child: _OrdersHeader(
                        title: title,
                        subtitle: isArabic
                            ? 'الشراء، الإيجار، الحجوزات والمعاينات'
                            : 'Purchases, rentals, reservations & viewings',
                        onRefresh: state.isLoading
                            ? null
                            : () => notifier.loadInitial(),
                      ),
                    ),

                    // Filter Tabs Row (Organized horizontal chips)
                    SliverToBoxAdapter(
                      child: SizedBox(
                        height: 44,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          padding: EdgeInsets.symmetric(
                            horizontal: hPad,
                            vertical: 4,
                          ),
                          itemCount: RealEstateOrderFilter.values.length,
                          separatorBuilder: (_, _) => const SizedBox(width: 8),
                          itemBuilder: (context, index) {
                            final filter = RealEstateOrderFilter.values[index];
                            final selected = state.activeFilter == filter;
                            final count = state.countForFilter(filter);
                            return _OrderFilterChip(
                              key: Key('orders_filter_${filter.name}'),
                              label: filter.localizedLabel(isArabic),
                              count: count,
                              selected: selected,
                              onTap: () => notifier.setFilter(filter),
                            );
                          },
                        ),
                      ),
                    ),

                    if (state.isLoading && state.records.isEmpty)
                      const SliverFillRemaining(
                        hasScrollBody: false,
                        child: Center(child: DealOneDotLoader(dotSize: 9)),
                      )
                    else if (state.error != null && state.records.isEmpty)
                      SliverFillRemaining(
                        hasScrollBody: false,
                        child: DealOneErrorStateView(
                          error: state.error!,
                          onRetry: () => notifier.loadInitial(),
                        ),
                      )
                    else if (state.filteredRecords.isEmpty)
                      SliverFillRemaining(
                        hasScrollBody: false,
                        child: DealOneEmptyStateView(
                          icon: Icons.home_work_outlined,
                          title: isArabic
                              ? 'لا توجد معاملات عقارية في هذا التصنيف'
                              : 'No real estate transactions here yet',
                          description: isArabic
                              ? 'ستظهر هنا طلبات الشراء والإيجار وحجوزات الوحدات ومواعيد المعاينات وعروض الأسعار الخاصة بالعقارات.'
                              : 'Your property purchase requests, rentals, unit reservations, viewings, and quotes will appear here.',
                          actionLabel:
                              state.activeFilter != RealEstateOrderFilter.all
                              ? (isArabic ? 'عرض الكل' : 'Show All')
                              : null,
                          onAction:
                              state.activeFilter != RealEstateOrderFilter.all
                              ? () =>
                                    notifier.setFilter(RealEstateOrderFilter.all)
                              : null,
                        ),
                      )
                    else ...[
                      SliverPadding(
                        padding: EdgeInsets.fromLTRB(hPad, 8, hPad, 8),
                        sliver: SliverList(
                          delegate: SliverChildBuilderDelegate(
                            (context, index) {
                              final record = state.filteredRecords[index];
                              final isMutating = state.mutatingIds.contains(
                                record.id,
                              );
                              return _RealEstateOrderCard(
                                record: record,
                                isArabic: isArabic,
                                isMutating: isMutating,
                                onDetailsTap:
                                    (record.listingId != null ||
                                        record.viewingId != null)
                                    ? () => _openDetails(record)
                                    : null,
                                onContactTap: record.listingId != null
                                    ? () => _openSellerChat(record)
                                    : null,
                                onCancelTap: record.canCancel
                                    ? () => _confirmCancel(record, isArabic)
                                    : null,
                                onAcceptQuoteTap: record.canRespondToQuotation
                                    ? () => notifier.respondToQuotation(
                                        record,
                                        accept: true,
                                      )
                                    : null,
                                onRejectQuoteTap: record.canRespondToQuotation
                                    ? () => notifier.respondToQuotation(
                                        record,
                                        accept: false,
                                      )
                                    : null,
                              );
                            },
                            childCount: state.filteredRecords.length,
                          ),
                        ),
                      ),
                      if (state.isLoadingMore)
                        const SliverToBoxAdapter(
                          child: Padding(
                            padding: EdgeInsets.symmetric(vertical: 14),
                            child: Center(
                              child: CircularProgressIndicator.adaptive(),
                            ),
                          ),
                        ),
                    ],

                    const SliverToBoxAdapter(child: SizedBox(height: 96)),
                  ],
                ),
              ),
      ),
    );
  }
}

class _OrdersHeader extends StatelessWidget {
  final String title;
  final String subtitle;
  final VoidCallback? onRefresh;

  const _OrdersHeader({
    required this.title,
    required this.subtitle,
    this.onRefresh,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final hPad = context.horizontalScreenPadding;
    final hasDrawer = Scaffold.maybeOf(context)?.hasDrawer == true;

    return Padding(
      padding: EdgeInsetsDirectional.fromSTEB(hPad, 10, hPad, 6),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.w900,
                    color: isDark
                        ? AppColors.darkTextPrimary
                        : DealOneDesignColors.navy,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColors.textMutedOf(context),
                  ),
                ),
              ],
            ),
          ),
          if (onRefresh != null)
            IconButton(
              key: const Key('real_estate_orders_refresh'),
              onPressed: onRefresh,
              icon: Icon(
                Icons.refresh_rounded,
                color: isDark ? Colors.white70 : DealOneDesignColors.navy,
              ),
            ),
          if (hasDrawer)
            IconButton(
              onPressed: () => Scaffold.maybeOf(context)?.openDrawer(),
              icon: Icon(
                Icons.menu_rounded,
                color: isDark ? Colors.white : DealOneDesignColors.navy,
              ),
            ),
        ],
      ),
    );
  }
}

class _OrderFilterChip extends StatelessWidget {
  final String label;
  final int count;
  final bool selected;
  final VoidCallback onTap;

  const _OrderFilterChip({
    super.key,
    required this.label,
    required this.count,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Material(
      color: selected
          ? (isDark ? const Color(0xFF2B4268) : DealOneDesignColors.navy)
          : (isDark ? AppColors.darkSurface : Colors.white),
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: selected
                  ? (isDark
                        ? const Color(0xFF4B6FA8)
                        : DealOneDesignColors.navy)
                  : (isDark
                        ? AppColors.darkBorder
                        : Colors.black.withValues(alpha: 0.08)),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                  color: selected
                      ? Colors.white
                      : (isDark
                            ? AppColors.darkTextSecondary
                            : DealOneDesignColors.navy),
                ),
              ),
              if (count > 0) ...[
                const SizedBox(width: 5),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 5,
                    vertical: 1,
                  ),
                  decoration: BoxDecoration(
                    color: selected
                        ? Colors.white.withValues(alpha: 0.20)
                        : (isDark
                              ? AppColors.darkSurfaceElevated
                              : DealOneTokens.softTileBg),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    '$count',
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w800,
                      color: selected
                          ? Colors.white
                          : (isDark
                                ? AppColors.darkTextPrimary
                                : DealOneDesignColors.navy),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _RealEstateOrderCard extends StatelessWidget {
  final RealEstateOrderRecord record;
  final bool isArabic;
  final bool isMutating;
  final VoidCallback? onDetailsTap;
  final VoidCallback? onContactTap;
  final VoidCallback? onCancelTap;
  final VoidCallback? onAcceptQuoteTap;
  final VoidCallback? onRejectQuoteTap;

  const _RealEstateOrderCard({
    required this.record,
    required this.isArabic,
    required this.isMutating,
    this.onDetailsTap,
    this.onContactTap,
    this.onCancelTap,
    this.onAcceptQuoteTap,
    this.onRejectQuoteTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final dateFormat = intl.DateFormat('yyyy/MM/dd');
    final dateStr = dateFormat.format(record.createdAt);
    final updatedStr = record.updatedAt != null
        ? dateFormat.format(record.updatedAt!)
        : null;

    return Container(
      key: Key('real_estate_order_card_${record.id}'),
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurface : Colors.white,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(
          color: isDark
              ? AppColors.darkBorder
              : Colors.black.withValues(alpha: 0.07),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top Meta Row: Reference + Transaction Type + Status Badge
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: DealOneTokens.navy.withValues(
                    alpha: isDark ? 0.35 : 0.08,
                  ),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  record.transactionType.localizedLabel(isArabic),
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: isDark
                        ? const Color(0xFF93C5FD)
                        : DealOneDesignColors.navy,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  record.referenceNumber,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textMutedOf(context),
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: record.statusColor.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: record.statusColor.withValues(alpha: 0.35),
                  ),
                ),
                child: Text(
                  record.localizedStatus(isArabic),
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: record.statusColor,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 10),

          // Main Row: Image + Title + Seller + Price + Dates
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(11),
                child: SizedBox(
                  width: 78,
                  height: 78,
                  child: record.imageUrl != null && record.imageUrl!.isNotEmpty
                      ? AppNetworkImage(
                          imageUrl: record.imageUrl!,
                          width: 78,
                          height: 78,
                          variantSize: ImageVariantSize.thumbnail,
                          fit: BoxFit.cover,
                          fallbackIcon: Icons.home_work_outlined,
                        )
                      : Container(
                          color: isDark
                              ? AppColors.darkSurfaceElevated
                              : DealOneTokens.softTileBg,
                          alignment: Alignment.center,
                          child: Icon(
                            Icons.home_work_outlined,
                            size: 28,
                            color: isDark
                                ? Colors.white38
                                : DealOneDesignColors.navy,
                          ),
                        ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      record.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: isDark
                            ? AppColors.darkTextPrimary
                            : DealOneDesignColors.navy,
                      ),
                    ),
                    if (record.sellerName.isNotEmpty) ...[
                      const SizedBox(height: 3),
                      Row(
                        children: [
                          Icon(
                            Icons.business_outlined,
                            size: 13,
                            color: AppColors.textMutedOf(context),
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              record.sellerName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12,
                                color: AppColors.textMutedOf(context),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                    if (record.amount != null && record.amount! > 0) ...[
                      const SizedBox(height: 4),
                      Text(
                        formatDealOnePrice(
                          record.amount!,
                          currency: record.currency,
                          isArabic: isArabic,
                        ),
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w900,
                          color: DealOneDesignColors.amberPrice,
                        ),
                      ),
                    ],
                    const SizedBox(height: 4),
                    Wrap(
                      spacing: 10,
                      runSpacing: 2,
                      children: [
                        Text(
                          isArabic ? 'التاريخ: $dateStr' : 'Date: $dateStr',
                          style: TextStyle(
                            fontSize: 11,
                            color: AppColors.textMutedOf(context),
                          ),
                        ),
                        if (updatedStr != null && updatedStr != dateStr)
                          Text(
                            isArabic
                                ? 'آخر تحديث: $updatedStr'
                                : 'Updated: $updatedStr',
                            style: TextStyle(
                              fontSize: 11,
                              color: AppColors.textMutedOf(context),
                            ),
                          ),
                        if (record.paymentStatus != null &&
                            record.paymentStatus!.isNotEmpty)
                          Text(
                            isArabic
                                ? 'الدفع: ${record.paymentStatus}'
                                : 'Payment: ${record.paymentStatus}',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: DealOneTokens.amberWarm,
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),

          // Actions Row
          if (onDetailsTap != null ||
              onContactTap != null ||
              onCancelTap != null ||
              onAcceptQuoteTap != null) ...[
            const SizedBox(height: 10),
            const Divider(height: 1),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                if (onDetailsTap != null)
                  _OrderActionButton(
                    icon: Icons.visibility_outlined,
                    label: isArabic ? 'التفاصيل' : 'Details',
                    filled: true,
                    onTap: isMutating ? null : onDetailsTap,
                  ),
                if (onContactTap != null)
                  _OrderActionButton(
                    icon: Icons.chat_bubble_outline_rounded,
                    label: isArabic ? 'تواصل مع البائع' : 'Contact',
                    onTap: isMutating ? null : onContactTap,
                  ),
                if (onAcceptQuoteTap != null)
                  _OrderActionButton(
                    icon: Icons.check_circle_outline_rounded,
                    label: isArabic ? 'قبول العرض' : 'Accept Quote',
                    color: const Color(0xFF16A34A),
                    onTap: isMutating ? null : onAcceptQuoteTap,
                  ),
                if (onRejectQuoteTap != null)
                  _OrderActionButton(
                    icon: Icons.cancel_outlined,
                    label: isArabic ? 'رفض العرض' : 'Reject',
                    color: const Color(0xFFDC2626),
                    onTap: isMutating ? null : onRejectQuoteTap,
                  ),
                if (onCancelTap != null)
                  _OrderActionButton(
                    key: Key('cancel_order_btn_${record.id}'),
                    icon: Icons.close_rounded,
                    label: isArabic ? 'إلغاء' : 'Cancel',
                    color: const Color(0xFFDC2626),
                    onTap: isMutating ? null : onCancelTap,
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _OrderActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool filled;
  final Color? color;
  final VoidCallback? onTap;

  const _OrderActionButton({
    super.key,
    required this.icon,
    required this.label,
    this.filled = false,
    this.color,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent =
        color ?? (isDark ? AppColors.darkTextPrimary : DealOneDesignColors.navy);

    if (filled) {
      return ElevatedButton.icon(
        onPressed: onTap,
        icon: Icon(icon, size: 15),
        label: Text(
          label,
          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: DealOneDesignColors.navy,
          foregroundColor: Colors.white,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
          minimumSize: Size.zero,
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(9)),
        ),
      );
    }

    return OutlinedButton.icon(
      onPressed: onTap,
      icon: Icon(icon, size: 15),
      label: Text(
        label,
        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
      ),
      style: OutlinedButton.styleFrom(
        foregroundColor: accent,
        side: BorderSide(color: accent.withValues(alpha: 0.35)),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        minimumSize: Size.zero,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(9)),
      ),
    );
  }
}
