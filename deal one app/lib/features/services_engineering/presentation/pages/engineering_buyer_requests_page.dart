import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:market_space/core/navigation/drawer/config/categories/services_drawer.dart';
import 'package:market_space/core/routing/route_names.dart';
import 'package:market_space/features/activity_hub/application/providers/bookings_provider.dart';
import 'package:market_space/features/activity_hub/domain/entities/booking_entity.dart';
import 'package:market_space/features/activity_hub/presentation/widgets/bookings/booking_card.dart';
import 'package:market_space/features/activity_hub/presentation/widgets/bookings/booking_detail_page.dart';
import 'package:market_space/features/services_engineering/presentation/navigation/engineering_navigation_config.dart';
import 'package:market_space/features/services_engineering/presentation/pages/buyer/urgent_home_service_flow_page.dart';
import 'package:market_space/features/services_engineering/presentation/theme/services_dark_tokens.dart';
import 'package:market_space/features/transactions/application/transaction_center_providers.dart';
import 'package:market_space/features/transactions/domain/entities/transaction_center_entities.dart';

/// Buyer "My Requests" hub for Engineering Services.
///
/// Displays all 8 lifecycle stages:
/// New Requests, Awaiting Quotes, Received Quotes, Negotiations,
/// Pending Approval, Accepted / In Progress, Completed, Cancelled.
/// Backed by real [myBuyerRequestsProvider] strictly scoped to `services`.
class EngineeringBuyerRequestsPage extends ConsumerStatefulWidget {
  final bool embeddedInShell;
  final VoidCallback? onOpenDrawer;

  const EngineeringBuyerRequestsPage({
    super.key,
    this.embeddedInShell = false,
    this.onOpenDrawer,
  });

  @override
  ConsumerState<EngineeringBuyerRequestsPage> createState() =>
      _EngineeringBuyerRequestsPageState();
}

