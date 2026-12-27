import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:market_space/core/design_system/deal_one_design_tokens.dart';
import 'package:market_space/core/navigation/config/deal_one_navigation_tokens.dart';
import 'package:market_space/core/providers/core_providers.dart';
import 'package:market_space/core/routing/route_names.dart';
import 'package:market_space/features/appliances_decor/application/providers/electronics_decor_config_provider.dart';
import 'package:market_space/features/appliances_decor/presentation/screens/appliances_orders_screen.dart';
import 'package:market_space/features/appliances_decor/seller_studio/presentation/widgets/studio_components.dart';
import 'package:market_space/features/seller_center/application/providers/my_ads_providers.dart';
import 'package:market_space/features/seller_center/domain/entities/my_ads_models.dart';
import 'package:market_space/features/seller_center/domain/entities/seller_center_entities.dart';

/// Screen 2 — Product Center for Appliances & Decor Seller Studio (Core v1).
/// Uses server-side filtering, debounced search, pagination via `myAdsControllerProvider`
/// and stock/price updates via `PATCH /seller-center/commerce/products/:id/pricing-stock`.
class AppliancesStudioProductsTab extends ConsumerStatefulWidget {
  final MyAdsStatusFilter? initialFilter;

  const AppliancesStudioProductsTab({super.key, this.initialFilter});

  @override
  ConsumerState<AppliancesStudioProductsTab> createState() =>
      _AppliancesStudioProductsTabState();
}

