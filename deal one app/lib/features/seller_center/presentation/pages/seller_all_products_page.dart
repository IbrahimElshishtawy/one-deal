import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:market_space/core/design_system/deal_one_design_tokens.dart';
import 'package:market_space/core/routing/route_names.dart';
import 'package:market_space/features/accounts/presentation/providers/seller_category_permissions_provider.dart';
import 'package:market_space/features/seller_center/application/providers/my_ads_providers.dart';
import 'package:market_space/features/seller_center/domain/entities/seller_center_entities.dart';

/// Unified Account-Wide Products View (`/seller-center/all-products`).
///
/// Aggregates the authenticated seller's products across all APPROVED
/// departments only (enforced by Backend `SellerCategoryPermission`).
/// - Displays each item's department badge and domain status.
/// - Supports filtering by department and unified search.
/// - Opens the department-appropriate editor when editing an item.
/// - Does NOT merge department schemas or workflows.
class SellerAllProductsPage extends ConsumerStatefulWidget {
  const SellerAllProductsPage({super.key});

  @override
  ConsumerState<SellerAllProductsPage> createState() =>
      _SellerAllProductsPageState();
}

class _SellerAllProductsPageState extends ConsumerState<SellerAllProductsPage> {
  final TextEditingController _searchCtrl = TextEditingController();
  final ScrollController _scrollCtrl = ScrollController();
  Timer? _debounce;
  String? _selectedDepartment; // null = all approved departments