class _EngineeringBuyerRequestsPageState
    extends ConsumerState<EngineeringBuyerRequestsPage>
    with AutomaticKeepAliveClientMixin {
  bool _showUrgentBookings = true;
  EngineeringBuyerRequestBucket _selectedBucket =
      EngineeringBuyerRequestBucket.newRequests;

  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final requestsAsync = ref.watch(myBuyerRequestsProvider);

    final body = Column(
      children: [
        // 8-status horizontal filter strip
        SizedBox(
          height: 50,
          child: ListView.separated(
            key: const PageStorageKey<String>(
              'engineering_buyer_requests_buckets',
            ),
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            itemCount: EngineeringBuyerRequestBucket.values.length + 1,
            separatorBuilder: (_, _) => const SizedBox(width: 8),
            itemBuilder: (context, index) {
              if (index == 0) {
                final selected = _showUrgentBookings;
                return ChoiceChip(
                  key: const Key('buyer_request_bucket_urgent'),
                  label: Text(isArabic ? 'الطلبات الفورية' : 'Urgent Services'),
                  selected: selected,
                  selectedColor: ServicesDarkTokens.amber,
                  backgroundColor: ServicesDarkTokens.surface,
                  labelStyle: TextStyle(
                    color: selected
                        ? Colors.black
                        : ServicesDarkTokens.textPrimary,
                    fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                    fontSize: 12,
                  ),
                  side: BorderSide(
                    color: selected
                        ? ServicesDarkTokens.amber
                        : ServicesDarkTokens.border,
                  ),
                  onSelected: (_) => setState(() => _showUrgentBookings = true),
                );
              }
              final bucket = EngineeringBuyerRequestBucket.values[index - 1];
              final selected = !_showUrgentBookings && bucket == _selectedBucket;
              return ChoiceChip(
                key: Key('buyer_request_bucket_${bucket.id}'),
                label: Text(bucket.localizedLabel(isArabic)),
                selected: selected,
                selectedColor: ServicesDarkTokens.amber,
                backgroundColor: ServicesDarkTokens.surface,
                labelStyle: TextStyle(
                  color: selected
                      ? Colors.black
                      : ServicesDarkTokens.textPrimary,
                  fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                  fontSize: 12,
                ),
                side: BorderSide(
                  color: selected
                      ? ServicesDarkTokens.amber
                      : ServicesDarkTokens.border,
                ),
                onSelected: (_) => setState(() {
                  _showUrgentBookings = false;
                  _selectedBucket = bucket;
                }),
              );
            },
          ),
        ),
        Expanded(
          child: _showUrgentBookings
              ? _buildUrgentBookingsList(context, isArabic)
              : requestsAsync.when(
            loading: () => ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: 4,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (_, _) => Container(
                height: 104,
                decoration: BoxDecoration(
                  color: ServicesDarkTokens.surface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: ServicesDarkTokens.border),
                ),
              ),
            ),
            error: (err, _) => Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      isArabic
                          ? 'تعذر تحميل طلبات الخدمات الهندسية'
                          : 'Failed to load engineering requests',
                      style: const TextStyle(
                        color: ServicesDarkTokens.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 12),
                    ElevatedButton(
                      onPressed: () => ref.invalidate(myBuyerRequestsProvider),
                      child: Text(isArabic ? 'إعادة المحاولة' : 'Retry'),
                    ),
                  ],
                ),
              ),
            ),
            data: (allRequests) {
              final engineeringOnly =
                  EngineeringNavigationConfig.filterEngineeringRequests(
                    allRequests,
                  );
              final filtered = engineeringOnly
                  .where(
                    (req) =>
                        EngineeringNavigationConfig.classifyBuyerRequest(req) ==
                        _selectedBucket,
                  )
                  .toList();

              if (filtered.isEmpty) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.receipt_long_outlined,
                          size: 44,
                          color: ServicesDarkTokens.textSecondary,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          isArabic
                              ? 'لا توجد طلبات في "${_selectedBucket.labelAr}" حالياً'
                              : 'No requests in "${_selectedBucket.labelEn}" yet',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: ServicesDarkTokens.textPrimary,
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 14),
                        FilledButton.icon(
                          onPressed: () => context.push(
                            '${RouteNames.buyerTransactionCenter}?section=services',
                          ),
                          icon: const Icon(Icons.add_rounded, size: 18),
                          label: Text(
                            isArabic
                                ? 'إنشاء طلب خدمة هندسية'
                                : 'Create Engineering Request',
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }

              return RefreshIndicator(
                color: ServicesDarkTokens.amber,
                onRefresh: () async => ref.invalidate(myBuyerRequestsProvider),
                child: ListView.separated(
                  key: PageStorageKey<String>(
                    'engineering_buyer_requests_list_${_selectedBucket.id}',
                  ),
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 110),
                  itemCount: filtered.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (context, index) => _BuyerRequestCard(
                    request: filtered[index],
                    bucket: _selectedBucket,
                    isArabic: isArabic,
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );

    return Scaffold(
      backgroundColor: ServicesDarkTokens.canvas,
      drawer: widget.embeddedInShell ? null : const ServicesDrawer(),
      appBar: AppBar(
        backgroundColor: ServicesDarkTokens.surface,
        foregroundColor: ServicesDarkTokens.textPrimary,
        elevation: 0,
        leading: widget.onOpenDrawer != null
            ? IconButton(
                icon: const Icon(Icons.menu_rounded),
                onPressed: widget.onOpenDrawer,
              )
            : null,
        title: Text(
          isArabic ? 'طلباتي الهندسية' : 'My Requests',
          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 17),
        ),
        actions: [
          IconButton(
            tooltip: isArabic ? 'مركز المعاملات' : 'Transaction Center',
            icon: const Icon(Icons.account_balance_wallet_outlined),
            onPressed: () => context.push(
              '${RouteNames.buyerTransactionCenter}?section=services',
            ),
          ),
        ],
      ),
      body: SafeArea(bottom: false, child: body),
    );
  }

  Widget _buildUrgentBookingsList(BuildContext context, bool isArabic) {
    final bookingsState = ref.watch(bookingsProvider);
    return bookingsState.items.when(
      loading: () => ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: 3,
        separatorBuilder: (_, _) => const SizedBox(height: 12),
        itemBuilder: (_, _) => Container(
          height: 104,
          decoration: BoxDecoration(
            color: ServicesDarkTokens.surface,
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
      error: (err, _) => Center(
        child: Text(
          isArabic ? 'تعذر تحميل الطلبات الفورية.' : 'Unable to load urgent bookings.',
          style: const TextStyle(color: ServicesDarkTokens.textSecondary),
        ),
      ),
      data: (allBookings) {
        final urgent = allBookings
            .where(
              (b) =>
                  b.category == BookingCategory.servicesEngineering ||
                  b.type == BookingType.plumbing ||
                  b.type == BookingType.electricity ||
                  b.type == BookingType.airConditioning ||
                  b.type == BookingType.engineering ||
                  b.type == BookingType.construction,
            )
            .toList();

        if (urgent.isEmpty) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.flash_on_rounded,
                    size: 44,
                    color: ServicesDarkTokens.amber,
                  ),
                  const SizedBox(height: 10),
                  Text(
                    isArabic
                        ? 'لا توجد طلبات خدمات فورية حالياً'
                        : 'No urgent home service requests yet',
                    style: const TextStyle(
                      color: ServicesDarkTokens.textPrimary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 14),
                  FilledButton.icon(
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const UrgentHomeServiceFlowPage(),
                      ),
                    ),
                    icon: const Icon(Icons.add_rounded, size: 18),
                    label: Text(
                      isArabic ? 'طلب خدمة فورية للمنزل' : 'Request Urgent Service',
                    ),
                  ),
                ],
              ),
            ),
          );
        }

        return RefreshIndicator(
          onRefresh: () =>
              ref.read(bookingsProvider.notifier).loadBookings(refresh: true),
          child: ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
            itemCount: urgent.length,
            separatorBuilder: (_, _) => const SizedBox(height: 12),
            itemBuilder: (context, index) {
              final booking = urgent[index];
              return GestureDetector(
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (detailCtx) => BookingDetailPage(
                      booking: booking,
                      onContactTap: booking.canContactProvider
                          ? () {
                              Navigator.of(detailCtx).pop();
                              context.go(RouteNames.conversations);
                            }
                          : null,
                      onCancelTap: booking.canCancel
                          ? () => ref
                              .read(bookingsProvider.notifier)
                              .cancelBooking(booking.id)
                          : null,
                    ),
                  ),
                ),
                child: BookingCard(
                  booking: booking,
                  onContactTap: booking.canContactProvider
                      ? () => context.go(RouteNames.conversations)
                      : null,
                  onCancelTap: booking.canCancel
                      ? () => ref
                          .read(bookingsProvider.notifier)
                          .cancelBooking(booking.id)
                      : null,
                ),
              );
            },
          ),
        );
      },
    );
  }
}

