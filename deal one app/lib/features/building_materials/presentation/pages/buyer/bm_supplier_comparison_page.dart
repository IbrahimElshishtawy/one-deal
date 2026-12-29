import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:market_space/core/providers/core_providers.dart';
import 'package:market_space/core/routing/route_names.dart';
import 'package:market_space/features/building_materials/presentation/widgets/bm_buyer_page_shell.dart';
import 'package:market_space/features/construction_electrical/presentation/theme/materials_dark_tokens.dart';

final _bmSupplierListingsProvider =
    FutureProvider<List<Map<String, dynamic>>>((ref) async {
      final api = ref.watch(apiClientProvider);
      final res = await api.get(
        '/listings',
        queryParameters: const {
          'categorySlug': 'building-materials',
          'limit': 30,
        },
      );
      final raw = res.data;
      if (raw is List) {
        return raw
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
      }
      if (raw is Map) {
        final map = Map<String, dynamic>.from(raw);
        final candidate = map['data'] ?? map['items'];
        if (candidate is List) {
          return candidate
              .whereType<Map>()
              .map((e) => Map<String, dynamic>.from(e))
              .toList();
        }
        if (candidate is Map && candidate['items'] is List) {
          return (candidate['items'] as List)
              .whereType<Map>()
              .map((e) => Map<String, dynamic>.from(e))
              .toList();
        }
      }
      return const [];
    });

/// Page 18/23 — Supplier Price Comparison Page
class BuildingMaterialsSupplierComparisonPage extends ConsumerStatefulWidget {
  const BuildingMaterialsSupplierComparisonPage({super.key});

  @override
  ConsumerState<BuildingMaterialsSupplierComparisonPage> createState() =>
      _BuildingMaterialsSupplierComparisonPageState();
}

class _BuildingMaterialsSupplierComparisonPageState
    extends ConsumerState<BuildingMaterialsSupplierComparisonPage> {
  String _query = '';
  bool _sortAsc = true;

  @override
  Widget build(BuildContext context) {
    final listingsAsync = ref.watch(_bmSupplierListingsProvider);

    return BmBuyerPageScaffold(
      title: 'مقارنة أسعار الموردين',
      subtitle: 'قارن أسعار المنتجات بين الموردين لاختيار أفضل قيمة',
      actions: [
        IconButton(
          tooltip: _sortAsc ? 'الأقل سعراً أولاً' : 'الأعلى سعراً أولاً',
          icon: Icon(
            _sortAsc
                ? Icons.arrow_upward_rounded
                : Icons.arrow_downward_rounded,
          ),
          onPressed: () => setState(() => _sortAsc = !_sortAsc),
        ),
      ],
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: BmSearchBar(
              hintText: 'ابحث باسم المادة أو المورد...',
              onChanged: (v) => setState(() => _query = v.trim()),
            ),
          ),
          Expanded(
            child: listingsAsync.when(
              loading: () => const BmLoadingView(),
              error: (_, _) => BmErrorState(
                message: 'تعذر تحميل أسعار الموردين.',
                onRetry: () => ref.invalidate(_bmSupplierListingsProvider),
              ),
              data: (rawItems) {
                var items = List<Map<String, dynamic>>.from(rawItems);
                if (_query.isNotEmpty) {
                  items = items.where((p) {
                    final title = '${p['titleAr'] ?? p['title'] ?? ''}';
                    final seller = p['seller'] is Map
                        ? '${(p['seller'] as Map)['name'] ?? ''}'
                        : '${p['sellerName'] ?? ''}';
                    return title.contains(_query) || seller.contains(_query);
                  }).toList();
                }
                double priceOf(Map<String, dynamic> p) => (p['price'] is num)
                    ? (p['price'] as num).toDouble()
                    : double.tryParse('${p['price'] ?? 0}') ?? 0;

                items.sort(
                  (a, b) => _sortAsc
                      ? priceOf(a).compareTo(priceOf(b))
                      : priceOf(b).compareTo(priceOf(a)),
                );

                if (items.isEmpty) {
                  return const BmEmptyState(
                    icon: Icons.balance_rounded,
                    title: 'لا توجد عروض موردين للمقارنة',
                    subtitle: 'جرب البحث بمادة أخرى.',
                  );
                }

                final positivePrices = items
                    .map(priceOf)
                    .where((p) => p > 0)
                    .toList();
                final lowestPrice = positivePrices.isEmpty
                    ? 0.0
                    : positivePrices.reduce((a, b) => a < b ? a : b);

                return RefreshIndicator(
                  color: MaterialsDarkTokens.amber,
                  onRefresh: () async =>
                      ref.invalidate(_bmSupplierListingsProvider),
                  child: ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                    itemCount: items.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (_, idx) {
                      final p = items[idx];
                      final id = '${p['id'] ?? ''}';
                      final title =
                          '${p['titleAr'] ?? p['title'] ?? 'مادة بناء'}';
                      final sellerName = p['seller'] is Map
                          ? '${(p['seller'] as Map)['name'] ?? 'مورد معتمد'}'
                          : '${p['sellerName'] ?? 'مورد معتمد'}';
                      final price = priceOf(p);
                      final currency = '${p['currency'] ?? 'EGP'}';
                      final isBest =
                          lowestPrice > 0 && price == lowestPrice;

                      return BmSurfaceCard(
                        onTap: id.isEmpty
                            ? null
                            : () => context.push(
                                RouteNames.listingDetailFor(id),
                              ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    title,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: MaterialsDarkTokens.textPrimary,
                                      fontWeight: FontWeight.w800,
                                      fontSize: 14,
                                    ),
                                  ),
                                ),
                                if (isBest)
                                  const BmStatusBadge(
                                    label: 'أفضل سعر',
                                    color: Colors.greenAccent,
                                  ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  sellerName,
                                  style: const TextStyle(
                                    color: MaterialsDarkTokens.textSecondary,
                                    fontSize: 12.5,
                                  ),
                                ),
                                Text(
                                  '${price.toStringAsFixed(0)} $currency',
                                  style: const TextStyle(
                                    color: MaterialsDarkTokens.amber,
                                    fontWeight: FontWeight.w800,
                                    fontSize: 14.5,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
