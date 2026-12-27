import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart' hide TextDirection;
import 'package:material_ui/material_ui.dart';
import 'package:market_space/core/design_system/deal_one_design_tokens.dart';
import 'package:market_space/core/design_system/loading/deal_one_shimmer.dart';
import 'package:market_space/core/errors/error_presenter.dart';
import 'package:market_space/core/providers/core_providers.dart';
import 'package:market_space/features/appliances_decor/application/providers/electronics_decor_config_provider.dart';
import 'package:market_space/features/appliances_decor/presentation/screens/appliances_orders_screen.dart';
import 'package:market_space/features/seller_center/application/providers/my_ads_providers.dart';

class _PriceInventoryItem {
  final String id;
  final String title;
  final double price;
  final double? salePrice;
  final double? discountPercentage;
  final String? offerStartDate;
  final String? offerExpiryDate;
  final int availableQuantity;
  final int lowStockThreshold;
  final String? lastPriceUpdatedAt;
  final String? thumbnailUrl;

  const _PriceInventoryItem({
    required this.id,
    required this.title,
    required this.price,
    this.salePrice,
    this.discountPercentage,
    this.offerStartDate,
    this.offerExpiryDate,
    required this.availableQuantity,
    required this.lowStockThreshold,
    this.lastPriceUpdatedAt,
    this.thumbnailUrl,
  });

  factory _PriceInventoryItem.fromJson(Map<String, dynamic> j) {
    return _PriceInventoryItem(
      id: j['id']?.toString() ?? '',
      title: j['title']?.toString() ?? '',
      price: (j['price'] as num?)?.toDouble() ?? 0,
      salePrice: (j['salePrice'] as num?)?.toDouble(),
      discountPercentage: (j['discountPercentage'] as num?)?.toDouble(),
      offerStartDate: j['offerStartDate']?.toString(),
      offerExpiryDate: j['offerExpiryDate']?.toString(),
      availableQuantity: (j['availableQuantity'] as num?)?.toInt() ?? 0,
      lowStockThreshold: (j['lowStockThreshold'] as num?)?.toInt() ?? 5,
      lastPriceUpdatedAt: j['lastPriceUpdatedAt']?.toString(),
      thumbnailUrl: j['thumbnailUrl']?.toString(),
    );
  }
}

class _RecentPriceUpdate {
  final String listingId;
  final String title;
  final double oldPrice;
  final double newPrice;
  final String updatedAt;

  const _RecentPriceUpdate({
    required this.listingId,
    required this.title,
    required this.oldPrice,
    required this.newPrice,
    required this.updatedAt,
  });

  factory _RecentPriceUpdate.fromJson(Map<String, dynamic> j) {
    return _RecentPriceUpdate(
      listingId: j['listingId']?.toString() ?? '',
      title: j['title']?.toString() ?? '',
      oldPrice: (j['oldPrice'] as num?)?.toDouble() ?? 0,
      newPrice: (j['newPrice'] as num?)?.toDouble() ?? 0,
      updatedAt: j['updatedAt']?.toString() ?? '',
    );
  }
}

class _PricingInventoryQuery {
  final String search;
  final String filter;
  final int page;
  final int limit;

  const _PricingInventoryQuery({
    this.search = '',
    this.filter = 'all',
    this.page = 1,
    this.limit = 50,
  });

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is _PricingInventoryQuery &&
          search == other.search &&
          filter == other.filter &&
          page == other.page &&
          limit == other.limit;

  @override
  int get hashCode => Object.hash(search, filter, page, limit);
}

class _PricingInventorySummary {
  final int totalProducts;
  final int lowStockCount;
  final int outOfStockCount;
  final int activeOffersCount;
  final int expiredOffersCount;
  final int currentPage;
  final int totalPages;
  final int filteredTotal;
  final List<_RecentPriceUpdate> recentPriceUpdates;
  final List<_PriceInventoryItem> products;

  const _PricingInventorySummary({
    required this.totalProducts,
    required this.lowStockCount,
    required this.outOfStockCount,
    required this.activeOffersCount,
    required this.expiredOffersCount,
    required this.currentPage,
    required this.totalPages,
    required this.filteredTotal,
    required this.recentPriceUpdates,
    required this.products,
  });

