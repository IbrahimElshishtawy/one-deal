import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:market_space/core/providers/core_providers.dart';
import 'package:market_space/core/routing/route_names.dart';
import 'package:market_space/features/building_materials/presentation/widgets/bm_buyer_page_shell.dart';
import 'package:market_space/features/construction_electrical/presentation/theme/materials_dark_tokens.dart';

final _bmFavoritesProvider = FutureProvider<List<Map<String, dynamic>>>((
  ref,
) async {
  final api = ref.watch(apiClientProvider);
  final res = await api.get(
    '/favorites',
    queryParameters: const {'categorySlug': 'building-materials'},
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
    final list = map['data'] ?? map['items'];
    if (list is List) {
      return list
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
    }
    if (list is Map && list['items'] is List) {
      return (list['items'] as List)
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
    }
  }
  return const [];
});

/// Page 4/23 — Building Materials Favorites Page (wired to live `/favorites`)
class BuildingMaterialsFavoritesPage extends ConsumerStatefulWidget {
  const BuildingMaterialsFavoritesPage({super.key});

  @override
  ConsumerState<BuildingMaterialsFavoritesPage> createState() =>
      _BuildingMaterialsFavoritesPageState();
}

class _BuildingMaterialsFavoritesPageState
    extends ConsumerState<BuildingMaterialsFavoritesPage> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final favsAsync = ref.watch(_bmFavoritesProvider);

    return BmBuyerPageScaffold(
      title: 'المفضلة',
      subtitle: 'مواد البناء والمنتجات المحفوظة في قائمتك',
      actions: [
        IconButton(
          tooltip: 'مقارنة الأسعار',
          icon: const Icon(Icons.compare_arrows_rounded),
          onPressed: () =>
              context.push(RouteNames.bmBuyerSupplierComparison),
        ),
      ],
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: BmSearchBar(
              hintText: 'ابحث في المفضلة...',
              onChanged: (v) => setState(() => _query = v.trim()),
            ),
          ),
          Expanded(
            child: favsAsync.when(
              loading: () => const BmLoadingView(),
              error: (_, _) => BmErrorState(
                message: 'تعذر تحميل المفضلة. تحقق من الاتصال.',
                onRetry: () => ref.invalidate(_bmFavoritesProvider),
              ),
              data: (items) {
                final filtered = _query.isEmpty
                    ? items
                    : items.where((e) {
                        final listing = e['listing'] is Map
                            ? Map<String, dynamic>.from(e['listing'] as Map)
                            : e;
                        final title =
                            '${listing['titleAr'] ?? listing['title'] ?? ''}';
                        return title.contains(_query);
                      }).toList();

                if (filtered.isEmpty) {
                  return BmEmptyState(
                    icon: Icons.favorite_border_rounded,
                    title: 'قائمة المفضلة فارغة',
                    subtitle:
                        'احفظ مواد البناء والعروض التي تهمك للرجوع إليها ومقارنتها لاحقاً.',
                    actionLabel: 'تصفح مواد البناء',
                    onAction: () => context.go(RouteNames.buildingMaterials),
                  );
                }

                return RefreshIndicator(
                  color: MaterialsDarkTokens.amber,
                  onRefresh: () async => ref.invalidate(_bmFavoritesProvider),
                  child: ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                    itemCount: filtered.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (_, idx) {
                      final raw = filtered[idx];
                      final listing = raw['listing'] is Map
                          ? Map<String, dynamic>.from(raw['listing'] as Map)
                          : raw;
                      final listingId =
                          '${raw['listingId'] ?? listing['id'] ?? ''}';
                      final title =
                          '${listing['titleAr'] ?? listing['title'] ?? 'منتج مواد بناء'}';
                      final price = '${listing['price'] ?? '0'}';
                      final currency = '${listing['currency'] ?? 'EGP'}';

                      return BmSurfaceCard(
                        onTap: listingId.isEmpty
                            ? null
                            : () => context.push(
                                RouteNames.listingDetailFor(listingId),
                              ),
                        child: Row(
                          children: [
                            Container(
                              width: 48,
                              height: 48,
                              decoration: BoxDecoration(
                                color: MaterialsDarkTokens.amber.withValues(
                                  alpha: 0.14,
                                ),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: const Icon(
                                Icons.construction_rounded,
                                color: MaterialsDarkTokens.amber,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    title,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: MaterialsDarkTokens.textPrimary,
                                      fontWeight: FontWeight.w800,
                                      fontSize: 14,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    '$price $currency',
                                    style: const TextStyle(
                                      color: MaterialsDarkTokens.amber,
                                      fontWeight: FontWeight.w700,
                                      fontSize: 13,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              tooltip: 'إزالة من المفضلة',
                              icon: const Icon(
                                Icons.favorite_rounded,
                                color: Colors.redAccent,
                                size: 20,
                              ),
                              onPressed: listingId.isEmpty
                                  ? null
                                  : () async {
                                      await ref
                                          .read(apiClientProvider)
                                          .delete('/favorites/$listingId');
                                      ref.invalidate(_bmFavoritesProvider);
                                    },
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