  @override
  void initState() {
    super.initState();
    _scrollCtrl.addListener(_onScroll);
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
      ref.read(myAdsDepartmentControllerProvider(null).notifier).loadMore();
    }
  }

  void _onSearchChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), () {
      if (!mounted) return;
      ref
          .read(myAdsDepartmentControllerProvider(null).notifier)
          .setSearchQuery(value.trim());
    });
  }

  String _departmentTitle(String slug, bool isArabic) {
    return switch (slug) {
      'real-estate' => isArabic ? 'العقارات' : 'Real Estate',
      'home-appliances' => isArabic ? 'الأجهزة والديكور' : 'Appliances & Decor',
      'services' => isArabic ? 'الخدمات والهندسة' : 'Services',
      'building-materials' => isArabic ? 'مواد البناء' : 'Building Materials',
      'cars' => isArabic ? 'السيارات' : 'Cars',
      'fashion' => isArabic ? 'الأزياء' : 'Fashion',
      _ => slug,
    };
  }

  @override
  Widget build(BuildContext context) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final adsState = ref.watch(myAdsDepartmentControllerProvider(null));
    final perms = ref.watch(sellerCategoryPermissionsProvider).valueOrNull;
    final approvedSlugs = perms?.permissions
            .where((p) => p.status == SellerCategoryPermissionStatus.approved)
            .map((p) => p.categorySlug)
            .toSet()
            .toList() ??
        const <String>[];

    final allItems = adsState.visibleItems;
    final filteredItems = _selectedDepartment == null
        ? allItems
        : allItems
              .where(
                (item) => item.resolvedDepartmentSlug == _selectedDepartment,
              )
              .toList();

    return Scaffold(
      key: const Key('seller_all_products_page'),
      backgroundColor: DealOneTokens.pageBgOf(context),
      appBar: AppBar(
        backgroundColor: DealOneTokens.cardSurfaceOf(context),
        foregroundColor: DealOneTokens.textPrimaryOf(context),
        elevation: 0,
        title: Text(
          isArabic ? 'جميع منتجاتي (كل الأقسام)' : 'All My Products',
          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
        ),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: TextField(
              key: const Key('all_products_search_field'),
              controller: _searchCtrl,
              onChanged: _onSearchChanged,
              decoration: InputDecoration(
                hintText: isArabic
                    ? 'ابحث في جميع منتجاتك...'
                    : 'Search across all your products...',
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
          SizedBox(
            height: 40,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: [
                Padding(
                  padding: const EdgeInsetsDirectional.only(end: 8),
                  child: ChoiceChip(
                    key: const Key('all_products_filter_all'),
                    label: Text(isArabic ? 'كل الأقسام' : 'All Departments'),
                    selected: _selectedDepartment == null,
                    onSelected: (_) =>
                        setState(() => _selectedDepartment = null),
                  ),
                ),
                ...approvedSlugs.map(
                  (slug) => Padding(
                    padding: const EdgeInsetsDirectional.only(end: 8),
                    child: ChoiceChip(
                      key: Key('all_products_filter_$slug'),
                      label: Text(_departmentTitle(slug, isArabic)),
                      selected: _selectedDepartment == slug,
                      onSelected: (_) =>
                          setState(() => _selectedDepartment = slug),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: adsState.isLoadingInitial && allItems.isEmpty
                ? const Center(child: CircularProgressIndicator())
                : filteredItems.isEmpty
                    ? Center(
                        child: Text(
                          isArabic
                              ? 'لا توجد منتجات مطابقة'
                              : 'No matching products',
                          style: TextStyle(
                            color: DealOneTokens.textSecondaryOf(context),
                          ),
                        ),
                      )
                    : RefreshIndicator(
                        onRefresh: () => ref
                            .read(
                              myAdsDepartmentControllerProvider(null).notifier,
                            )
                            .refreshAll(),
                        child: ListView.separated(
                          controller: _scrollCtrl,
                          padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                          itemCount: filteredItems.length,
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: 10),
                          itemBuilder: (context, index) {
                            final item = filteredItems[index];
                            return _UnifiedProductCard(
                              item: item,
                              isArabic: isArabic,
                              departmentLabel: item.resolvedDepartmentLabel(
                                isArabic: isArabic,
                              ),
                              onEdit: () async {
                                final updated = await context.push<bool>(
                                  RouteNames.sellerListingEditFor(item.id),
                                );
                                if (updated == true && mounted) {
                                  await ref
                                      .read(
                                        myAdsDepartmentControllerProvider(null)
                                            .notifier,
                                      )
                                      .refreshAll();
                                }
                              },
                            );
                          },
                        ),
                      ),
          ),
        ],
      ),
    );
  }
}

class _UnifiedProductCard extends StatelessWidget {
  final SellerListingItemEntity item;
  final bool isArabic;
  final String departmentLabel;
  final VoidCallback onEdit;

  const _UnifiedProductCard({
    required this.item,
    required this.isArabic,
    required this.departmentLabel,
    required this.onEdit,
  });

  @override
  Widget build(BuildContext context) {
    final isCommerce = item.isAppliancesDecor;
    return Card(
      color: DealOneTokens.cardSurfaceOf(context),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: DealOneTokens.dividerOf(context)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: (isCommerce
                            ? DealOneTokens.amberWarm
                            : DealOneTokens.primaryAccentOf(context))
                        .withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    departmentLabel.isNotEmpty
                        ? departmentLabel
                        : item.resolvedDepartmentSlug,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: isCommerce
                          ? DealOneTokens.amberWarm
                          : DealOneTokens.primaryAccentOf(context),
                    ),
                  ),
                ),
                const Spacer(),
                Text(
                  '${item.price.toStringAsFixed(0)} ${item.currency}',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    color: DealOneTokens.textPrimaryOf(context),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              item.title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 14,
                color: DealOneTokens.textPrimaryOf(context),
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Text(
                  item.publicationStatus,
                  style: TextStyle(
                    fontSize: 12,
                    color: DealOneTokens.textSecondaryOf(context),
                  ),
                ),
                if (isCommerce && item.availableQuantity != null) ...[
                  const SizedBox(width: 12),
                  Text(
                    isArabic
                        ? 'المخزون: ${item.availableQuantity}'
                        : 'Stock: ${item.availableQuantity}',
                    style: TextStyle(
                      fontSize: 12,
                      color: DealOneTokens.textSecondaryOf(context),
                    ),
                  ),
                ],
                const Spacer(),
                OutlinedButton.icon(
                  onPressed: onEdit,
                  icon: const Icon(Icons.edit_outlined, size: 15),
                  label: Text(isArabic ? 'تعديل' : 'Edit'),
                  style: OutlinedButton.styleFrom(
                    visualDensity: VisualDensity.compact,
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
