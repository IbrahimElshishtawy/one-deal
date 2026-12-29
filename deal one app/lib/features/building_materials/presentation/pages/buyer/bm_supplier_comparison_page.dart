import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:market_space/core/routing/route_names.dart';
import 'package:market_space/features/building_materials/presentation/widgets/bm_buyer_page_shell.dart';
import 'package:market_space/features/construction_electrical/presentation/providers/materials_home_providers.dart';
import 'package:market_space/features/construction_electrical/presentation/theme/materials_dark_tokens.dart';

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
    final feedAsync = ref.watch(materialsHomeFeedProvider);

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
            child: feedAsync.when(
              loading: () => const BmLoadingView(),
              error: (_, _) => BmErrorState(
                message: 'تعذر تحميل أسعار الموردين.',
                onRetry: () => ref.invalidate(materialsHomeFeedProvider),
              ),
              data: (feed) {
                var products = List.of(feed.mostRequested);
                if (_query.isNotEmpty) {
                  products = products
                      .where(
                        (p) =>
                            p.title.contains(_query) ||
                            p.brandOrSupplier.contains(_query),
                      )
                      .toList();
                }
                products.sort(
                  (a, b) => _sortAsc
                      ? a.price.compareTo(b.price)
                      : b.price.compareTo(a.price),
                );

                if (products.isEmpty) {
                  return const BmEmptyState(
                    icon: Icons.balance_rounded,
                    title: 'لا توجد عروض موردين للمقارنة',
                    subtitle: 'جرب البحث بمادة أخرى.',
                  );
                }

                final lowestPrice = products
                    .map((p) => p.price)
                    .reduce((a, b) => a < b ? a : b);

                return RefreshIndicator(
                  color: MaterialsDarkTokens.amber,
                  onRefresh: () async =>
                      ref.invalidate(materialsHomeFeedProvider),
                  child: ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                    itemCount: products.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (_, idx) {
                      final p = products[idx];
                      final isBest = p.price == lowestPrice && p.price > 0;
                      return BmSurfaceCard(
                        onTap: () =>
                            context.push(RouteNames.listingDetailFor(p.id)),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    p.title,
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
                                  p.brandOrSupplier.isNotEmpty
                                      ? p.brandOrSupplier
                                      : 'مورد معتمد',
                                  style: const TextStyle(
                                    color: MaterialsDarkTokens.textSecondary,
                                    fontSize: 12.5,
                                  ),
                                ),
                                Text(
                                  '${p.price.toStringAsFixed(0)} ${p.currency}',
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