class _BuyerRequestCard extends StatelessWidget {
  final BuyerRequestEntity request;
  final EngineeringBuyerRequestBucket bucket;
  final bool isArabic;

  const _BuyerRequestCard({
    required this.request,
    required this.bucket,
    required this.isArabic,
  });

  @override
  Widget build(BuildContext context) {
    final isProjectStage =
        bucket == EngineeringBuyerRequestBucket.accepted ||
        bucket == EngineeringBuyerRequestBucket.inProgress ||
        bucket == EngineeringBuyerRequestBucket.completed;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: ServicesDarkTokens.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: ServicesDarkTokens.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  request.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: ServicesDarkTokens.textPrimary,
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: ServicesDarkTokens.amber.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  bucket.localizedLabel(isArabic),
                  style: const TextStyle(
                    color: ServicesDarkTokens.amber,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          if (request.description.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              request.description,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: ServicesDarkTokens.textSecondary,
                fontSize: 12.5,
              ),
            ),
          ],
          const SizedBox(height: 10),
          Row(
            children: [
              Text(
                '#${request.reference}',
                style: const TextStyle(
                  color: ServicesDarkTokens.textSecondary,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const Spacer(),
              TextButton.icon(
                onPressed: () {
                  if (isProjectStage) {
                    context.push(
                      RouteNames.engineeringProjectDetailFor(request.id),
                    );
                  } else {
                    context.push(
                      RouteNames.engineeringQuoteDetailFor(request.id),
                    );
                  }
                },
                icon: Icon(
                  isProjectStage
                      ? Icons.architecture_rounded
                      : Icons.request_quote_outlined,
                  size: 16,
                ),
                label: Text(
                  isProjectStage
                      ? (isArabic ? 'فتح المشروع' : 'Open Project')
                      : (isArabic
                            ? 'عروض الأسعار (${request.offersCount})'
                            : 'Quotes (${request.offersCount})'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
