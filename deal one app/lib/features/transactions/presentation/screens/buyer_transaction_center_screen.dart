import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:market_space/core/theme/app_colors.dart';
import 'package:market_space/features/activity_hub/application/providers/bookings_provider.dart';
import 'package:market_space/features/activity_hub/application/providers/rfq_provider.dart';
import 'package:market_space/features/activity_hub/domain/entities/booking_entity.dart';
import 'package:market_space/features/activity_hub/domain/entities/rfq_entity.dart';
import 'package:market_space/features/activity_hub/presentation/widgets/bookings/booking_detail_page.dart';
import 'package:market_space/features/building_materials/presentation/pages/building_materials_rfq_quotations_page.dart';
import 'package:market_space/features/building_materials/presentation/pages/create_building_materials_rfq_page.dart';
import 'package:market_space/features/purchase_requests/application/providers/purchase_requests_providers.dart';
import 'package:market_space/features/purchase_requests/domain/entities/purchase_request_entity.dart';
import 'package:market_space/features/transactions/application/transaction_center_providers.dart';
import 'package:market_space/features/transactions/domain/entities/transaction_center_entities.dart';
import 'package:market_space/features/transactions/presentation/screens/request_offers_screen.dart';

/// Unified Buyer Transaction Center combining:
/// 1. Buyer Requests (`myBuyerRequestsProvider`)
/// 2. RFQs & Quotations (`rfqProvider`)
/// 3. Purchase Requests (`buyerPurchaseRequestsProvider`)
/// 4. Service & Inspection Bookings (`bookingsProvider`)
class BuyerTransactionCenterScreen extends ConsumerStatefulWidget {
  final String? initialSectionSlug;

  const BuyerTransactionCenterScreen({super.key, this.initialSectionSlug});

  @override
  ConsumerState<BuyerTransactionCenterScreen> createState() =>
      _BuyerTransactionCenterScreenState();
}