class _AppliancesStudioProductsTabState
    extends ConsumerState<AppliancesStudioProductsTab> {
  final TextEditingController _searchCtrl = TextEditingController();
  final ScrollController _scrollCtrl = ScrollController();
  Timer? _debounce;
  String _stockFilter = 'all'; // all | low | out
  bool _isUpdatingStock = false;

  @override
  void initState() {
    super.initState();
    _scrollCtrl.addListener(_onScroll);
    if (widget.initialFilter != null) {
      Future.microtask(() {
        if (!mounted) return;
        ref
            .read(
              myAdsDepartmentControllerProvider(kHomeAppliancesDepartmentSlug)
                  .notifier,
            )
            .setFilter(widget.initialFilter!);
      });
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchCtrl.dispose();
    _scrollCtrl.removeListener(_onScroll);
    _scrollCtrl.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scrollCtrl.hasClients) return;
    if (_scrollCtrl.position.pixels >=
        _scrollCtrl.position.maxScrollExtent - 320) {
      ref
          .read(
            myAdsDepartmentControllerProvider(kHomeAppliancesDepartmentSlug)
                .notifier,
          )
          .loadMore();
    }
  }

  void _onSearchChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), () {
      if (!mounted) return;
      ref
          .read(
            myAdsDepartmentControllerProvider(kHomeAppliancesDepartmentSlug)
                .notifier,
          )
          .setSearchQuery(value.trim());
    });
  }

  Future<void> _openQuickStockPriceDialog(SellerListingItemEntity item) async {
    await context.push(RouteNames.appliancesPriceInventory);
    return;
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final priceCtrl = TextEditingController(
      text: item.price.toStringAsFixed(0),
    );
    final qtyCtrl = TextEditingController(
      text: (item.availableQuantity ?? 0).toString(),
    );

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(isArabic ? 'تحديث السعر والمخزون' : 'Update Price & Stock'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              item.title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: priceCtrl,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: isArabic ? 'السعر (ج.م)' : 'Price (EGP)',
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: qtyCtrl,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: isArabic ? 'الكمية المتاحة' : 'Available Quantity',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(isArabic ? 'إلغاء' : 'Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(isArabic ? 'حفظ' : 'Save'),
          ),
        ],
      ),
    );

    if (confirmed != true || _isUpdatingStock) return;
    final newPrice = double.tryParse(priceCtrl.text.trim());
    final newQty = int.tryParse(qtyCtrl.text.trim());
    if (newPrice == null || newPrice < 0 || newQty == null || newQty < 0) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isArabic
                ? 'يرجى إدخال سعر وكمية صالحة'
                : 'Please enter valid price and quantity',
          ),
        ),
      );
      return;
    }

    setState(() => _isUpdatingStock = true);
    try {
      await ref.read(apiClientProvider).patch(
        '/seller-center/commerce/products/${item.id}/pricing-stock',
        data: {'price': newPrice, 'availableQuantity': newQty},
      );
      if (!mounted) return;
      await ref
          .read(
            myAdsDepartmentControllerProvider(kHomeAppliancesDepartmentSlug)
                .notifier,
          )
          .refreshAll();
      ref.invalidate(sellerCommerceDashboardProvider);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isArabic
                ? 'تم تحديث السعر والمخزون بنجاح'
                : 'Price & stock updated',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isArabic ? 'تعذر التحديث: $e' : 'Update failed: $e',
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _isUpdatingStock = false);
    }
  }

  Future<void> _confirmAndDelete(SellerListingItemEntity item) async {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(isArabic ? 'حذف المنتج' : 'Delete Product'),
        content: Text(
          isArabic
              ? 'هل أنت متأكد من حذف "${item.title}"؟'
              : 'Are you sure you want to delete "${item.title}"?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(isArabic ? 'إلغاء' : 'Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: DealOneTokens.dangerRed,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(isArabic ? 'حذف' : 'Delete'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    await ref
        .read(
          myAdsDepartmentControllerProvider(kHomeAppliancesDepartmentSlug)
              .notifier,
        )
        .deleteAd(item.id);
    ref.invalidate(sellerCommerceDashboardProvider);
  }

  @override
  Widget build(BuildContext context) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final adsState = ref.watch(
      myAdsDepartmentControllerProvider(kHomeAppliancesDepartmentSlug),
    );
    final config = ref.watch(electronicsDecorConfigProvider).valueOrNull;
    final lowThreshold = config?.lowStockThreshold ?? 5;

    final allItems = adsState.visibleItems;
    final filteredItems = switch (_stockFilter) {
      'low' => allItems
          .where(
            (i) =>
                (i.availableQuantity ?? 0) > 0 &&
                (i.availableQuantity ?? 0) <= lowThreshold,
          )
          .toList(),
      'out' => allItems.where((i) => (i.availableQuantity ?? 0) <= 0).toList(),
      _ => allItems,
    };

    final statusFilters = const [
      MyAdsStatusFilter.all,
      MyAdsStatusFilter.published,
      MyAdsStatusFilter.draft,
      MyAdsStatusFilter.pending,
      MyAdsStatusFilter.rejected,
      MyAdsStatusFilter.paused,
      MyAdsStatusFilter.adminSuspended,
    ];

    return Column(
      children: [
        // Search + Add Product Row
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _searchCtrl,
                  onChanged: _onSearchChanged,
                  decoration: InputDecoration(
                    hintText: isArabic
                        ? 'ابحث باسم المنتج...'
                        : 'Search products...',
                    prefixIcon: const Icon(Icons.search_rounded, size: 20),
                    isDense: true,
                    filled: true,
                    fillColor: DealOneTokens.inputFillOf(context),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              FilledButton.icon(
                key: const Key('studio_add_product_button'),
                onPressed: () => context.push(
                  '${RouteNames.createListing}?category=$kHomeAppliancesDepartmentSlug',
                ),
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 12,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                icon: const Icon(Icons.add_rounded, size: 18),
                label: Text(isArabic ? 'إضافة' : 'Add'),
              ),
            ],
          ),
        ),

        // Server-side Status Filters + Stock Filters
        SizedBox(
          height: 40,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            children: [
              ...statusFilters.map((f) {
                final selected =
                    _stockFilter == 'all' && adsState.filter == f;
                return Padding(
                  padding: const EdgeInsetsDirectional.only(end: 8),
                  child: ChoiceChip(
                    label: Text(f.label(isArabic: isArabic)),
                    selected: selected,
                    onSelected: (_) {
                      setState(() => _stockFilter = 'all');
                      ref
                          .read(
                            myAdsDepartmentControllerProvider(
                              kHomeAppliancesDepartmentSlug,
                            ).notifier,
                          )
                          .setFilter(f);
                    },
                  ),
                );
              }),
              Padding(
                padding: const EdgeInsetsDirectional.only(end: 8),
                child: ChoiceChip(
                  label: Text(isArabic ? 'مخزون منخفض' : 'Low Stock'),
                  selected: _stockFilter == 'low',
                  onSelected: (_) => setState(() => _stockFilter = 'low'),
                ),
              ),
              ChoiceChip(
                label: Text(isArabic ? 'نفد المخزون' : 'Out of Stock'),
                selected: _stockFilter == 'out',
                onSelected: (_) => setState(() => _stockFilter = 'out'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),

        // Product List
        Expanded(
          child: adsState.isLoadingInitial && adsState.items.isEmpty
              ? const StudioLoadingState()
              : adsState.error != null && adsState.items.isEmpty
                  ? StudioErrorState(
                      error: adsState.error!,
                      onRetry: () =>
                          ref.read(myAdsDepartmentControllerProvider(kHomeAppliancesDepartmentSlug).notifier).refreshAll(),
                    )
                  : filteredItems.isEmpty
                      ? StudioEmptyState(
                          icon: Icons.inventory_2_outlined,
                          title: isArabic
                              ? 'لا توجد منتجات مطابقة'
                              : 'No Matching Products',
                          description: isArabic
                              ? 'أضف منتجاً جديداً أو جرّب تغيير الفلتر الحالي.'
                              : 'Add a new product or try changing the current filter.',
                          actionLabel: isArabic ? 'إضافة منتج' : 'Add Product',
                          onAction: () => context.push(
                            '${RouteNames.createListing}?categorySlug=$kHomeAppliancesDepartmentSlug',
                          ),
                        )
                      : RefreshIndicator(
                          onRefresh: () => ref
                              .read(myAdsDepartmentControllerProvider(kHomeAppliancesDepartmentSlug).notifier)
                              .refreshAll(),
                          child: ListView.builder(
                            controller: _scrollCtrl,
                            padding: EdgeInsets.fromLTRB(
                              16,
                              4,
                              16,
                              DealOneBottomNavTokens.safeScrollBottomPadding(
                                    context,
                                  ) +
                                  16,
                            ),
                            itemCount:
                                filteredItems.length +
                                (adsState.isLoadingMore ? 1 : 0),
                            itemBuilder: (context, index) {
                              if (index >= filteredItems.length) {
                                return const Padding(
                                  padding: EdgeInsets.all(16),
                                  child: StudioLoadingState(),
                                );
                              }
                              final item = filteredItems[index];
                              return _StudioProductCard(
                                item: item,
                                lowThreshold: lowThreshold,
                                isBusy: adsState.busyListingIds
                                    .contains(item.id),
                                onOpenDetail: () => context.push(
                                  RouteNames.sellerListingDetailFor(item.id),
                                ),
                                onEdit: () => context.push(
                                  RouteNames.sellerListingEditFor(item.id),
                                ),
                                onUpdateStock: () =>
                                    _openQuickStockPriceDialog(item),
                                onTogglePause: () async {
                                  if (item.isPaused) {
                                    await ref
                                        .read(myAdsDepartmentControllerProvider(kHomeAppliancesDepartmentSlug).notifier)
                                        .resumeAd(item.id);
                                  } else {
                                    await ref
                                        .read(myAdsDepartmentControllerProvider(kHomeAppliancesDepartmentSlug).notifier)
                                        .pauseAd(item.id);
                                  }
                                  ref.invalidate(
                                    sellerCommerceDashboardProvider,
                                  );
                                },
                                onDuplicate: () async {
                                  await ref
                                      .read(myAdsDepartmentControllerProvider(kHomeAppliancesDepartmentSlug).notifier)
                                      .duplicateAd(item.id);
                                  ref.invalidate(
                                    sellerCommerceDashboardProvider,
                                  );
                                },
                                onDelete: () => _confirmAndDelete(item),
                              );
                            },
                          ),
                        ),
        ),
      ],
    );
  }
}

class _StudioProductCard extends StatelessWidget {
  final SellerListingItemEntity item;
  final int lowThreshold;
  final bool isBusy;
  final VoidCallback onOpenDetail;
  final VoidCallback onEdit;
  final VoidCallback onUpdateStock;
  final VoidCallback onTogglePause;
  final VoidCallback onDuplicate;
  final VoidCallback onDelete;

  const _StudioProductCard({
    required this.item,
    required this.lowThreshold,
    required this.isBusy,
    required this.onOpenDetail,
    required this.onEdit,
    required this.onUpdateStock,
    required this.onTogglePause,
    required this.onDuplicate,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final imageUrl = item.thumbnailUrl;
    final qty = item.availableQuantity ?? 0;

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        onTap: onOpenDetail,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: DealOneTokens.cardSurfaceOf(context),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: DealOneTokens.cardBorderOf(context)),
          ),
          child: Column(
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      width: 72,
                      height: 72,
                      color: DealOneTokens.softTileBgOf(context),
                      child: (imageUrl != null && imageUrl.isNotEmpty)
                          ? Image.network(
                              imageUrl,
                              fit: BoxFit.cover,
                              errorBuilder: (_, _, _) => Icon(
                                Icons.image_not_supported_outlined,
                                color: DealOneTokens.textSecondaryOf(context),
                              ),
                            )
                          : Icon(
                              Icons.inventory_2_outlined,
                              color: DealOneTokens.textSecondaryOf(context),
                            ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                item.title,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w700,
                                  color: DealOneTokens.textPrimaryOf(context),
                                ),
                              ),
                            ),
                            PopupMenuButton<String>(
                              enabled: !isBusy,
                              onSelected: (val) {
                                switch (val) {
                                  case 'edit':
                                    onEdit();
                                  case 'stock':
                                    onUpdateStock();
                                  case 'toggle':
                                    onTogglePause();
                                  case 'duplicate':
                                    onDuplicate();
                                  case 'delete':
                                    onDelete();
                                }
                              },
                              itemBuilder: (_) => [
                                PopupMenuItem(
                                  value: 'edit',
                                  child: Text(isArabic ? 'تعديل' : 'Edit'),
                                ),
                                PopupMenuItem(
                                  value: 'stock',
                                  child: Text(
                                    isArabic
                                        ? 'تعديل السعر والمخزون'
                                        : 'Price & Stock',
                                  ),
                                ),
                                if (item.isPublished || item.isPaused)
                                  PopupMenuItem(
                                    value: 'toggle',
                                    child: Text(
                                      item.isPaused
                                          ? (isArabic ? 'إعادة تفعيل' : 'Resume')
                                          : (isArabic ? 'إيقاف مؤقت' : 'Pause'),
                                    ),
                                  ),
                                PopupMenuItem(
                                  value: 'duplicate',
                                  child: Text(
                                    isArabic ? 'نسخ كمسودة' : 'Duplicate',
                                  ),
                                ),
                                PopupMenuItem(
                                  value: 'delete',
                                  child: Text(
                                    isArabic ? 'حذف' : 'Delete',
                                    style: const TextStyle(
                                      color: DealOneTokens.dangerRed,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            Text(
                              '${item.price.toStringAsFixed(0)} ${item.currency}',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w800,
                                color: DealOneTokens.primaryAccentOf(context),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Icon(
                              Icons.visibility_outlined,
                              size: 14,
                              color: DealOneTokens.textSecondaryOf(context),
                            ),
                            const SizedBox(width: 4),
                            Text(
                              '${item.viewsCount}',
                              style: TextStyle(
                                fontSize: 12,
                                color: DealOneTokens.textSecondaryOf(context),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: [
                            StudioStatusBadge(
                              label: _statusLabel(item, isArabic),
                              color: _statusColor(item),
                            ),
                            StudioStockIndicator(
                              quantity: qty,
                              lowStockThreshold: lowThreshold,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: isBusy ? null : onUpdateStock,
                      style: OutlinedButton.styleFrom(
                        visualDensity: VisualDensity.compact,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      icon: const Icon(Icons.tune_rounded, size: 16),
                      label: Text(
                        isArabic ? 'المخزون والسعر' : 'Stock & Price',
                        style: const TextStyle(fontSize: 12),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: isBusy ? null : onEdit,
                      style: OutlinedButton.styleFrom(
                        visualDensity: VisualDensity.compact,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      icon: const Icon(Icons.edit_outlined, size: 16),
                      label: Text(
                        isArabic ? 'تعديل' : 'Edit',
                        style: const TextStyle(fontSize: 12),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _statusLabel(SellerListingItemEntity item, bool isArabic) {
    if (item.isAdminSuspended) {
      return isArabic ? 'موقوف إدارياً' : 'Suspended';
    }
    if (item.isDraft) return isArabic ? 'مسودة' : 'Draft';
    if (item.isPendingReview) return isArabic ? 'قيد المراجعة' : 'Pending';
    if (item.isRejected) return isArabic ? 'مرفوض' : 'Rejected';
    if (item.isPaused) return isArabic ? 'موقوف' : 'Paused';
    if (item.isPublished) return isArabic ? 'منشور' : 'Published';
    return item.publicationStatus;
  }

  Color _statusColor(SellerListingItemEntity item) {
    if (item.isAdminSuspended || item.isRejected) {
      return DealOneTokens.dangerRed;
    }
    if (item.isPendingReview || item.isPaused) {
      return DealOneTokens.amberWarm;
    }
    if (item.isPublished) return DealOneTokens.successGreen;
    return DealOneTokens.mutedText;
  }
}