  factory _PricingInventorySummary.fromJson(Map<String, dynamic> j) {
    final data = j['data'] is Map<String, dynamic>
        ? j['data'] as Map<String, dynamic>
        : j;
    final rawProducts = data['products'] is List ? data['products'] as List : [];
    final rawUpdates = data['recentPriceUpdates'] is List
        ? data['recentPriceUpdates'] as List
        : [];
    final pagination = data['pagination'] is Map<String, dynamic>
        ? data['pagination'] as Map<String, dynamic>
        : const <String, dynamic>{};
    final products = rawProducts
        .whereType<Map>()
        .map((e) => _PriceInventoryItem.fromJson(Map<String, dynamic>.from(e)))
        .toList();
    return _PricingInventorySummary(
      totalProducts: (data['totalProducts'] as num?)?.toInt() ?? products.length,
      lowStockCount: (data['lowStockCount'] as num?)?.toInt() ?? 0,
      outOfStockCount: (data['outOfStockCount'] as num?)?.toInt() ?? 0,
      activeOffersCount: (data['activeOffersCount'] as num?)?.toInt() ?? 0,
      expiredOffersCount: (data['expiredOffersCount'] as num?)?.toInt() ?? 0,
      currentPage: (pagination['page'] as num?)?.toInt() ?? 1,
      totalPages: (pagination['totalPages'] as num?)?.toInt() ?? 1,
      filteredTotal: (pagination['total'] as num?)?.toInt() ?? products.length,
      recentPriceUpdates: rawUpdates
          .whereType<Map>()
          .map((e) => _RecentPriceUpdate.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
      products: products,
    );
  }
}

final _pricingInventorySummaryProvider = FutureProvider.autoDispose
    .family<_PricingInventorySummary, _PricingInventoryQuery>((ref, query) async {
  final api = ref.read(apiClientProvider);
  final params = <String, dynamic>{
    'categorySlug': kHomeAppliancesDepartmentSlug,
    'page': query.page,
    'limit': query.limit,
    if (query.search.trim().isNotEmpty) 'search': query.search.trim(),
    if (query.filter != 'all') 'filter': query.filter,
  };
  try {
    final res = await api.get(
      '/seller-center/commerce/pricing-inventory/summary',
      queryParameters: params,
    );
    final map = res.data is Map<String, dynamic>
        ? res.data as Map<String, dynamic>
        : <String, dynamic>{};
    return _PricingInventorySummary.fromJson(map);
  } catch (err) {
    // Fallback to generic seller-center listings endpoint if summary route is unavailable
    final res = await api.get(
      '/seller-center/listings',
      queryParameters: {
        'categorySlug': kHomeAppliancesDepartmentSlug,
        'page': query.page,
        'limit': query.limit,
        if (query.search.trim().isNotEmpty) 'search': query.search.trim(),
      },
    );
    final raw = res.data is Map<String, dynamic>
        ? res.data as Map<String, dynamic>
        : <String, dynamic>{};
    final data = raw['data'] is Map<String, dynamic>
        ? raw['data'] as Map<String, dynamic>
        : raw;
    final items = (data['items'] is List
            ? data['items'] as List
            : (data['listings'] is List ? data['listings'] as List : const []))
        .whereType<Map>()
        .map((e) {
      final m = Map<String, dynamic>.from(e);
      final attrs = m['attributes'] is Map
          ? Map<String, dynamic>.from(m['attributes'] as Map)
          : const <String, dynamic>{};
      return _PriceInventoryItem(
        id: m['id']?.toString() ?? '',
        title: m['title']?.toString() ?? '',
        price: (m['price'] as num?)?.toDouble() ?? 0,
        salePrice: (attrs['salePrice'] as num?)?.toDouble(),
        discountPercentage: (attrs['discountPercentage'] as num?)?.toDouble(),
        offerStartDate: attrs['offerStartDate']?.toString(),
        offerExpiryDate: attrs['offerExpiryDate']?.toString(),
        availableQuantity: (m['availableQuantity'] as num?)?.toInt() ?? 0,
        lowStockThreshold: (attrs['lowStockThreshold'] as num?)?.toInt() ?? 5,
        thumbnailUrl: m['primaryImageUrl']?.toString(),
      );
    }).toList();
    final lowCount = items
        .where((i) => i.availableQuantity > 0 && i.availableQuantity <= i.lowStockThreshold)
        .length;
    final outCount = items.where((i) => i.availableQuantity <= 0).length;
    final offerCount = items
        .where((i) => (i.salePrice != null && i.salePrice! > 0 && i.salePrice! < i.price) ||
            (i.discountPercentage != null && i.discountPercentage! > 0))
        .length;
    return _PricingInventorySummary(
      totalProducts: items.length,
      lowStockCount: lowCount,
      outOfStockCount: outCount,
      activeOffersCount: offerCount,
      expiredOffersCount: 0,
      currentPage: query.page,
      totalPages: 1,
      filteredTotal: items.length,
      recentPriceUpdates: const [],
      products: items,
    );
  }
});

/// Dedicated Price & Inventory Management Screen for Home Appliances & Decor sellers.
class AppliancesPriceInventoryPage extends ConsumerStatefulWidget {
  const AppliancesPriceInventoryPage({super.key});

