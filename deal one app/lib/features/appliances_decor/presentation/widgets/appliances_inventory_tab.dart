import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:market_space/core/design_system/deal_one_design_tokens.dart';
import 'package:market_space/core/navigation/config/deal_one_navigation_tokens.dart';
import 'package:market_space/core/providers/core_providers.dart';
import 'package:market_space/features/appliances_decor/application/providers/electronics_decor_config_provider.dart';
import 'package:market_space/features/seller_center/application/providers/my_ads_providers.dart';
import 'package:market_space/features/seller_center/domain/entities/seller_center_entities.dart';

/// Dedicated Inventory Management tab for Home Appliances & Decor Seller Center.
/// Connected to `myAdsControllerProvider` (department-isolated) and
/// `PATCH /seller-center/commerce/products/:id/pricing-stock`.
class AppliancesInventoryTab extends ConsumerStatefulWidget {
  const AppliancesInventoryTab({super.key});

  @override
  ConsumerState<AppliancesInventoryTab> createState() =>
      _AppliancesInventoryTabState();
}

class _AppliancesInventoryTabState
    extends ConsumerState<AppliancesInventoryTab> {
  String _filter = 'all'; // all | low | out
  bool _isUpdating = false;

  Future<void> _openStockUpdateSheet(SellerListingItemEntity item) async {
    final priceCtrl = TextEditingController(text: item.price.toStringAsFixed(0));
    final qtyCtrl = TextEditingController(
      text: (item.availableQuantity ?? 0).toString(),
    );

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('تحديث السعر والمخزون'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              item.title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: priceCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'السعر (ج.م)'),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: qtyCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'الكمية المتاحة'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('حفظ'),
          ),
        ],
      ),
    );

    if (confirmed != true || _isUpdating) return;
    final newPrice = double.tryParse(priceCtrl.text.trim());
    final newQty = int.tryParse(qtyCtrl.text.trim());
    if (newPrice == null || newPrice < 0 || newQty == null || newQty < 0) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('يرجى إدخال سعر وكمية صالحة')),
      );
      return;
    }

    setState(() => _isUpdating = true);
    try {
      await ref.read(apiClientProvider).patch(
        '/seller-center/commerce/products/${item.id}/pricing-stock',
        data: {
          'price': newPrice,
          'availableQuantity': newQty,
        },
      );
      if (!mounted) return;
      await ref.read(myAdsControllerProvider.notifier).refreshAll();
      ref.invalidate(sellerCommerceDashboardProvider);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تم تحديث المخزون والسعر بنجاح')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('تعذر تحديث المخزون: $e')),
      );
    } finally {
      if (mounted) setState(() => _isUpdating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final adsState = ref.watch(myAdsControllerProvider);
    final items = adsState.items;
    const lowThreshold = 5;

    final totalUnits = items.fold<int>(
      0,
      (sum, i) => sum + (i.availableQuantity ?? 0),
    );
    final lowCount = items
        .where((i) => (i.availableQuantity ?? 0) > 0 && (i.availableQuantity ?? 0) <= lowThreshold)
        .length;
    final outCount = items.where((i) => (i.availableQuantity ?? 0) <= 0).length;

    final filtered = switch (_filter) {
      'low' => items
          .where((i) => (i.availableQuantity ?? 0) > 0 && (i.availableQuantity ?? 0) <= lowThreshold)
          .toList(),
      'out' => items.where((i) => (i.availableQuantity ?? 0) <= 0).toList(),
      _ => items,
    };

    if (adsState.isLoadingInitial && items.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    return RefreshIndicator(
      onRefresh: () => ref.read(myAdsControllerProvider.notifier).refreshAll(),
      child: ListView(
        padding: EdgeInsets.fromLTRB(
          16,
          12,
          16,
          DealOneBottomNavTokens.safeScrollBottomPadding(context),
        ),
        children: [
          Row(
            children: [
              Expanded(
                child: _StockKpi(
                  label: 'إجمالي الوحدات',
                  value: '$totalUnits',
                  color: const Color(0xFF38BDF8),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _StockKpi(
                  label: 'مخزون منخفض',
                  value: '$lowCount',
                  color: const Color(0xFFF59E0B),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _StockKpi(
                  label: 'نفد المخزون',
                  value: '$outCount',
                  color: const Color(0xFFEF4444),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            children: [
              ChoiceChip(
                label: const Text('الكل'),
                selected: _filter == 'all',
                onSelected: (_) => setState(() => _filter = 'all'),
              ),
              ChoiceChip(
                label: Text('منخفض ($lowCount)'),
                selected: _filter == 'low',
                onSelected: (_) => setState(() => _filter = 'low'),
              ),
              ChoiceChip(
                label: Text('نفد ($outCount)'),
                selected: _filter == 'out',
                onSelected: (_) => setState(() => _filter = 'out'),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (filtered.isEmpty)
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: DealOneTokens.cardSurfaceOf(context),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: DealOneTokens.cardBorderOf(context)),
              ),
              child: Center(
                child: Text(
                  'لا توجد منتجات مطابقة لفلتر المخزون الحالي',
                  style: TextStyle(color: DealOneTokens.textSecondaryOf(context)),
                ),
              ),
            )
          else
            ...filtered.map((item) {
              final qty = item.availableQuantity ?? 0;
              final qtyColor = qty <= 0
                  ? const Color(0xFFEF4444)
                  : (qty <= lowThreshold
                      ? const Color(0xFFF59E0B)
                      : const Color(0xFF22C55E));
              return Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: DealOneTokens.cardSurfaceOf(context),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: DealOneTokens.cardBorderOf(context)),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item.title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: DealOneTokens.textPrimaryOf(context),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Row(
                            children: [
                              Text(
                                '${item.price.toStringAsFixed(0)} ${item.currency}',
                                style: const TextStyle(
                                  color: Color(0xFFF59E0B),
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: qtyColor.withValues(alpha: 0.16),
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text(
                                  qty <= 0 ? 'نفد المخزون' : 'المتاح: $qty',
                                  style: TextStyle(
                                    color: qtyColor,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    OutlinedButton(
                      onPressed: _isUpdating
                          ? null
                          : () => _openStockUpdateSheet(item),
                      child: const Text('تحديث'),
                    ),
                  ],
                ),
              );
            }),
        ],
      ),
    );
  }
}

class _StockKpi extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _StockKpi({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: DealOneTokens.cardSurfaceOf(context),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: DealOneTokens.cardBorderOf(context)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.bold,
              fontSize: 18,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: DealOneTokens.textSecondaryOf(context),
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }
}