class _BuyerTransactionCenterScreenState
    extends ConsumerState<BuyerTransactionCenterScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(
      length: widget.initialSectionSlug == 'fashion' ? 2 : 4,
      vsync: this,
    );
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  void _refreshAll() {
    if (widget.initialSectionSlug == 'fashion') {
      ref.invalidate(sectionBuyerRequestsProvider('fashion'));
      ref.invalidate(buyerPurchaseRequestsByCategoryProvider('fashion'));
      return;
    }
    ref.invalidate(myBuyerRequestsProvider);
    ref.read(rfqProvider.notifier).loadRfqs(refresh: true);
    ref.read(buyerPurchaseRequestsProvider.notifier).load();
    ref.read(bookingsProvider.notifier).loadBookings(refresh: true);
  }

  @override
  Widget build(BuildContext context) {
    final isFashionScoped = widget.initialSectionSlug == 'fashion';
    final requestsAsync = isFashionScoped
        ? ref.watch(sectionBuyerRequestsProvider('fashion'))
        : ref.watch(myBuyerRequestsProvider);
    final purchaseAsync = isFashionScoped
        ? ref.watch(buyerPurchaseRequestsByCategoryProvider('fashion'))
        : ref.watch(buyerPurchaseRequestsProvider);
    final rfqState = isFashionScoped ? null : ref.watch(rfqProvider);
    final bookingsState = isFashionScoped ? null : ref.watch(bookingsProvider);

    final reqCount = requestsAsync.valueOrNull?.length ?? 0;
    final rfqCount = rfqState?.items.valueOrNull?.length ?? 0;
    final prCount = purchaseAsync.valueOrNull?.length ?? 0;
    final bookingCount = bookingsState?.items.valueOrNull?.length ?? 0;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          title: const Text(
            'مركز تعاملات المشتري',
            style: TextStyle(fontWeight: FontWeight.w800),
          ),
          actions: [
            IconButton(
              tooltip: 'تحديث الكل',
              icon: const Icon(Icons.refresh_rounded),
              onPressed: _refreshAll,
            ),
          ],
          bottom: TabBar(
            controller: _tabController,
            isScrollable: true,
            tabAlignment: TabAlignment.start,
            tabs: isFashionScoped
                ? [
                    Tab(text: 'طلبات الأزياء ($reqCount)'),
                    Tab(text: 'طلبات الشراء ($prCount)'),
                  ]
                : [
                    Tab(text: 'طلبات الاحتياج ($reqCount)'),
                    Tab(text: 'طلبات التسعير ($rfqCount)'),
                    Tab(text: 'طلبات الشراء ($prCount)'),
                    Tab(text: 'الحجوزات ($bookingCount)'),
                  ],
          ),
        ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () {
            if (!isFashionScoped && _tabController.index == 1) {
              Navigator.of(context, rootNavigator: true).push<bool>(
                MaterialPageRoute<bool>(
                  builder: (_) => const CreateBuildingMaterialsRfqPage(),
                ),
              );
            } else {
              _showCreateRequestSheet(context, ref);
            }
          },
          icon: const Icon(Icons.add_rounded),
          label: const Text('طلب جديد'),
        ),
        body: TabBarView(
          controller: _tabController,
          children: isFashionScoped
              ? [
                  _buildBuyerRequestsTab(requestsAsync, sectionSlug: 'fashion'),
                  _buildPurchaseRequestsTab(
                    purchaseAsync,
                    categorySlug: 'fashion',
                  ),
                ]
              : [
                  _buildBuyerRequestsTab(requestsAsync),
                  _buildRfqsTab(rfqState!),
                  _buildPurchaseRequestsTab(purchaseAsync),
                  _buildBookingsTab(bookingsState!),
                ],
        ),
      ),
    );
  }

  Widget _buildBuyerRequestsTab(
    AsyncValue<List<BuyerRequestEntity>> requestsAsync, {
    String? sectionSlug,
  }) {
    void reload() {
      if (sectionSlug != null) {
        ref.invalidate(sectionBuyerRequestsProvider(sectionSlug));
      } else {
        ref.invalidate(myBuyerRequestsProvider);
      }
    }

    return requestsAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (err, _) => _buildErrorState(
        message: 'تعذر تحميل طلبات الاحتياج',
        onRetry: reload,
      ),
      data: (requests) {
        if (requests.isEmpty) {
          return _buildEmptyState(
            icon: Icons.inbox_outlined,
            title: 'لا توجد طلبات احتياج حالياً',
            subtitle: 'أنشئ طلبك الأول لاستقبال عروض متعددة من البائعين',
          );
        }
        return RefreshIndicator(
          onRefresh: () async => reload(),
          child: ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
            itemCount: requests.length,
            separatorBuilder: (_, _) => const SizedBox(height: 12),
            itemBuilder: (context, index) => _BuyerRequestCard(
              request: requests[index],
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => RequestOffersScreen(request: requests[index]),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildRfqsTab(RfqState rfqState) {
    return rfqState.items.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (_, _) => _buildErrorState(
        message: 'تعذر تحميل طلبات التسعير',
        onRetry: () => ref.read(rfqProvider.notifier).loadRfqs(refresh: true),
      ),
      data: (rfqs) {
        if (rfqs.isEmpty) {
          return _buildEmptyState(
            icon: Icons.request_quote_outlined,
            title: 'لا توجد طلبات تسعير حالياً',
            subtitle: 'أنشئ طلب تسعير لتوزيعه على الموردين واستقبال عروضهم',
          );
        }
        return RefreshIndicator(
          onRefresh: () =>
              ref.read(rfqProvider.notifier).loadRfqs(refresh: true),
          child: ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
            itemCount: rfqs.length,
            separatorBuilder: (_, _) => const SizedBox(height: 12),
            itemBuilder: (context, index) {
              final rfq = rfqs[index];
              return _TransactionRfqCard(
                rfq: rfq,
                onTap: () => Navigator.of(context, rootNavigator: true).push(
                  MaterialPageRoute<void>(
                    builder: (_) => BuildingMaterialsRfqQuotationsPage(
                      rfqId: rfq.id,
                      initialRfq: rfq,
                    ),
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }

  Widget _buildPurchaseRequestsTab(
    AsyncValue<List<PurchaseRequestEntity>> purchaseAsync, {
    String? categorySlug,
  }) {
    void reload() {
      if (categorySlug != null) {
        ref.invalidate(buyerPurchaseRequestsByCategoryProvider(categorySlug));
      } else {
        ref.read(buyerPurchaseRequestsProvider.notifier).load();
      }
    }

    return purchaseAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (_, _) =>
          _buildErrorState(message: 'تعذر تحميل طلبات الشراء', onRetry: reload),
      data: (items) {
        if (items.isEmpty) {
          return _buildEmptyState(
            icon: Icons.shopping_bag_outlined,
            title: 'لا توجد طلبات شراء حالياً',
            subtitle: 'طلبات الشراء المباشر من المنتجات ستظهر هنا لمتابعتها',
          );
        }
        return RefreshIndicator(
          onRefresh: () async => reload(),
          child: ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
            itemCount: items.length,
            separatorBuilder: (_, _) => const SizedBox(height: 12),
            itemBuilder: (context, index) =>
                _PurchaseRequestSummaryCard(item: items[index]),
          ),
        );
      },
    );
  }

  Widget _buildBookingsTab(BookingsState bookingsState) {
    return bookingsState.items.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (_, _) => _buildErrorState(
        message: 'تعذر تحميل الحجوزات',
        onRetry: () =>
            ref.read(bookingsProvider.notifier).loadBookings(refresh: true),
      ),
      data: (bookings) {
        if (bookings.isEmpty) {
          return _buildEmptyState(
            icon: Icons.calendar_month_outlined,
            title: 'لا توجد حجوزات حالياً',
            subtitle: 'حجوزات الخدمات الفورية والمعاينات ستظهر هنا مع مراحلها',
          );
        }
        return RefreshIndicator(
          onRefresh: () =>
              ref.read(bookingsProvider.notifier).loadBookings(refresh: true),
          child: ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
            itemCount: bookings.length,
            separatorBuilder: (_, _) => const SizedBox(height: 12),
            itemBuilder: (context, index) {
              final booking = bookings[index];
              return _BookingSummaryCard(
                booking: booking,
                onTap: () => Navigator.of(context, rootNavigator: true).push(
                  MaterialPageRoute<void>(
                    builder: (_) => BookingDetailPage(booking: booking),
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }

  Widget _buildErrorState({
    required String message,
    required VoidCallback onRetry,
  }) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, size: 48, color: Colors.redAccent),
            const SizedBox(height: 12),
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: onRetry,
              child: const Text('إعادة المحاولة'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState({
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 52, color: Colors.grey),
            const SizedBox(height: 12),
            Text(
              title,
              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
            ),
            const SizedBox(height: 6),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.grey, fontSize: 13),
            ),
          ],
        ),
      ),
    );
  }

  void _showCreateRequestSheet(BuildContext context, WidgetRef ref) {
    final titleCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    String selectedSection = widget.initialSectionSlug ?? 'appliances-decor';

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(
          left: 16,
          right: 16,
          top: 20,
          bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
        ),
        child: Directionality(
          textDirection: TextDirection.rtl,
          child: StatefulBuilder(
            builder: (ctx, setState) => Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'إنشاء طلب احتياج مستقل',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),
                if (widget.initialSectionSlug != 'fashion')
                  DropdownButtonFormField<String>(
                    initialValue: selectedSection,
                    decoration: const InputDecoration(labelText: 'القسم'),
                    items: const [
                      DropdownMenuItem(
                        value: 'real-estate',
                        child: Text('العقارات والأراضي'),
                      ),
                      DropdownMenuItem(
                        value: 'appliances-decor',
                        child: Text('الأجهزة والديكور'),
                      ),
                      DropdownMenuItem(
                        value: 'services',
                        child: Text('الخدمات'),
                      ),
                      DropdownMenuItem(
                        value: 'building-materials',
                        child: Text('مواد البناء'),
                      ),
                      DropdownMenuItem(value: 'cars', child: Text('السيارات')),
                      DropdownMenuItem(
                        value: 'fashion',
                        child: Text('الأزياء والملابس'),
                      ),
                    ],
                    onChanged: (v) {
                      if (v != null) setState(() => selectedSection = v);
                    },
                  ),
                const SizedBox(height: 10),
                TextField(
                  controller: titleCtrl,
                  decoration: const InputDecoration(labelText: 'عنوان الطلب'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: descCtrl,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'التفاصيل والمواصفات',
                  ),
                ),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: () async {
                    if (titleCtrl.text.trim().length < 3 ||
                        descCtrl.text.trim().length < 5) {
                      return;
                    }
                    final repo = ref.read(transactionCenterRepositoryProvider);
                    await repo.createBuyerRequest(
                      sectionSlug: selectedSection,
                      title: titleCtrl.text,
                      description: descCtrl.text,
                      idempotencyKey:
                          'br-${DateTime.now().millisecondsSinceEpoch}',
                    );
                    ref.invalidate(myBuyerRequestsProvider);
                    if (ctx.mounted) Navigator.of(ctx).pop();
                  },
                  child: const Text('نشر الطلب'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

String _arabicSectionLabel(String slug) {
  switch (slug.toLowerCase()) {
    case 'real-estate':
      return 'العقارات والأراضي';
    case 'appliances-decor':
    case 'home-appliances':
      return 'الأجهزة والديكور';
    case 'services':
    case 'engineering-services':
      return 'الخدمات والهندسة';
    case 'building-materials':
      return 'مواد البناء';
    case 'cars':
      return 'السيارات';
    case 'fashion':
      return 'الأزياء والملابس';
    default:
      return slug;
  }
}

String _arabicStatusLabel(String raw) {
  switch (raw.toUpperCase()) {
    case 'PUBLISHED':
    case 'OPEN':
    case 'SUBMITTED':
      return 'منشور';
    case 'DRAFT':
      return 'مسودة';
    case 'PENDING':
    case 'PENDING_SELLER':
    case 'UNDER_REVIEW':
      return 'قيد المراجعة';
    case 'IN_NEGOTIATION':
    case 'NEGOTIATING':
      return 'قيد التفاوض';
    case 'QUOTED':
    case 'QUOTATIONS_RECEIVED':
      return 'عروض مستلمة';
    case 'ACCEPTED':
    case 'APPROVED':
    case 'CONFIRMED':
    case 'AWARDED':
      return 'مقبول';
    case 'COMPLETED':
      return 'مكتمل';
    case 'REJECTED':
      return 'مرفوض';
    case 'CANCELLED':
    case 'CLOSED':
    case 'EXPIRED':
      return 'ملغي / منتهي';
    default:
      return raw;
  }
}

class _BuyerRequestCard extends StatelessWidget {
  final BuyerRequestEntity request;
  final VoidCallback onTap;

  const _BuyerRequestCard({required this.request, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      request.reference,
                      style: const TextStyle(fontSize: 12, color: Colors.grey),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Chip(label: Text(_arabicStatusLabel(request.status))),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                request.title,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                request.description,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 8),
              Text(
                'القسم: ${_arabicSectionLabel(request.sectionSlug)} · العروض المستلمة: ${request.offersCount}',
                style: const TextStyle(fontSize: 12, color: Colors.grey),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TransactionRfqCard extends StatelessWidget {
  final RfqRequestEntity rfq;
  final VoidCallback onTap;

  const _TransactionRfqCard({required this.rfq, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      rfq.referenceNumber.isNotEmpty
                          ? rfq.referenceNumber
                          : 'طلب تسعير',
                      style: const TextStyle(fontSize: 12, color: Colors.grey),
                    ),
                  ),
                  Chip(label: Text(_arabicStatusLabel(rfq.rawStatus))),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                rfq.title,
                style: const TextStyle(
                  fontSize: 15.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                '${rfq.requestedItemsCount} بند · ${rfq.quotationsCount} عرض سعر · ${rfq.deliveryLocation}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 12.5, color: Colors.grey),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PurchaseRequestSummaryCard extends StatelessWidget {
  final PurchaseRequestEntity item;

  const _PurchaseRequestSummaryCard({required this.item});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    item.reference,
                    style: const TextStyle(fontSize: 12, color: Colors.grey),
                  ),
                ),
                Chip(label: Text(item.status.label(true))),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              item.listingTitle ?? 'طلب شراء',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'الكمية: ${item.quantity}',
                  style: const TextStyle(fontSize: 12.5, color: Colors.grey),
                ),
                Text(
                  '${item.totalAmount.toStringAsFixed(0)} ${item.currency}',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    color: AppColors.primaryOf(context),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _BookingSummaryCard extends StatelessWidget {
  final BookingEntity booking;
  final VoidCallback onTap;

  const _BookingSummaryCard({required this.booking, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      booking.referenceCode ?? booking.id,
                      style: const TextStyle(fontSize: 12, color: Colors.grey),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  Chip(label: Text(_arabicStatusLabel(booking.rawStatus))),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                booking.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                '${booking.bookingDate != null ? '${booking.bookingDate!.year}-${booking.bookingDate!.month.toString().padLeft(2, '0')}-${booking.bookingDate!.day.toString().padLeft(2, '0')}' : ''} ${booking.bookingTime ?? ''}'
                    .trim(),
                style: const TextStyle(fontSize: 12.5, color: Colors.grey),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