  @override
  ConsumerState<AppliancesPriceInventoryPage> createState() =>
      _AppliancesPriceInventoryPageState();
}

class _AppliancesPriceInventoryPageState
    extends ConsumerState<AppliancesPriceInventoryPage> {
  final Set<String> _selectedIds = {};
  final TextEditingController _searchCtrl = TextEditingController();
  String _searchQuery = '';
  String _activeFilter = 'all';
  int _currentPage = 1;
  bool _bulkMode = false;
  bool _isSubmittingBulk = false;

  _PricingInventoryQuery get _currentQuery => _PricingInventoryQuery(
        search: _searchQuery,
        filter: _activeFilter,
        page: _currentPage,
      );

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  String _formatPrice(double price, bool isArabic) {
    final f = NumberFormat('#,##0', 'en_US').format(price.round());
    return isArabic ? '$f ج.م' : 'EGP $f';
  }

  void _refreshAll() {
    ref.invalidate(_pricingInventorySummaryProvider(_currentQuery));
    ref.invalidate(
      myAdsDepartmentControllerProvider(kHomeAppliancesDepartmentSlug),
    );
    ref.invalidate(sellerCommerceDashboardProvider);
  }

  Future<void> _openSingleProductEditor(
    _PriceInventoryItem item,
    bool isArabic,
  ) async {
    final priceCtrl = TextEditingController(text: item.price.toStringAsFixed(0));
    final saleCtrl = TextEditingController(
      text: item.salePrice != null ? item.salePrice!.toStringAsFixed(0) : '',
    );
    final discountCtrl = TextEditingController(
      text: item.discountPercentage != null
          ? item.discountPercentage!.toStringAsFixed(0)
          : '',
    );
    final stockCtrl = TextEditingController(
      text: item.availableQuantity.toString(),
    );
    final lowStockCtrl = TextEditingController(
      text: item.lowStockThreshold.toString(),
    );
    DateTime? startDate = item.offerStartDate != null
        ? DateTime.tryParse(item.offerStartDate!)
        : null;
    DateTime? expiryDate = item.offerExpiryDate != null
        ? DateTime.tryParse(item.offerExpiryDate!)
        : null;
    bool saving = false;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: DealOneTokens.cardSurfaceOf(context),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          return Padding(
            padding: EdgeInsets.fromLTRB(
              16,
              16,
              16,
              MediaQuery.viewInsetsOf(ctx).bottom + 20,
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    item.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: DealOneTokens.textPrimaryOf(ctx),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: priceCtrl,
                          keyboardType: TextInputType.number,
                          decoration: InputDecoration(
                            labelText: isArabic
                                ? 'السعر الأساسي (ج.م)'
                                : 'Base Price (EGP)',
                            border: const OutlineInputBorder(),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          controller: saleCtrl,
                          keyboardType: TextInputType.number,
                          decoration: InputDecoration(
                            labelText: isArabic
                                ? 'سعر العرض (اختياري)'
                                : 'Sale Price',
                            border: const OutlineInputBorder(),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: discountCtrl,
                          keyboardType: TextInputType.number,
                          decoration: InputDecoration(
                            labelText:
                                isArabic ? 'نسبة الخصم %' : 'Discount %',
                            border: const OutlineInputBorder(),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          controller: stockCtrl,
                          keyboardType: TextInputType.number,
                          decoration: InputDecoration(
                            labelText: isArabic ? 'المخزون' : 'Stock Qty',
                            border: const OutlineInputBorder(),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: lowStockCtrl,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: isArabic
                          ? 'حد تنبيه انخفاض المخزون'
                          : 'Low Stock Alert Threshold',
                      border: const OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () async {
                            final picked = await showDatePicker(
                              context: ctx,
                              initialDate: startDate ?? DateTime.now(),
                              firstDate: DateTime(2024),
                              lastDate: DateTime(2030),
                            );
                            if (picked != null) {
                              setSheetState(() => startDate = picked);
                            }
                          },
                          child: Text(
                            startDate == null
                                ? (isArabic ? 'بداية العرض' : 'Offer Start')
                                : startDate!.toIso8601String().substring(0, 10),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () async {
                            final picked = await showDatePicker(
                              context: ctx,
                              initialDate: expiryDate ??
                                  DateTime.now().add(const Duration(days: 7)),
                              firstDate: DateTime(2024),
                              lastDate: DateTime(2030),
                            );
                            if (picked != null) {
                              setSheetState(() => expiryDate = picked);
                            }
                          },
                          child: Text(
                            expiryDate == null
                                ? (isArabic ? 'انتهاء العرض' : 'Offer Expiry')
                                : expiryDate!.toIso8601String().substring(0, 10),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: saving
                        ? null
                        : () async {
                            final price = double.tryParse(priceCtrl.text.trim());
                            final stock = int.tryParse(stockCtrl.text.trim());
                            final lowThresh =
                                int.tryParse(lowStockCtrl.text.trim()) ?? 5;
                            final salePrice = saleCtrl.text.trim().isEmpty
                                ? null
                                : double.tryParse(saleCtrl.text.trim());
                            final discount = discountCtrl.text.trim().isEmpty
                                ? null
                                : double.tryParse(discountCtrl.text.trim());

                            if (price == null ||
                                price <= 0 ||
                                stock == null ||
                                stock < 0) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    isArabic
                                        ? 'يرجى إدخال سعر موجب وكمية صالحة'
                                        : 'Enter a positive price and valid quantity',
                                  ),
                                  backgroundColor: DealOneTokens.dangerRed,
                                ),
                              );
                              return;
                            }
                            if (salePrice != null &&
                                (salePrice < 0 || salePrice >= price)) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    isArabic
                                        ? 'سعر العرض يجب أن يكون أقل من السعر الأساسي'
                                        : 'Sale price must be less than base price',
                                  ),
                                  backgroundColor: DealOneTokens.dangerRed,
                                ),
                              );
                              return;
                            }
                            if (startDate != null &&
                                expiryDate != null &&
                                expiryDate!.isBefore(startDate!)) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    isArabic
                                        ? 'تاريخ الانتهاء يجب أن يكون بعد البداية'
                                        : 'Expiry date must be after start date',
                                  ),
                                  backgroundColor: DealOneTokens.dangerRed,
                                ),
                              );
                              return;
                            }

                            setSheetState(() => saving = true);
                            try {
                              await ref.read(apiClientProvider).patch(
                                '/seller-center/commerce/products/${item.id}/pricing-stock',
                                data: {
                                  'price': price,
                                  'availableQuantity': stock,
                                  'lowStockThreshold':
                                      lowThresh < 0 ? 0 : lowThresh,
                                  'salePrice': salePrice,
                                  'discountPercentage': discount,
                                  'offerStartDate':
                                      startDate?.toIso8601String(),
                                  'offerExpiryDate':
                                      expiryDate?.toIso8601String(),
                                },
                              );
                              _refreshAll();
                              if (ctx.mounted) Navigator.pop(ctx);
                              if (mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      isArabic
                                          ? 'تم تحديث السعر والمخزون بنجاح'
                                          : 'Price and stock updated',
                                    ),
                                    backgroundColor: DealOneTokens.successGreen,
                                  ),
                                );
                              }
                            } catch (e) {
                              setSheetState(() => saving = false);
                              if (mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      ErrorPresenter.present(
                                        e,
                                        isArabic: isArabic,
                                      ).message,
                                    ),
                                    backgroundColor: DealOneTokens.dangerRed,
                                  ),
                                );
                              }
                            }
                          },
                    child: saving
                        ? const SizedBox(
                            height: 18,
                            width: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Text(isArabic ? 'حفظ التحديث' : 'Save Update'),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Future<void> _openBulkUpdateFlow(
    List<_PriceInventoryItem> allProducts,
    bool isArabic,
  ) async {
    final selected =
        allProducts.where((p) => _selectedIds.contains(p.id)).toList();
    if (selected.isEmpty) return;

    String operation = 'increase_percent';
    final valueCtrl = TextEditingController(text: '10');
    final excludedIds = <String>{};

    double computeNewPrice(double oldPrice, String op, double val) {
      switch (op) {
        case 'increase_percent':
          return (oldPrice * (1 + val / 100)).roundToDouble();
        case 'decrease_percent':
          return (oldPrice * (1 - val / 100)).roundToDouble();
        case 'increase_fixed':
          return (oldPrice + val).roundToDouble();
        case 'decrease_fixed':
          return (oldPrice - val).roundToDouble();
        default:
          return oldPrice;
      }
    }

    final confirmed = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlgState) {
          final val = double.tryParse(valueCtrl.text.trim()) ?? 0;
          final activeItems =
              selected.where((p) => !excludedIds.contains(p.id)).toList();
          return AlertDialog(
            title: Text(
              isArabic
                  ? 'تحديث الأسعار جماعياً (${activeItems.length})'
                  : 'Bulk Price Update (${activeItems.length})',
            ),
            content: SizedBox(
              width: 360,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    DropdownButtonFormField<String>(
                      initialValue: operation,
                      decoration: InputDecoration(
                        labelText: isArabic ? 'نوع العملية' : 'Operation',
                        border: const OutlineInputBorder(),
                        isDense: true,
                      ),
                      items: [
                        DropdownMenuItem(
                          value: 'increase_percent',
                          child: Text(
                            isArabic ? 'زيادة بنسبة مئوية (%)' : 'Increase by %',
                          ),
                        ),
                        DropdownMenuItem(
                          value: 'decrease_percent',
                          child: Text(
                            isArabic ? 'تخفيض بنسبة مئوية (%)' : 'Decrease by %',
                          ),
                        ),
                        DropdownMenuItem(
                          value: 'increase_fixed',
                          child: Text(
                            isArabic ? 'زيادة بمبلغ ثابت (ج.م)' : 'Increase fixed',
                          ),
                        ),
                        DropdownMenuItem(
                          value: 'decrease_fixed',
                          child: Text(
                            isArabic ? 'تخفيض بمبلغ ثابت (ج.م)' : 'Decrease fixed',
                          ),
                        ),
                      ],
                      onChanged: (v) {
                        if (v != null) setDlgState(() => operation = v);
                      },
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: valueCtrl,
                      keyboardType: TextInputType.number,
                      onChanged: (_) => setDlgState(() {}),
                      decoration: InputDecoration(
                        labelText: isArabic ? 'القيمة' : 'Value',
                        border: const OutlineInputBorder(),
                        isDense: true,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      isArabic
                          ? 'معاينة قبل التطبيق:'
                          : 'Preview before apply:',
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 12.5,
                      ),
                    ),
                    const SizedBox(height: 6),
                    ...selected.map((p) {
                      final isExcluded = excludedIds.contains(p.id);
                      final nextP = computeNewPrice(p.price, operation, val);
                      return CheckboxListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        value: !isExcluded,
                        onChanged: (checked) {
                          setDlgState(() {
                            if (checked == true) {
                              excludedIds.remove(p.id);
                            } else {
                              excludedIds.add(p.id);
                            }
                          });
                        },
                        title: Text(
                          p.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 12),
                        ),
                        subtitle: Text(
                          '${_formatPrice(p.price, isArabic)} → ${_formatPrice(nextP, isArabic)}',
                          style: TextStyle(
                            fontSize: 11.5,
                            color: nextP <= 0
                                ? DealOneTokens.dangerRed
                                : const Color(0xFFF59E0B),
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      );
                    }),
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: Text(isArabic ? 'إلغاء' : 'Cancel'),
              ),
              FilledButton(
                onPressed: activeItems.isEmpty || val <= 0
                    ? null
                    : () => Navigator.pop(ctx, {
                          'operation': operation,
                          'value': val,
                          'listingIds': activeItems.map((e) => e.id).toList(),
                        }),
                child: Text(isArabic ? 'تأكيد وتطبيق' : 'Confirm & Apply'),
              ),
            ],
          );
        },
      ),
    );

    if (confirmed == null) return;
    setState(() => _isSubmittingBulk = true);
    try {
      final idempotencyKey =
          'bulk-${DateTime.now().millisecondsSinceEpoch}-${_selectedIds.length}';
      final res = await ref.read(apiClientProvider).post(
        '/seller-center/commerce/products/bulk-pricing',
        data: {
          'listingIds': confirmed['listingIds'],
          'operation': confirmed['operation'],
          'value': confirmed['value'],
          'idempotencyKey': idempotencyKey,
        },
      );
      final map = res.data is Map<String, dynamic>
          ? (res.data['data'] is Map<String, dynamic>
              ? res.data['data'] as Map<String, dynamic>
              : res.data as Map<String, dynamic>)
          : <String, dynamic>{};
      final succeeded = (map['succeeded'] as num?)?.toInt() ?? 0;
      final failed = (map['failed'] as num?)?.toInt() ?? 0;

      setState(() {
        _bulkMode = false;
        _selectedIds.clear();
      });
      _refreshAll();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isArabic
                ? 'تم تحديث $succeeded منتج بنجاح${failed > 0 ? " (فشل $failed)" : ""}'
                : 'Updated $succeeded products${failed > 0 ? " ($failed failed)" : ""}',
          ),
          backgroundColor: failed > 0
              ? Colors.amber.shade800
              : DealOneTokens.successGreen,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(ErrorPresenter.present(e, isArabic: isArabic).message),
          backgroundColor: DealOneTokens.dangerRed,
        ),
      );
    } finally {
      if (mounted) setState(() => _isSubmittingBulk = false);
    }
  }

  Widget _kpiCard(String label, int value, Color accent) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: DealOneTokens.cardSurfaceOf(context),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: accent.withValues(alpha: 0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '$value',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w900,
              color: accent,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 11.5,
              color: DealOneTokens.textSecondaryOf(context),
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final summaryAsync = ref.watch(_pricingInventorySummaryProvider(_currentQuery));

    return Scaffold(
      key: const Key('appliances_price_inventory_page'),
      backgroundColor: DealOneTokens.pageBgOf(context),
      appBar: AppBar(
        backgroundColor: DealOneTokens.cardSurfaceOf(context),
        foregroundColor: DealOneTokens.textPrimaryOf(context),
        elevation: 0,
        title: Text(
          isArabic ? 'إدارة الأسعار والمخزون' : 'Price & Inventory Management',
          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
        ),
        actions: [
          TextButton.icon(
            onPressed: () {
              setState(() {
                _bulkMode = !_bulkMode;
                if (!_bulkMode) _selectedIds.clear();
              });
            },
            icon: Icon(
              _bulkMode ? Icons.close_rounded : Icons.checklist_rounded,
              size: 18,
            ),
            label: Text(
              _bulkMode
                  ? (isArabic ? 'إلغاء' : 'Cancel')
                  : (isArabic ? 'تحديث جماعي' : 'Bulk Edit'),
            ),
          ),
        ],
      ),
      body: summaryAsync.when(
        loading: () => DealOneShimmer(
          baseColor: const Color(0xFF23272D),
          highlightColor: const Color(0xFF323841),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
            physics: const NeverScrollableScrollPhysics(),
            children: [
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3,
                  mainAxisSpacing: 8,
                  crossAxisSpacing: 8,
                  mainAxisExtent: 78,
                ),
                itemCount: 5,
                itemBuilder: (_, _) => Container(
                  decoration: BoxDecoration(
                    color: const Color(0xFF262B31),
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Container(
                height: 18,
                width: 110,
                decoration: BoxDecoration(
                  color: const Color(0xFF262B31),
                  borderRadius: BorderRadius.circular(6),
                ),
              ),
              const SizedBox(height: 12),
              ...List.generate(
                5,
                (_) => Container(
                  height: 74,
                  margin: const EdgeInsets.only(bottom: 10),
                  decoration: BoxDecoration(
                    color: const Color(0xFF262B31),
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ],
          ),
        ),
        error: (err, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.cloud_off_rounded,
                  size: 48,
                  color: DealOneTokens.textSecondaryOf(context),
                ),
                const SizedBox(height: 12),
                Text(
                  isArabic ? 'تعذر تحميل المنتجات' : 'Failed to load products',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: DealOneTokens.textPrimaryOf(context),
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 6),
                Text(
                  isArabic
                      ? 'تحقق من الاتصال بالإنترنت وحاول مرة أخرى.'
                      : 'Please check your connection and try again.',
                  style: TextStyle(
                    fontSize: 13,
                    color: DealOneTokens.textSecondaryOf(context),
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: _refreshAll,
                  icon: const Icon(Icons.refresh_rounded, size: 18),
                  label: Text(isArabic ? 'إعادة المحاولة' : 'Retry'),
                ),
              ],
            ),
          ),
        ),
        data: (summary) {
          return RefreshIndicator(
            onRefresh: () async => _refreshAll(),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 88),
              children: [
                // ── Dashboard KPIs ───────────────────────────────────
                GridView(
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 3,
                    mainAxisSpacing: 8,
                    crossAxisSpacing: 8,
                    mainAxisExtent: 78,
                  ),
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  children: [
                    _kpiCard(
                      isArabic ? 'إجمالي المنتجات' : 'Total',
                      summary.totalProducts,
                      const Color(0xFFF59E0B),
                    ),
                    _kpiCard(
                      isArabic ? 'مخزون منخفض' : 'Low Stock',
                      summary.lowStockCount,
                      Colors.amber,
                    ),
                    _kpiCard(
                      isArabic ? 'نفد المخزون' : 'Out of Stock',
                      summary.outOfStockCount,
                      DealOneTokens.dangerRed,
                    ),
                    _kpiCard(
                      isArabic ? 'عروض نشطة' : 'Active Offers',
                      summary.activeOffersCount,
                      DealOneTokens.successGreen,
                    ),
                    _kpiCard(
                      isArabic ? 'عروض منتهية' : 'Expired Offers',
                      summary.expiredOffersCount,
                      Colors.blueGrey,
                    ),
                  ],
                ),

                if (_bulkMode && summary.products.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      TextButton.icon(
                        onPressed: () {
                          setState(() {
                            if (_selectedIds.length ==
                                summary.products.length) {
                              _selectedIds.clear();
                            } else {
                              _selectedIds.addAll(
                                summary.products.map((e) => e.id),
                              );
                            }
                          });
                        },
                        icon: const Icon(Icons.select_all_rounded, size: 18),
                        label: Text(
                          _selectedIds.length == summary.products.length
                              ? (isArabic ? 'إلغاء تحديد الكل' : 'Deselect All')
                              : (isArabic ? 'تحديد الكل' : 'Select All'),
                        ),
                      ),
                      FilledButton.icon(
                        onPressed: _selectedIds.isEmpty || _isSubmittingBulk
                            ? null
                            : () => _openBulkUpdateFlow(
                                  summary.products,
                                  isArabic,
                                ),
                        icon: const Icon(Icons.price_change_rounded, size: 18),
                        label: Text(
                          isArabic
                              ? 'تحديث (${_selectedIds.length})'
                              : 'Update (${_selectedIds.length})',
                        ),
                      ),
                    ],
                  ),
                ],

                // ── Search & Filters ─────────────────────────────────
                const SizedBox(height: 14),
                TextField(
                  controller: _searchCtrl,
                  textInputAction: TextInputAction.search,
                  onSubmitted: (v) {
                    setState(() {
                      _searchQuery = v.trim();
                      _currentPage = 1;
                    });
                  },
                  decoration: InputDecoration(
                    hintText: isArabic
                        ? 'ابحث باسم المنتج...'
                        : 'Search products...',
                    prefixIcon: const Icon(Icons.search_rounded, size: 20),
                    suffixIcon: _searchQuery.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear_rounded, size: 18),
                            onPressed: () {
                              _searchCtrl.clear();
                              setState(() {
                                _searchQuery = '';
                                _currentPage = 1;
                              });
                            },
                          )
                        : null,
                    isDense: true,
                    filled: true,
                    fillColor: DealOneTokens.cardSurfaceOf(context),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      for (final entry in [
                        ('all', isArabic ? 'الكل' : 'All'),
                        ('active', isArabic ? 'نشط' : 'Active'),
                        ('low_stock', isArabic ? 'مخزون منخفض' : 'Low Stock'),
                        ('out_of_stock', isArabic ? 'نفد المخزون' : 'Out of Stock'),
                        ('active_offers', isArabic ? 'عروض نشطة' : 'Active Offers'),
                      ])
                        Padding(
                          padding: const EdgeInsetsDirectional.only(end: 8),
                          child: ChoiceChip(
                            label: Text(entry.$2),
                            selected: _activeFilter == entry.$1,
                            onSelected: (_) {
                              if (_activeFilter != entry.$1) {
                                setState(() {
                                  _activeFilter = entry.$1;
                                  _currentPage = 1;
                                  _selectedIds.clear();
                                });
                              }
                            },
                          ),
                        ),
                    ],
                  ),
                ),

                // ── Products List ────────────────────────────────────
                const SizedBox(height: 16),
                Text(
                  isArabic ? 'المنتجات' : 'Products',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: DealOneTokens.textPrimaryOf(context),
                  ),
                ),
                const SizedBox(height: 8),
                if (summary.products.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 32),
                    child: Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.inventory_2_outlined,
                            size: 40,
                            color: DealOneTokens.textSecondaryOf(context),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            isArabic
                                ? 'لا توجد منتجات حالياً'
                                : 'No products currently available',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              color: DealOneTokens.textPrimaryOf(context),
                            ),
                          ),
                          if (_searchQuery.isNotEmpty || _activeFilter != 'all')
                            TextButton(
                              onPressed: () {
                                _searchCtrl.clear();
                                setState(() {
                                  _searchQuery = '';
                                  _activeFilter = 'all';
                                  _currentPage = 1;
                                });
                              },
                              child: Text(
                                isArabic ? 'مسح الفلاتر' : 'Clear Filters',
                              ),
                            ),
                        ],
                      ),
                    ),
                  )
                else
                  ...summary.products.map((item) {
                    final selected = _selectedIds.contains(item.id);
                    final isOut = item.availableQuantity <= 0;
                    final isLow = !isOut &&
                        item.availableQuantity <= item.lowStockThreshold;
                    return Card(
                      color: DealOneTokens.cardSurfaceOf(context),
                      margin: const EdgeInsets.only(bottom: 10),
                      child: ListTile(
                        onTap: () {
                          if (_bulkMode) {
                            setState(() {
                              if (selected) {
                                _selectedIds.remove(item.id);
                              } else {
                                _selectedIds.add(item.id);
                              }
                            });
                          } else {
                            _openSingleProductEditor(item, isArabic);
                          }
                        },
                        leading: _bulkMode
                            ? Checkbox(
                                value: selected,
                                onChanged: (v) {
                                  setState(() {
                                    if (v == true) {
                                      _selectedIds.add(item.id);
                                    } else {
                                      _selectedIds.remove(item.id);
                                    }
                                  });
                                },
                              )
                            : const Icon(
                                Icons.inventory_2_outlined,
                                color: const Color(0xFFF59E0B),
                              ),
                        title: Text(
                          item.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        subtitle: Text(
                          '${_formatPrice(item.price, isArabic)}'
                          '${item.salePrice != null ? " • ${isArabic ? "عرض" : "Sale"}: ${_formatPrice(item.salePrice!, isArabic)}" : ""}'
                          ' • ${isArabic ? "المخزون" : "Stock"}: ${item.availableQuantity}',
                          style: TextStyle(
                            fontSize: 12,
                            color: isOut
                                ? DealOneTokens.dangerRed
                                : (isLow
                                    ? Colors.amber
                                    : DealOneTokens.textSecondaryOf(context)),
                          ),
                        ),
                        trailing: _bulkMode
                            ? null
                            : const Icon(Icons.edit_outlined, size: 18),
                      ),
                    );
                  }),

                  // ── Pagination Controls ──────────────────────────────
                  if (summary.totalPages > 1) ...[
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        OutlinedButton(
                          onPressed: _currentPage > 1
                              ? () => setState(() => _currentPage -= 1)
                              : null,
                          child: Text(isArabic ? 'السابق' : 'Previous'),
                        ),
                        const SizedBox(width: 12),
                        Text(
                          '$_currentPage / ${summary.totalPages}',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(width: 12),
                        OutlinedButton(
                          onPressed: _currentPage < summary.totalPages
                              ? () => setState(() => _currentPage += 1)
                              : null,
                          child: Text(isArabic ? 'التالي' : 'Next'),
                        ),
                      ],
                    ),
                  ],

                // ── Recent Price Updates ─────────────────────────────
                if (summary.recentPriceUpdates.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  Text(
                    isArabic ? 'آخر تحديثات الأسعار' : 'Recent Price Updates',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: DealOneTokens.textPrimaryOf(context),
                    ),
                  ),
                  const SizedBox(height: 8),
                  ...summary.recentPriceUpdates.map(
                    (u) => ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(
                        Icons.history_rounded,
                        size: 18,
                        color: const Color(0xFFF59E0B),
                      ),
                      title: Text(
                        u.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 13),
                      ),
                      subtitle: Text(
                        '${_formatPrice(u.oldPrice, isArabic)} → ${_formatPrice(u.newPrice, isArabic)}',
                        style: const TextStyle(
                          fontSize: 12,
                          color: const Color(0xFFF59E0B),
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }
}
