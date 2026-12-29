import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:market_space/core/design_system/deal_one_design_tokens.dart';
import 'package:market_space/core/design_system/loading/loading.dart';
import 'package:market_space/core/providers/core_providers.dart';
import 'package:market_space/core/routing/route_names.dart';
import 'package:market_space/features/appliances_decor/presentation/pages/appliances_store_profile_page.dart';
import 'package:market_space/shared/widgets/app_network_image.dart';

/// World-class Department Storefront / Business Profile (`/stores/:sectionSlug/:accountId`).
class DepartmentStoreProfilePage extends ConsumerStatefulWidget {
  final String sectionSlug;
  final String accountId;

  const DepartmentStoreProfilePage({
    super.key,
    required this.sectionSlug,
    required this.accountId,
  });

  @override
  ConsumerState<DepartmentStoreProfilePage> createState() =>
      _DepartmentStoreProfilePageState();
}

class _DepartmentStoreProfilePageState
    extends ConsumerState<DepartmentStoreProfilePage> {
  Map<String, dynamic>? _store;
  List<Map<String, dynamic>> _items = const [];
  bool _isLoading = true;
  String? _error;

  int _activeTab = 0; // 0 = Products, 1 = About & Verification
  bool _isGridView = true;
  String _searchQuery = '';
  final _searchCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    if (widget.sectionSlug != 'home-appliances') {
      unawaited(_load());
    }
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final res = await ref.read(apiClientProvider).get(
        '/home/sections/${widget.sectionSlug}/stores/${widget.accountId}',
        queryParameters: {'page': 1, 'limit': 40},
      );
      final raw = res.data is Map
          ? Map<String, dynamic>.from(res.data as Map)
          : const <String, dynamic>{};
      final data = raw['data'] is Map
          ? Map<String, dynamic>.from(raw['data'] as Map)
          : raw;
      if (!mounted) return;
      setState(() {
        _store = data['store'] is Map
            ? Map<String, dynamic>.from(data['store'] as Map)
            : null;
        _items = (data['items'] as List? ?? const [])
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.sectionSlug == 'home-appliances') {
      return AppliancesStoreProfilePage(accountId: widget.accountId);
    }

    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final storeName = _store?['displayName']?.toString() ??
        (isArabic ? 'الملف التجاري' : 'Business Profile');
    final logoUrl = _store?['logoUrl']?.toString();
    final bannerUrl = _store?['bannerUrl']?.toString();
    final desc = _store?['description']?.toString() ?? _store?['bio']?.toString();
    final isVerified = _store?['isVerified'] == true;
    final count = (_store?['listingsCount'] as num?)?.toInt() ?? _items.length;

    final filteredItems = _searchQuery.trim().isEmpty
        ? _items
        : _items
            .where(
              (it) => (it['title'] ?? '')
                  .toString()
                  .toLowerCase()
                  .contains(_searchQuery.trim().toLowerCase()),
            )
            .toList();

    return Scaffold(
      key: Key('department_store_profile_${widget.sectionSlug}'),
      backgroundColor: DealOneTokens.pageBgOf(context),
      appBar: AppBar(
        backgroundColor: DealOneTokens.cardSurfaceOf(context),
        foregroundColor: DealOneTokens.textPrimaryOf(context),
        elevation: 0,
        title: Text(
          storeName,
          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
        ),
      ),
      body: _isLoading && _store == null
          ? const SellerProfileSkeleton()
          : _error != null && _store == null
              ? Center(
                  child: FilledButton(
                    onPressed: _load,
                    child: Text(isArabic ? 'إعادة المحاولة' : 'Retry'),
                  ),
                )
              : RefreshIndicator(
                  onRefresh: _load,
                  child: ListView(
                    padding: const EdgeInsets.only(bottom: 32),
                    children: [
                      // 1. World-Class Storefront Hero Banner + Avatar
                      _buildHeroHeader(
                        context: context,
                        storeName: storeName,
                        logoUrl: logoUrl,
                        bannerUrl: bannerUrl,
                        desc: desc,
                        isVerified: isVerified,
                        count: count,
                        isArabic: isArabic,
                      ),

                      // 2. Tabs: Products | About & Verification
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
                        child: Row(
                          children: [
                            Expanded(
                              child: ChoiceChip(
                                label: Center(
                                  child: Text(
                                    isArabic ? 'المنتجات ($count)' : 'Products ($count)',
                                  ),
                                ),
                                selected: _activeTab == 0,
                                onSelected: (_) => setState(() => _activeTab = 0),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: ChoiceChip(
                                label: Center(
                                  child: Text(
                                    isArabic ? 'عن المتجر والتوثيق' : 'About & Trust',
                                  ),
                                ),
                                selected: _activeTab == 1,
                                onSelected: (_) => setState(() => _activeTab = 1),
                              ),
                            ),
                          ],
                        ),
                      ),

                      if (_activeTab == 0) ...[
                        // 3. In-Store Search + Grid/List Toggle
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 2, 16, 12),
                          child: Row(
                            children: [
                              Expanded(
                                child: TextField(
                                  controller: _searchCtrl,
                                  onChanged: (v) => setState(() => _searchQuery = v),
                                  decoration: InputDecoration(
                                    hintText: isArabic
                                        ? 'ابحث داخل منتجات المتجر...'
                                        : 'Search store products...',
                                    prefixIcon: const Icon(Icons.search_rounded, size: 20),
                                    isDense: true,
                                    filled: true,
                                    fillColor: DealOneTokens.cardSurfaceOf(context),
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(12),
                                      borderSide: BorderSide(
                                        color: DealOneTokens.dividerOf(context),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              IconButton.filledTonal(
                                tooltip: _isGridView
                                    ? (isArabic ? 'عرض قائمة' : 'List View')
                                    : (isArabic ? 'عرض شبكة' : 'Grid View'),
                                onPressed: () =>
                                    setState(() => _isGridView = !_isGridView),
                                icon: Icon(
                                  _isGridView
                                      ? Icons.view_list_rounded
                                      : Icons.grid_view_rounded,
                                ),
                              ),
                            ],
                          ),
                        ),

                        // 4. Products Grid or List
                        if (filteredItems.isEmpty)
                          Padding(
                            padding: const EdgeInsets.all(32),
                            child: Center(
                              child: Text(
                                isArabic
                                    ? 'لا توجد منتجات مطابقة في هذا المتجر.'
                                    : 'No matching products found.',
                                style: TextStyle(
                                  color: DealOneTokens.textSecondaryOf(context),
                                ),
                              ),
                            ),
                          )
                        else if (_isGridView)
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            child: GridView.builder(
                              shrinkWrap: true,
                              physics: const NeverScrollableScrollPhysics(),
                              itemCount: filteredItems.length,
                              gridDelegate:
                                  const SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: 2,
                                mainAxisSpacing: 12,
                                crossAxisSpacing: 12,
                                childAspectRatio: 0.74,
                              ),
                              itemBuilder: (context, idx) =>
                                  _buildProductGridCard(context, filteredItems[idx]),
                            ),
                          )
                        else
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            child: Column(
                              children: [
                                for (final item in filteredItems)
                                  _buildProductListCard(context, item),
                              ],
                            ),
                          ),
                      ] else
                        _buildAboutTab(
                          context: context,
                          storeName: storeName,
                          desc: desc,
                          isVerified: isVerified,
                          count: count,
                          isArabic: isArabic,
                        ),
                    ],
                  ),
                ),
    );
  }

  Widget _buildHeroHeader({
    required BuildContext context,
    required String storeName,
    required String? logoUrl,
    required String? bannerUrl,
    required String? desc,
    required bool isVerified,
    required int count,
    required bool isArabic,
  }) {
    return Column(
      children: [
        Stack(
          clipBehavior: Clip.none,
          children: [
            Container(
              height: 118,
              width: double.infinity,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    DealOneTokens.navy,
                    DealOneTokens.cardSurfaceOf(context),
                  ],
                  begin: Alignment.topRight,
                  end: Alignment.bottomLeft,
                ),
              ),
              child: bannerUrl != null && bannerUrl.trim().isNotEmpty
                  ? AppNetworkImage(imageUrl: bannerUrl, fit: BoxFit.cover)
                  : null,
            ),
            Positioned(
              bottom: -28,
              right: 16,
              child: Container(
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  color: DealOneTokens.pageBgOf(context),
                  shape: BoxShape.circle,
                ),
                child: ClipOval(
                  child: logoUrl != null && logoUrl.trim().isNotEmpty
                      ? AppNetworkImage(
                          imageUrl: logoUrl,
                          width: 68,
                          height: 68,
                          fit: BoxFit.cover,
                        )
                      : Container(
                          width: 68,
                          height: 68,
                          color: DealOneTokens.cardSurfaceOf(context),
                          child: const Icon(
                            Icons.storefront_rounded,
                            size: 32,
                            color: Color(0xFFF59E0B),
                          ),
                        ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 36),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Flexible(
                    child: Text(
                      storeName,
                      style: TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w800,
                        color: DealOneTokens.textPrimaryOf(context),
                      ),
                    ),
                  ),
                  if (isVerified) ...[
                    const SizedBox(width: 6),
                    const Icon(
                      Icons.verified_rounded,
                      size: 19,
                      color: Color(0xFF38BDF8),
                    ),
                  ],
                ],
              ),
              if (desc != null && desc.trim().isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(
                  desc,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12.5,
                    color: DealOneTokens.textSecondaryOf(context),
                  ),
                ),
              ],
              const SizedBox(height: 12),
              // KPI Stats Row
              Container(
                padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
                decoration: BoxDecoration(
                  color: DealOneTokens.cardSurfaceOf(context),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: DealOneTokens.dividerOf(context)),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _KpiStat(
                      value: '$count',
                      label: isArabic ? 'المنتجات' : 'Products',
                    ),
                    _KpiStat(
                      value: isVerified
                          ? (isArabic ? 'موثق ✓' : 'Verified')
                          : (isArabic ? 'مسجل' : 'Active'),
                      label: isArabic ? 'الحالة' : 'Status',
                    ),
                    _KpiStat(
                      value: widget.sectionSlug,
                      label: isArabic ? 'القسم' : 'Section',
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: () => context.go(RouteNames.conversations),
                  icon: const Icon(Icons.chat_bubble_outline_rounded, size: 18),
                  label: Text(isArabic ? 'محادثة المتجر' : 'Chat with Store'),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildProductGridCard(BuildContext context, Map<String, dynamic> item) {
    final id = item['id']?.toString() ?? '';
    final title = item['title']?.toString() ?? '';
    final price = item['price'];
    final currency = item['currency']?.toString() ?? 'EGP';
    final imageUrl = item['thumbnailUrl']?.toString() ??
        item['imageUrl']?.toString() ??
        item['primaryImageUrl']?.toString();

    return GestureDetector(
      onTap: id.isEmpty ? null : () => context.push('/listings/$id'),
      child: Container(
        decoration: BoxDecoration(
          color: DealOneTokens.cardSurfaceOf(context),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: DealOneTokens.dividerOf(context)),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: imageUrl != null && imageUrl.trim().isNotEmpty
                  ? AppNetworkImage(
                      imageUrl: imageUrl,
                      fit: BoxFit.cover,
                      width: double.infinity,
                    )
                  : const Center(child: Icon(Icons.inventory_2_outlined)),
            ),
            Padding(
              padding: const EdgeInsets.all(10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: DealOneTokens.textPrimaryOf(context),
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    '$price $currency',
                    style: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFFF59E0B),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProductListCard(BuildContext context, Map<String, dynamic> item) {
    final id = item['id']?.toString() ?? '';
    final title = item['title']?.toString() ?? '';
    final price = item['price'];
    final currency = item['currency']?.toString() ?? 'EGP';
    final imageUrl = item['thumbnailUrl']?.toString() ??
        item['imageUrl']?.toString() ??
        item['primaryImageUrl']?.toString();

    return GestureDetector(
      onTap: id.isEmpty ? null : () => context.push('/listings/$id'),
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: DealOneTokens.cardSurfaceOf(context),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: DealOneTokens.dividerOf(context)),
        ),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: imageUrl != null && imageUrl.trim().isNotEmpty
                  ? AppNetworkImage(
                      imageUrl: imageUrl,
                      width: 72,
                      height: 72,
                      fit: BoxFit.cover,
                    )
                  : Container(
                      width: 72,
                      height: 72,
                      color: DealOneTokens.inputFillOf(context),
                      child: const Icon(Icons.inventory_2_outlined),
                    ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: DealOneTokens.textPrimaryOf(context),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '$price $currency',
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFFF59E0B),
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded),
          ],
        ),
      ),
    );
  }

  Widget _buildAboutTab({
    required BuildContext context,
    required String storeName,
    required String? desc,
    required bool isVerified,
    required int count,
    required bool isArabic,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: DealOneTokens.cardSurfaceOf(context),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: DealOneTokens.dividerOf(context)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              isArabic ? 'نبذة عن المتجر' : 'About Store',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w800,
                color: DealOneTokens.textPrimaryOf(context),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              (desc != null && desc.trim().isNotEmpty)
                  ? desc
                  : (isArabic
                      ? '$storeName — متجر تجاري مسجل على منصة Deal One.'
                      : '$storeName — Registered business on Deal One.'),
              style: TextStyle(
                fontSize: 13,
                color: DealOneTokens.textSecondaryOf(context),
              ),
            ),
            const Divider(height: 24),
            Row(
              children: [
                Icon(
                  isVerified ? Icons.verified_user_rounded : Icons.store_outlined,
                  color: isVerified ? const Color(0xFF38BDF8) : const Color(0xFFF59E0B),
                  size: 20,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    isVerified
                        ? (isArabic
                            ? 'حساب تجاري موثق رسمياً لدى Deal One'
                            : 'Officially verified business on Deal One')
                        : (isArabic
                            ? 'حساب تجاري نشط ($count منتج منشور)'
                            : 'Active store ($count published items)'),
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: DealOneTokens.textPrimaryOf(context),
                    ),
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

class _KpiStat extends StatelessWidget {
  final String value;
  final String label;

  const _KpiStat({required this.value, required this.label});

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          value,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w800,
            color: DealOneTokens.textPrimaryOf(context),
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: TextStyle(
            fontSize: 11,
            color: DealOneTokens.textSecondaryOf(context),
          ),
        ),
      ],
    );
  }
}
