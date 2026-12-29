import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:market_space/core/routing/route_names.dart';
import 'package:market_space/features/building_materials/application/providers/bm_buyer_providers.dart';
import 'package:market_space/features/building_materials/presentation/widgets/bm_buyer_page_shell.dart';
import 'package:market_space/features/construction_electrical/presentation/providers/materials_home_providers.dart';
import 'package:market_space/features/construction_electrical/presentation/theme/materials_dark_tokens.dart';

/// Page 3/23 — Saved Suppliers Page
class BuildingMaterialsSavedSuppliersPage extends ConsumerStatefulWidget {
  const BuildingMaterialsSavedSuppliersPage({super.key});

  @override
  ConsumerState<BuildingMaterialsSavedSuppliersPage> createState() =>
      _BuildingMaterialsSavedSuppliersPageState();
}

class _BuildingMaterialsSavedSuppliersPageState
    extends ConsumerState<BuildingMaterialsSavedSuppliersPage> {
  String _query = '';
  bool _onlySaved = true;

  @override
  Widget build(BuildContext context) {
    final homeAsync = ref.watch(materialsHomeFeedProvider);
    final savedIdsAsync = ref.watch(bmSavedSupplierIdsProvider);
    final savedIds = savedIdsAsync.valueOrNull ?? const <String>{};

    return BmBuyerPageScaffold(
      title: 'الموردون المحفوظون',
      subtitle: 'إدارة الموردين المعتمدين والمفضلين لمشاريعك',
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Column(
              children: [
                BmSearchBar(
                  hintText: 'ابحث باسم المورد أو التخصص...',
                  onChanged: (v) => setState(() => _query = v.trim()),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    ChoiceChip(
                      label: Text('المحفوظون (${savedIds.length})'),
                      selected: _onlySaved,
                      selectedColor: MaterialsDarkTokens.amber,
                      labelStyle: TextStyle(
                        color: _onlySaved
                            ? Colors.black
                            : MaterialsDarkTokens.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                      onSelected: (_) => setState(() => _onlySaved = true),
                    ),
                    const SizedBox(width: 8),
                    ChoiceChip(
                      label: const Text('جميع الموردين المعتمدين'),
                      selected: !_onlySaved,
                      selectedColor: MaterialsDarkTokens.amber,
                      labelStyle: TextStyle(
                        color: !_onlySaved
                            ? Colors.black
                            : MaterialsDarkTokens.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                      onSelected: (_) => setState(() => _onlySaved = false),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Expanded(
            child: homeAsync.when(
              loading: () => const BmLoadingView(),
              error: (_, _) => BmErrorState(
                message: 'تعذر تحميل قائمة الموردين.',
                onRetry: () => ref.invalidate(materialsHomeFeedProvider),
              ),
              data: (feed) {
                var list = feed.suppliers;
                if (_onlySaved) {
                  list = list.where((s) => savedIds.contains(s.id)).toList();
                }
                if (_query.isNotEmpty) {
                  list = list
                      .where(
                        (s) =>
                            s.name.contains(_query) ||
                            s.specialtyAr.contains(_query),
                      )
                      .toList();
                }
                if (list.isEmpty) {
                  return BmEmptyState(
                    icon: Icons.store_mall_directory_outlined,
                    title: _onlySaved
                        ? 'لا يوجد موردون محفوظون بعد'
                        : 'لا توجد نتائج مطابقة',
                    subtitle: _onlySaved
                        ? 'استعرض الموردين المعتمدين واحفظ مورديك المفضلين لسهولة الوصول.'
                        : 'جرب البحث بكلمة مختلفة.',
                    actionLabel: _onlySaved ? 'استعراض الموردين' : null,
                    onAction: _onlySaved
                        ? () => setState(() => _onlySaved = false)
                        : null,
                  );
                }
                return RefreshIndicator(
                  color: MaterialsDarkTokens.amber,
                  onRefresh: () async {
                    ref.invalidate(materialsHomeFeedProvider);
                    ref.invalidate(bmSavedSupplierIdsProvider);
                  },
                  child: ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                    itemCount: list.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (_, idx) {
                      final supplier = list[idx];
                      final isSaved = savedIds.contains(supplier.id);
                      return BmSurfaceCard(
                        onTap: () => context.push(
                          RouteNames.buildingMaterialsSuppliers,
                        ),
                        child: Row(
                          children: [
                            CircleAvatar(
                              radius: 22,
                              backgroundColor: MaterialsDarkTokens.amber
                                  .withValues(alpha: 0.16),
                              child: const Icon(
                                Icons.storefront_rounded,
                                color: MaterialsDarkTokens.amber,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    supplier.name,
                                    style: const TextStyle(
                                      color: MaterialsDarkTokens.textPrimary,
                                      fontWeight: FontWeight.w800,
                                      fontSize: 14,
                                    ),
                                  ),
                                  if (supplier.specialtyAr.isNotEmpty)
                                    Text(
                                      supplier.specialtyAr,
                                      style: const TextStyle(
                                        color:
                                            MaterialsDarkTokens.textSecondary,
                                        fontSize: 12,
                                      ),
                                    ),
                                  const SizedBox(height: 4),
                                  Row(
                                    children: [
                                      const Icon(
                                        Icons.inventory_2_outlined,
                                        size: 14,
                                        color: MaterialsDarkTokens.amber,
                                      ),
                                      const SizedBox(width: 4),
                                      Text(
                                        '${supplier.listingsCount} منتج',
                                        style: const TextStyle(
                                          color:
                                              MaterialsDarkTokens.textSecondary,
                                          fontSize: 12,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              tooltip: isSaved ? 'إزالة من المحفوظات' : 'حفظ',
                              icon: Icon(
                                isSaved
                                    ? Icons.bookmark_rounded
                                    : Icons.bookmark_border_rounded,
                                color: isSaved
                                    ? MaterialsDarkTokens.amber
                                    : MaterialsDarkTokens.textSecondary,
                              ),
                              onPressed: () => ref
                                  .read(bmSavedSupplierIdsProvider.notifier)
                                  .toggle(supplier.id),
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
