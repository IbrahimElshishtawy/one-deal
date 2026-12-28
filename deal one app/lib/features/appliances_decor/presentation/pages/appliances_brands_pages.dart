import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart' show NumberFormat;
import 'package:material_ui/material_ui.dart';
import 'package:market_space/core/navigation/presentation/widgets/deal_one_section_bottom_nav.dart';
import 'package:market_space/core/providers/core_providers.dart';
import 'package:market_space/features/appliances_decor/presentation/theme/commerce_design_tokens.dart';
import 'package:market_space/shared/widgets/app_network_image.dart';

class AppliancesBrandEntry {
  final String name;
  final int productsCount;

  const AppliancesBrandEntry({required this.name, this.productsCount = 0});
}

/// Dedicated page displaying all Appliances & Decor brands with search & view switcher.
class AppliancesAllBrandsPage extends ConsumerStatefulWidget {
  final List<AppliancesBrandEntry> initialBrands;

  const AppliancesAllBrandsPage({
    super.key,
    this.initialBrands = const [],
  });

  @override
  ConsumerState<AppliancesAllBrandsPage> createState() =>
      _AppliancesAllBrandsPageState();
}

class _AppliancesAllBrandsPageState
    extends ConsumerState<AppliancesAllBrandsPage> {
  static const String _sectionSlug = 'home-appliances';
  static const List<String> _fallbackBrandsAr = [
    'تورنيدو',
    'شارب',
    'إل جي',
    'سامسونج',
    'فريش',
    'توشيبا',
    'زانوسي',
    'بوش',
    'بيكو',
    'يونيون إير',
    'كاريير',
    'أريستون',
  ];
  static const List<String> _fallbackBrandsEn = [
    'Tornado',
    'Sharp',
    'LG',
    'Samsung',
    'Fresh',
    'Toshiba',
    'Zanussi',
    'Bosch',
    'Beko',
    'Unionaire',
    'Carrier',
    'Ariston',
  ];

  final _searchCtrl = TextEditingController();
  List<AppliancesBrandEntry> _brands = const [];
  bool _isGrid = true;
  bool _isLoading = false;
  String _query = '';

  @override
  void initState() {
    super.initState();
    _brands = widget.initialBrands;
    if (_brands.isEmpty) {
      unawaited(_loadBrands());
    }
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadBrands() async {
    setState(() => _isLoading = true);
    try {
      final res = await ref.read(apiClientProvider).get(
        '/listings',
        queryParameters: {'sectionSlug': _sectionSlug, 'limit': 50},
      );
      final raw = res.data is Map
          ? Map<String, dynamic>.from(res.data as Map)
          : const <String, dynamic>{};
      final data = raw['data'] is Map
          ? Map<String, dynamic>.from(raw['data'] as Map)
          : raw;
      final list = (data['items'] as List?) ??
          (raw['data'] is List ? raw['data'] as List : const []);

      final counts = <String, int>{};
      for (final item in list.whereType<Map>()) {
        final attrs = item['attributes'] is Map
            ? Map<String, dynamic>.from(item['attributes'] as Map)
            : const <String, dynamic>{};
        final brand = (item['brand'] ?? attrs['brand'])?.toString().trim();
        if (brand != null && brand.isNotEmpty) {
          counts[brand] = (counts[brand] ?? 0) + 1;
        }
      }

      if (!mounted) return;
      if (counts.isNotEmpty) {
        final sorted = counts.entries.toList()
          ..sort((a, b) => b.value.compareTo(a.value));
        setState(() {
          _brands = sorted
              .map((e) => AppliancesBrandEntry(name: e.key, productsCount: e.value))
              .toList(growable: false);
          _isLoading = false;
        });
      } else {
        setState(() => _isLoading = false);
      }
    } catch (_) {
      if (!mounted) return;
      setState(() => _isLoading = false);
    }
  }

  void _openBrandProfile(AppliancesBrandEntry brand) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => AppliancesBrandProfilePage(
          brandName: brand.name,
          initialProductsCount: brand.productsCount,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bottomClearance = MediaQuery.paddingOf(context).bottom + 104;

    final sourceBrands = _brands.isNotEmpty
        ? _brands
        : (isArabic ? _fallbackBrandsAr : _fallbackBrandsEn)
            .map((name) => AppliancesBrandEntry(name: name))
            .toList(growable: false);

    final filtered = _query.isEmpty
        ? sourceBrands
        : sourceBrands
            .where((b) => b.name.toLowerCase().contains(_query.toLowerCase()))
            .toList(growable: false);

    return Scaffold(
      backgroundColor: CommerceDesignTokens.backgroundOf(context),
      extendBody: true,
      bottomNavigationBar: const DealOneSectionBottomNav(
        sectionId: _sectionSlug,
        activeTabId: 'stores',
      ),
      appBar: AppBar(
        backgroundColor: CommerceDesignTokens.surfaceOf(context),
        foregroundColor: CommerceDesignTokens.textPrimaryOf(context),
        elevation: 0,
        title: Text(
          isArabic ? 'كل براندات الأجهزة والديكور' : 'All Appliances & Decor Brands',
          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
        ),
        actions: [
          IconButton(
            tooltip: _isGrid
                ? (isArabic ? 'عرض قائمة' : 'List View')
                : (isArabic ? 'عرض شبكة' : 'Grid View'),
            icon: Icon(
              _isGrid ? Icons.view_list_rounded : Icons.grid_view_rounded,
            ),
            onPressed: () => setState(() => _isGrid = !_isGrid),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
            child: TextField(
              controller: _searchCtrl,
              onChanged: (v) => setState(() => _query = v.trim()),
              decoration: InputDecoration(
                hintText: isArabic ? 'ابحث باسم البراند...' : 'Search brands...',
                prefixIcon: const Icon(Icons.search_rounded, size: 20),
                isDense: true,
                filled: true,
                fillColor: CommerceDesignTokens.surfaceOf(context),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide(
                    color: CommerceDesignTokens.borderOf(context),
                  ),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide(
                    color: CommerceDesignTokens.borderOf(context),
                  ),
                ),
              ),
            ),
          ),
          Expanded(
            child: _isLoading && filtered.isEmpty
                ? const Center(child: CircularProgressIndicator())
                : filtered.isEmpty
                    ? Center(
                        child: Text(
                          isArabic
                              ? 'لا توجد براندات مطابقة'
                              : 'No matching brands',
                          style: TextStyle(
                            color: CommerceDesignTokens.textSecondaryOf(context),
                          ),
                        ),
                      )
                    : _isGrid
                        ? GridView.builder(
                            padding: EdgeInsets.fromLTRB(
                              16,
                              4,
                              16,
                              bottomClearance,
                            ),
                            gridDelegate:
                                const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 2,
                              mainAxisSpacing: 12,
                              crossAxisSpacing: 12,
                              childAspectRatio: 1.25,
                            ),
                            itemCount: filtered.length,
                            itemBuilder: (context, index) {
                              final brand = filtered[index];
                              final initial = brand.name.isNotEmpty
                                  ? brand.name.characters.first.toUpperCase()
                                  : 'B';
                              return Material(
                                color: CommerceDesignTokens.surfaceOf(context),
                                borderRadius: BorderRadius.circular(16),
                                child: InkWell(
                                  onTap: () => _openBrandProfile(brand),
                                  borderRadius: BorderRadius.circular(16),
                                  child: Container(
                                    padding: const EdgeInsets.all(14),
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(16),
                                      border: Border.all(
                                        color: CommerceDesignTokens.borderOf(
                                          context,
                                        ),
                                      ),
                                    ),
                                    child: Column(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        Container(
                                          width: 46,
                                          height: 46,
                                          alignment: Alignment.center,
                                          decoration: BoxDecoration(
                                            color: isDark
                                                ? const Color(0xFFF97316)
                                                    .withValues(alpha: 0.16)
                                                : const Color(0xFFFFF7ED),
                                            shape: BoxShape.circle,
                                            border: Border.all(
                                              color: const Color(0xFFF97316)
                                                  .withValues(alpha: 0.35),
                                            ),
                                          ),
                                          child: Text(
                                            initial,
                                            style: const TextStyle(
                                              color: Color(0xFFF97316),
                                              fontWeight: FontWeight.w900,
                                              fontSize: 18,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(height: 10),
                                        Text(
                                          brand.name,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 14,
                                            fontWeight: FontWeight.w800,
                                            color: CommerceDesignTokens
                                                .textPrimaryOf(context),
                                          ),
                                        ),
                                        const SizedBox(height: 3),
                                        Text(
                                          brand.productsCount > 0
                                              ? (isArabic
                                                  ? '${brand.productsCount} منتج'
                                                  : '${brand.productsCount} products')
                                              : (isArabic
                                                  ? 'عرض البروفايل'
                                                  : 'View Profile'),
                                          style: TextStyle(
                                            fontSize: 11.5,
                                            color: CommerceDesignTokens
                                                .textSecondaryOf(context),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              );
                            },
                          )
                        : ListView.separated(
                            padding: EdgeInsets.fromLTRB(
                              16,
                              4,
                              16,
                              bottomClearance,
                            ),
                            itemCount: filtered.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(height: 10),
                            itemBuilder: (context, index) {
                              final brand = filtered[index];
                              final initial = brand.name.isNotEmpty
                                  ? brand.name.characters.first.toUpperCase()
                                  : 'B';
                              return Material(
                                color: CommerceDesignTokens.surfaceOf(context),
                                borderRadius: BorderRadius.circular(14),
                                child: InkWell(
                                  onTap: () => _openBrandProfile(brand),
                                  borderRadius: BorderRadius.circular(14),
                                  child: Container(
                                    padding: const EdgeInsets.all(12),
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(14),
                                      border: Border.all(
                                        color: CommerceDesignTokens.borderOf(
                                          context,
                                        ),
                                      ),
                                    ),
                                    child: Row(
                                      children: [
                                        Container(
                                          width: 44,
                                          height: 44,
                                          alignment: Alignment.center,
                                          decoration: BoxDecoration(
                                            color: const Color(0xFFF97316)
                                                .withValues(alpha: 0.16),
                                            shape: BoxShape.circle,
                                          ),
                                          child: Text(
                                            initial,
                                            style: const TextStyle(
                                              color: Color(0xFFF97316),
                                              fontWeight: FontWeight.w900,
                                              fontSize: 16,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                brand.name,
                                                style: TextStyle(
                                                  fontSize: 14.5,
                                                  fontWeight: FontWeight.w800,
                                                  color: CommerceDesignTokens
                                                      .textPrimaryOf(context),
                                                ),
                                              ),
                                              const SizedBox(height: 2),
                                              Text(
                                                brand.productsCount > 0
                                                    ? (isArabic
                                                        ? '${brand.productsCount} منتج متاح'
                                                        : '${brand.productsCount} products available')
                                                    : (isArabic
                                                        ? 'علامة تجارية في الأجهزة والديكور'
                                                        : 'Appliances & Decor Brand'),
                                                style: TextStyle(
                                                  fontSize: 12,
                                                  color: CommerceDesignTokens
                                                      .textSecondaryOf(context),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        const Icon(
                                          Icons.arrow_forward_ios_rounded,
                                          size: 14,
                                          color: Color(0xFFF97316),
                                        ),
                                      ],
                                    ),
                                  ),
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

/// Dedicated Brand Profile page styled like a Seller Storefront.
class AppliancesBrandProfilePage extends ConsumerStatefulWidget {
  final String brandName;
  final int initialProductsCount;

  const AppliancesBrandProfilePage({
    super.key,
    required this.brandName,
    this.initialProductsCount = 0,
  });

  @override
  ConsumerState<AppliancesBrandProfilePage> createState() =>
      _AppliancesBrandProfilePageState();
}

class _AppliancesBrandProfilePageState
    extends ConsumerState<AppliancesBrandProfilePage> {
  static const String _sectionSlug = 'home-appliances';
  List<Map<String, dynamic>> _products = const [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    unawaited(_loadBrandProducts());
  }

  Future<void> _loadBrandProducts() async {
    setState(() => _isLoading = true);
    try {
      final res = await ref.read(apiClientProvider).get(
        '/listings',
        queryParameters: {
          'sectionSlug': _sectionSlug,
          'q': widget.brandName,
          'limit': 30,
        },
      );
      final raw = res.data is Map
          ? Map<String, dynamic>.from(res.data as Map)
          : const <String, dynamic>{};
      final data = raw['data'] is Map
          ? Map<String, dynamic>.from(raw['data'] as Map)
          : raw;
      final list = ((data['items'] as List?) ??
              (raw['data'] is List ? raw['data'] as List : const []))
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList(growable: false);

      if (!mounted) return;
      setState(() {
        _products = list;
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bottomClearance = MediaQuery.paddingOf(context).bottom + 104;
    final formatter = NumberFormat('#,##0', 'en_US');
    final initial = widget.brandName.isNotEmpty
        ? widget.brandName.characters.first.toUpperCase()
        : 'B';
    final count = _products.isNotEmpty
        ? _products.length
        : widget.initialProductsCount;

    return Scaffold(
      backgroundColor: CommerceDesignTokens.backgroundOf(context),
      extendBody: true,
      bottomNavigationBar: const DealOneSectionBottomNav(
        sectionId: _sectionSlug,
        activeTabId: 'stores',
      ),
      appBar: AppBar(
        backgroundColor: CommerceDesignTokens.surfaceOf(context),
        foregroundColor: CommerceDesignTokens.textPrimaryOf(context),
        elevation: 0,
        title: Text(
          widget.brandName,
          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
        ),
      ),
      body: RefreshIndicator(
        color: const Color(0xFFF97316),
        onRefresh: _loadBrandProducts,
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            // Storefront-style Brand Header
            SliverToBoxAdapter(
              child: Container(
                margin: const EdgeInsets.fromLTRB(16, 14, 16, 16),
                decoration: BoxDecoration(
                  color: CommerceDesignTokens.surfaceOf(context),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: CommerceDesignTokens.borderOf(context),
                  ),
                ),
                clipBehavior: Clip.antiAlias,
                child: Column(
                  children: [
                    Container(
                      height: 64,
                      width: double.infinity,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: isDark
                              ? const [Color(0xFF1E293B), Color(0xFF271B12)]
                              : const [Color(0xFFFFF7ED), Color(0xFFF1F5F9)],
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                      child: Row(
                        children: [
                          Container(
                            width: 60,
                            height: 60,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: const Color(0xFFF97316)
                                  .withValues(alpha: 0.16),
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: const Color(0xFFF97316),
                                width: 1.5,
                              ),
                            ),
                            child: Text(
                              initial,
                              style: const TextStyle(
                                color: Color(0xFFF97316),
                                fontSize: 22,
                                fontWeight: FontWeight.w900,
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
                                    Flexible(
                                      child: Text(
                                        widget.brandName,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 17,
                                          fontWeight: FontWeight.w900,
                                          color: CommerceDesignTokens
                                              .textPrimaryOf(context),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    const Icon(
                                      Icons.verified_rounded,
                                      size: 18,
                                      color: Color(0xFF38BDF8),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  isArabic
                                      ? 'علامة تجارية معتمدة • الأجهزة والديكور'
                                      : 'Official Brand • Appliances & Decor',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: CommerceDesignTokens.textSecondaryOf(
                                      context,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: isDark
                                        ? const Color(0xFF1F242D)
                                        : CommerceDesignTokens
                                            .surfaceMutedLight,
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    isArabic
                                        ? '$count منتج متاح'
                                        : '$count products available',
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w700,
                                      color: CommerceDesignTokens.textPrimaryOf(
                                        context,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Brand Products Header
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                child: Text(
                  isArabic
                      ? 'منتجات ${widget.brandName}'
                      : '${widget.brandName} Products',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: CommerceDesignTokens.textPrimaryOf(context),
                  ),
                ),
              ),
            ),

            // Products Grid
            if (_isLoading)
              const SliverFillRemaining(
                hasScrollBody: false,
                child: Center(child: CircularProgressIndicator()),
              )
            else if (_products.isEmpty)
              SliverFillRemaining(
                hasScrollBody: false,
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      isArabic
                          ? 'لا توجد منتجات منشورة حالياً لبراند ${widget.brandName}'
                          : 'No published products for ${widget.brandName} yet',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: CommerceDesignTokens.textSecondaryOf(context),
                      ),
                    ),
                  ),
                ),
              )
            else
              SliverPadding(
                padding: EdgeInsets.fromLTRB(16, 0, 16, bottomClearance),
                sliver: SliverGrid(
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 12,
                    childAspectRatio: 0.78,
                  ),
                  delegate: SliverChildBuilderDelegate(
                    (context, index) {
                      final item = _products[index];
                      final id = item['id']?.toString() ?? '';
                      final title = item['title']?.toString() ?? '';
                      final price = (item['price'] as num?)?.toDouble() ?? 0;
                      final images = item['images'] as List?;
                      final imageUrl = item['thumbnailUrl']?.toString() ??
                          item['imageUrl']?.toString() ??
                          (images != null && images.isNotEmpty
                              ? (images.first is Map
                                  ? (images.first as Map)['url']?.toString()
                                  : images.first?.toString())
                              : null);

                      return Material(
                        color: CommerceDesignTokens.surfaceOf(context),
                        borderRadius: BorderRadius.circular(14),
                        clipBehavior: Clip.antiAlias,
                        child: InkWell(
                          onTap: id.isNotEmpty
                              ? () => context.push('/listings/$id')
                              : null,
                          child: Container(
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: CommerceDesignTokens.borderOf(context),
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: imageUrl != null && imageUrl.isNotEmpty
                                      ? AppNetworkImage(
                                          imageUrl: imageUrl,
                                          width: double.infinity,
                                          fit: BoxFit.cover,
                                        )
                                      : Container(
                                          width: double.infinity,
                                          color: isDark
                                              ? const Color(0xFF1F242D)
                                              : CommerceDesignTokens
                                                  .surfaceMutedLight,
                                          child: const Icon(
                                            Icons.devices_other_rounded,
                                            size: 32,
                                            color: Color(0xFFF97316),
                                          ),
                                        ),
                                ),
                                Padding(
                                  padding: const EdgeInsets.all(10),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        title,
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w700,
                                          color: CommerceDesignTokens
                                              .textPrimaryOf(context),
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                      Text(
                                        price > 0
                                            ? '${formatter.format(price)} ج.م'
                                            : (isArabic
                                                ? 'تواصل للسعر'
                                                : 'Contact for price'),
                                        style: const TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w900,
                                          color: Color(0xFFF97316),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                    childCount: _products.length,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
