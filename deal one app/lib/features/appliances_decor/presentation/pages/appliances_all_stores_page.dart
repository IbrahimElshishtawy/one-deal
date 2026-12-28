import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:market_space/core/navigation/presentation/widgets/deal_one_section_bottom_nav.dart';
import 'package:market_space/core/providers/core_providers.dart';
import 'package:market_space/core/routing/route_names.dart';
import 'package:market_space/features/appliances_decor/presentation/pages/appliances_brands_pages.dart';
import 'package:market_space/features/appliances_decor/presentation/theme/commerce_design_tokens.dart';
import 'package:market_space/shared/widgets/app_network_image.dart';

enum _StoresDisplayMode { card, compact, grid }

class _DepartmentStoreItem {
  final String id;
  final String displayName;
  final String? description;
  final String? logoUrl;
  final bool isVerified;
  final int listingsCount;
  final double? avgRating;
  final int reviewsCount;

  const _DepartmentStoreItem({
    required this.id,
    required this.displayName,
    this.description,
    this.logoUrl,
    this.isVerified = false,
    this.listingsCount = 0,
    this.avgRating,
    this.reviewsCount = 0,
  });

  factory _DepartmentStoreItem.fromJson(Map<String, dynamic> json) {
    return _DepartmentStoreItem(
      id: json['id']?.toString() ?? '',
      displayName: json['displayName']?.toString() ?? '',
      description: json['description']?.toString(),
      logoUrl: json['logoUrl']?.toString(),
      isVerified: json['isVerified'] == true,
      listingsCount: (json['listingsCount'] as num?)?.toInt() ?? 0,
      avgRating: (json['avgRating'] as num?)?.toDouble(),
      reviewsCount: (json['reviewsCount'] as num?)?.toInt() ?? 0,
    );
  }
}

class _SectionBrandItem {
  final String name;
  final int count;

  const _SectionBrandItem({required this.name, this.count = 0});
}

/// All Stores & Brands discovery page strictly scoped to Appliances & Decor (`home-appliances`).
class AppliancesAllStoresPage extends ConsumerStatefulWidget {
  static const String sectionSlug = 'home-appliances';

  const AppliancesAllStoresPage({super.key});

  @override
  ConsumerState<AppliancesAllStoresPage> createState() =>
      _AppliancesAllStoresPageState();
}

class _AppliancesAllStoresPageState
    extends ConsumerState<AppliancesAllStoresPage> {
  static const List<String> _fallbackBrandsAr = [
    'تورنيدو',
    'شارب',
    'إل جي',
    'سامسونج',
    'فريش',
    'توشيبا',
    'زانوسي',
    'بوش',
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
  ];

  final _searchCtrl = TextEditingController();
  final _scrollCtrl = ScrollController();
  Timer? _debounce;

  List<_DepartmentStoreItem> _items = const [];
  List<_SectionBrandItem> _brands = const [];
  bool _isLoading = true;
  bool _isLoadingMore = false;
  String? _error;
  int _page = 1;
  int _totalPages = 1;
  String _sort = 'products_desc';
  String _query = '';
  _StoresDisplayMode _storesDisplayMode = _StoresDisplayMode.card;

  @override
  void initState() {
    super.initState();
    _scrollCtrl.addListener(_onScroll);
    unawaited(_load(reset: true));
    unawaited(_loadSectionBrands());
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
    if (!_scrollCtrl.hasClients || _isLoadingMore || _page >= _totalPages) {
      return;
    }
    if (_scrollCtrl.position.pixels >=
        _scrollCtrl.position.maxScrollExtent - 280) {
      unawaited(_load(reset: false));
    }
  }

  void _onSearchChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), () {
      if (!mounted) return;
      _query = value.trim();
      unawaited(_load(reset: true));
    });
  }

  Future<void> _loadSectionBrands() async {
    try {
      final res = await ref.read(apiClientProvider).get(
        '/listings',
        queryParameters: {
          'sectionSlug': AppliancesAllStoresPage.sectionSlug,
          'limit': 50,
        },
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

      if (!mounted || counts.isEmpty) return;
      final sorted = counts.entries.toList()
        ..sort((a, b) => b.value.compareTo(a.value));
      setState(() {
        _brands = sorted
            .take(12)
            .map((e) => _SectionBrandItem(name: e.key, count: e.value))
            .toList(growable: false);
      });
    } catch (_) {
      // Fallback brands will be displayed seamlessly.
    }
  }

  Future<void> _load({required bool reset}) async {
    if (reset) {
      setState(() {
        _isLoading = true;
        _error = null;
        _page = 1;
      });
    } else {
      setState(() => _isLoadingMore = true);
    }

    try {
      final nextPage = reset ? 1 : _page + 1;
      final res = await ref.read(apiClientProvider).get(
        '/home/sections/${AppliancesAllStoresPage.sectionSlug}/stores',
        queryParameters: {
          'page': nextPage,
          'limit': 20,
          'sort': _sort,
          if (_query.isNotEmpty) 'q': _query,
        },
      );
      final raw = res.data is Map
          ? Map<String, dynamic>.from(res.data as Map)
          : const <String, dynamic>{};
      final data = raw['data'] is Map
          ? Map<String, dynamic>.from(raw['data'] as Map)
          : raw;
      final list = (data['items'] as List? ?? const [])
          .whereType<Map>()
          .map(
            (e) => _DepartmentStoreItem.fromJson(Map<String, dynamic>.from(e)),
          )
          .toList();
      final meta = data['meta'] is Map
          ? Map<String, dynamic>.from(data['meta'] as Map)
          : const <String, dynamic>{};

      if (!mounted) return;
      setState(() {
        _items = reset ? list : [..._items, ...list];
        _page = nextPage;
        _totalPages = (meta['totalPages'] as num?)?.toInt() ?? 1;
        _isLoading = false;
        _isLoadingMore = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _isLoading = false;
        _isLoadingMore = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bottomClearance = MediaQuery.paddingOf(context).bottom + 104;

    final displayBrands = _brands.isNotEmpty
        ? _brands
        : (isArabic ? _fallbackBrandsAr : _fallbackBrandsEn)
            .map((name) => _SectionBrandItem(name: name))
            .toList(growable: false);

    return Scaffold(
      key: const Key('appliances_all_stores_page'),
      backgroundColor: CommerceDesignTokens.backgroundOf(context),
      extendBody: true,
      bottomNavigationBar: const DealOneSectionBottomNav(
        sectionId: AppliancesAllStoresPage.sectionSlug,
        activeTabId: 'stores',
      ),
      appBar: AppBar(
        backgroundColor: CommerceDesignTokens.surfaceOf(context),
        foregroundColor: CommerceDesignTokens.textPrimaryOf(context),
        elevation: 0,
        title: Text(
          isArabic
              ? 'متاجر وبراندات الأجهزة والديكور'
              : 'Appliances & Decor Stores & Brands',
          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
        ),
      ),
      body: RefreshIndicator(
        color: const Color(0xFFF97316),
        onRefresh: () async {
          await Future.wait([
            _load(reset: true),
            _loadSectionBrands(),
          ]);
        },
        child: CustomScrollView(
          controller: _scrollCtrl,
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            // 1. Search & Sort Bar
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        key: const Key('all_stores_search_field'),
                        controller: _searchCtrl,
                        onChanged: _onSearchChanged,
                        decoration: InputDecoration(
                          hintText: isArabic
                              ? 'ابحث باسم المتجر أو البراند...'
                              : 'Search stores or brands...',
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
                    const SizedBox(width: 8),
                    Container(
                      decoration: BoxDecoration(
                        color: CommerceDesignTokens.surfaceOf(context),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: CommerceDesignTokens.borderOf(context),
                        ),
                      ),
                      child: PopupMenuButton<String>(
                        initialValue: _sort,
                        icon: const Icon(Icons.sort_rounded),
                        onSelected: (val) {
                          setState(() => _sort = val);
                          unawaited(_load(reset: true));
                        },
                        itemBuilder: (_) => [
                          PopupMenuItem(
                            value: 'products_desc',
                            child: Text(
                              isArabic ? 'الأكثر منتجات' : 'Most Products',
                            ),
                          ),
                          PopupMenuItem(
                            value: 'newest',
                            child: Text(isArabic ? 'الأحدث' : 'Newest'),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // 2. Section Brands Rail
            SliverToBoxAdapter(
              child: _BrandsRailSection(
                isArabic: isArabic,
                isDark: isDark,
                brands: displayBrands,
                onViewAllTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => AppliancesAllBrandsPage(
                        initialBrands: displayBrands
                            .map(
                              (b) => AppliancesBrandEntry(
                                name: b.name,
                                productsCount: b.count,
                              ),
                            )
                            .toList(growable: false),
                      ),
                    ),
                  );
                },
                onBrandTap: (brand) {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => AppliancesBrandProfilePage(
                        brandName: brand.name,
                        initialProductsCount: brand.count,
                      ),
                    ),
                  );
                },
              ),
            ),

            // 3. Stores Section Header + View Switcher
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 10),
                child: Row(
                  children: [
                    const Icon(
                      Icons.storefront_rounded,
                      size: 18,
                      color: Color(0xFFF97316),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        isArabic ? 'المتاجر المعتمدة' : 'Verified Stores',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: CommerceDesignTokens.textPrimaryOf(context),
                        ),
                      ),
                    ),
                    _StoresViewModeSwitcher(
                      current: _storesDisplayMode,
                      onChanged: (m) => setState(() => _storesDisplayMode = m),
                    ),
                  ],
                ),
              ),
            ),

            // 4. Stores List States
            if (_isLoading && _items.isEmpty)
              const SliverFillRemaining(
                hasScrollBody: false,
                child: Center(child: CircularProgressIndicator()),
              )
            else if (_error != null && _items.isEmpty)
              SliverFillRemaining(
                hasScrollBody: false,
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        isArabic
                            ? 'تعذر تحميل المتاجر'
                            : 'Failed to load stores',
                      ),
                      const SizedBox(height: 8),
                      FilledButton(
                        onPressed: () => _load(reset: true),
                        child: Text(isArabic ? 'إعادة المحاولة' : 'Retry'),
                      ),
                    ],
                  ),
                ),
              )
            else if (_items.isEmpty)
              SliverFillRemaining(
                hasScrollBody: false,
                child: Center(
                  child: Text(
                    isArabic ? 'لا توجد متاجر مطابقة' : 'No matching stores',
                    style: TextStyle(
                      color: CommerceDesignTokens.textSecondaryOf(context),
                    ),
                  ),
                ),
              )
            else if (_storesDisplayMode == _StoresDisplayMode.grid)
              SliverPadding(
                padding: EdgeInsets.fromLTRB(16, 4, 16, bottomClearance),
                sliver: SliverGrid(
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 12,
                    childAspectRatio: 0.86,
                  ),
                  delegate: SliverChildBuilderDelegate(
                    (context, index) {
                      final store = _items[index];
                      return _GridStoreCard(
                        store: store,
                        isArabic: isArabic,
                        isDark: isDark,
                        onTap: () => context.push(
                          RouteNames.appliancesStoreProfileFor(store.id),
                        ),
                      );
                    },
                    childCount: _items.length,
                  ),
                ),
              )
            else
              SliverPadding(
                padding: EdgeInsets.fromLTRB(16, 4, 16, bottomClearance),
                sliver: SliverList.separated(
                  itemCount: _items.length + (_isLoadingMore ? 1 : 0),
                  separatorBuilder: (_, _) => SizedBox(
                    height: _storesDisplayMode == _StoresDisplayMode.compact
                        ? 10
                        : 14,
                  ),
                  itemBuilder: (context, index) {
                    if (index >= _items.length) {
                      return const Padding(
                        padding: EdgeInsets.all(16),
                        child: Center(child: CircularProgressIndicator()),
                      );
                    }
                    final store = _items[index];
                    if (_storesDisplayMode == _StoresDisplayMode.compact) {
                      return _CompactStoreRowCard(
                        store: store,
                        isArabic: isArabic,
                        isDark: isDark,
                        onTap: () => context.push(
                          RouteNames.appliancesStoreProfileFor(store.id),
                        ),
                      );
                    }
                    return _ProStoreCard(
                      store: store,
                      isArabic: isArabic,
                      isDark: isDark,
                      onTap: () => context.push(
                        RouteNames.appliancesStoreProfileFor(store.id),
                      ),
                    );
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _BrandsRailSection extends StatelessWidget {
  final bool isArabic;
  final bool isDark;
  final List<_SectionBrandItem> brands;
  final VoidCallback onViewAllTap;
  final ValueChanged<_SectionBrandItem> onBrandTap;

  const _BrandsRailSection({
    required this.isArabic,
    required this.isDark,
    required this.brands,
    required this.onViewAllTap,
    required this.onBrandTap,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 6, 16, 10),
          child: Row(
            children: [
              const Icon(
                Icons.workspace_premium_rounded,
                size: 18,
                color: Color(0xFFF59E0B),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  isArabic ? 'براندات الأجهزة والديكور' : 'Featured Brands',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: CommerceDesignTokens.textPrimaryOf(context),
                  ),
                ),
              ),
              TextButton(
                onPressed: onViewAllTap,
                style: TextButton.styleFrom(
                  foregroundColor: const Color(0xFFF97316),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 4,
                  ),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: Text(
                  isArabic ? 'عرض المزيد' : 'View All',
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
        SizedBox(
          height: 82,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: brands.length,
            separatorBuilder: (_, _) => const SizedBox(width: 10),
            itemBuilder: (context, index) {
              final brand = brands[index];
              final initial = brand.name.isNotEmpty
                  ? brand.name.characters.first.toUpperCase()
                  : 'B';
              return Material(
                color: CommerceDesignTokens.surfaceOf(context),
                borderRadius: BorderRadius.circular(14),
                child: InkWell(
                  onTap: () => onBrandTap(brand),
                  borderRadius: BorderRadius.circular(14),
                  child: Container(
                    width: 106,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: CommerceDesignTokens.borderOf(context),
                      ),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          width: 34,
                          height: 34,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: isDark
                                ? const Color(0xFFF97316).withValues(alpha: 0.16)
                                : const Color(0xFFFFF7ED),
                            shape: BoxShape.circle,
                          ),
                          child: Text(
                            initial,
                            style: const TextStyle(
                              color: Color(0xFFF97316),
                              fontWeight: FontWeight.w900,
                              fontSize: 14,
                            ),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          brand.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: CommerceDesignTokens.textPrimaryOf(context),
                          ),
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
    );
  }
}

class _ProStoreCard extends StatelessWidget {
  final _DepartmentStoreItem store;
  final bool isArabic;
  final bool isDark;
  final VoidCallback onTap;

  const _ProStoreCard({
    required this.store,
    required this.isArabic,
    required this.isDark,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final hasLogo = store.logoUrl != null && store.logoUrl!.trim().isNotEmpty;

    return Material(
      color: CommerceDesignTokens.surfaceOf(context),
      borderRadius: BorderRadius.circular(18),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: CommerceDesignTokens.borderOf(context)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Top Gradient Cover Strip
              Container(
                height: 46,
                padding: const EdgeInsets.symmetric(horizontal: 14),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: AlignmentDirectional.centerStart,
                    end: AlignmentDirectional.centerEnd,
                    colors: isDark
                        ? const [Color(0xFF1E293B), Color(0xFF171A20)]
                        : const [Color(0xFFFFF7ED), Color(0xFFF8FAFC)],
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    if (store.isVerified)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFF38BDF8).withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.verified_rounded,
                              size: 13,
                              color: Color(0xFF38BDF8),
                            ),
                            const SizedBox(width: 4),
                            Text(
                              isArabic ? 'متجر موثق' : 'Verified',
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF38BDF8),
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),

              // Store Body
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Container(
                          width: 56,
                          height: 56,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: const Color(0xFFF97316)
                                  .withValues(alpha: 0.45),
                              width: 1.5,
                            ),
                          ),
                          child: ClipOval(
                            child: hasLogo
                                ? AppNetworkImage(
                                    imageUrl: store.logoUrl!,
                                    width: 56,
                                    height: 56,
                                    fit: BoxFit.cover,
                                  )
                                : Container(
                                    color: isDark
                                        ? const Color(0xFF1F242D)
                                        : CommerceDesignTokens
                                            .surfaceMutedLight,
                                    child: const Icon(
                                      Icons.storefront_rounded,
                                      color: Color(0xFFF97316),
                                      size: 26,
                                    ),
                                  ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                store.displayName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 15.5,
                                  color: CommerceDesignTokens.textPrimaryOf(
                                    context,
                                  ),
                                ),
                              ),
                              if (store.description != null &&
                                  store.description!.trim().isNotEmpty) ...[
                                const SizedBox(height: 4),
                                Text(
                                  store.description!,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 12,
                                    height: 1.35,
                                    color: CommerceDesignTokens.textSecondaryOf(
                                      context,
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Divider(
                      height: 1,
                      color: CommerceDesignTokens.borderOf(context),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        // Products Count Pill
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: isDark
                                ? const Color(0xFF1F242D)
                                : CommerceDesignTokens.surfaceMutedLight,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.inventory_2_outlined,
                                size: 14,
                                color: Color(0xFFF97316),
                              ),
                              const SizedBox(width: 5),
                              Text(
                                isArabic
                                    ? '${store.listingsCount} منتج'
                                    : '${store.listingsCount} products',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                  color: CommerceDesignTokens.textPrimaryOf(
                                    context,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (store.avgRating != null) ...[
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 9,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF59E0B)
                                  .withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.star_rounded,
                                  size: 14,
                                  color: Color(0xFFF59E0B),
                                ),
                                const SizedBox(width: 3),
                                Text(
                                  '${store.avgRating!.toStringAsFixed(1)} (${store.reviewsCount})',
                                  style: const TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w700,
                                    color: Color(0xFFF59E0B),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                        const Spacer(),
                        // Visit Store CTA
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF97316),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                isArabic ? 'زيارة المتجر' : 'Visit Store',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(width: 4),
                              const Icon(
                                Icons.arrow_forward_rounded,
                                size: 14,
                                color: Colors.white,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StoresViewModeSwitcher extends StatelessWidget {
  final _StoresDisplayMode current;
  final ValueChanged<_StoresDisplayMode> onChanged;

  const _StoresViewModeSwitcher({
    required this.current,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        color: CommerceDesignTokens.surfaceOf(context),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: CommerceDesignTokens.borderOf(context)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _switcherBtn(
            icon: Icons.view_agenda_outlined,
            selected: current == _StoresDisplayMode.card,
            onTap: () => onChanged(_StoresDisplayMode.card),
          ),
          _switcherBtn(
            icon: Icons.view_list_rounded,
            selected: current == _StoresDisplayMode.compact,
            onTap: () => onChanged(_StoresDisplayMode.compact),
          ),
          _switcherBtn(
            icon: Icons.grid_view_rounded,
            selected: current == _StoresDisplayMode.grid,
            onTap: () => onChanged(_StoresDisplayMode.grid),
          ),
        ],
      ),
    );
  }

  Widget _switcherBtn({
    required IconData icon,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return Material(
      color: selected
          ? const Color(0xFFF97316).withValues(alpha: 0.18)
          : Colors.transparent,
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: SizedBox(
          width: 28,
          height: 26,
          child: Icon(
            icon,
            size: 16,
            color: selected ? const Color(0xFFF97316) : Colors.grey,
          ),
        ),
      ),
    );
  }
}

class _CompactStoreRowCard extends StatelessWidget {
  final _DepartmentStoreItem store;
  final bool isArabic;
  final bool isDark;
  final VoidCallback onTap;

  const _CompactStoreRowCard({
    required this.store,
    required this.isArabic,
    required this.isDark,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final hasLogo = store.logoUrl != null && store.logoUrl!.trim().isNotEmpty;

    return Material(
      color: CommerceDesignTokens.surfaceOf(context),
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: CommerceDesignTokens.borderOf(context)),
          ),
          child: Row(
            children: [
              ClipOval(
                child: hasLogo
                    ? AppNetworkImage(
                        imageUrl: store.logoUrl!,
                        width: 44,
                        height: 44,
                        fit: BoxFit.cover,
                      )
                    : Container(
                        width: 44,
                        height: 44,
                        color: isDark
                            ? const Color(0xFF1F242D)
                            : CommerceDesignTokens.surfaceMutedLight,
                        child: const Icon(
                          Icons.storefront_rounded,
                          color: Color(0xFFF97316),
                          size: 20,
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
                            store.displayName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 14,
                              color: CommerceDesignTokens.textPrimaryOf(context),
                            ),
                          ),
                        ),
                        if (store.isVerified) ...[
                          const SizedBox(width: 4),
                          const Icon(
                            Icons.verified_rounded,
                            size: 15,
                            color: Color(0xFF38BDF8),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      isArabic
                          ? '${store.listingsCount} منتج منشور'
                          : '${store.listingsCount} products',
                      style: TextStyle(
                        fontSize: 11.5,
                        color: CommerceDesignTokens.textSecondaryOf(context),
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
  }
}

class _GridStoreCard extends StatelessWidget {
  final _DepartmentStoreItem store;
  final bool isArabic;
  final bool isDark;
  final VoidCallback onTap;

  const _GridStoreCard({
    required this.store,
    required this.isArabic,
    required this.isDark,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final hasLogo = store.logoUrl != null && store.logoUrl!.trim().isNotEmpty;

    return Material(
      color: CommerceDesignTokens.surfaceOf(context),
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: CommerceDesignTokens.borderOf(context)),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: const Color(0xFFF97316).withValues(alpha: 0.45),
                  ),
                ),
                child: ClipOval(
                  child: hasLogo
                      ? AppNetworkImage(
                          imageUrl: store.logoUrl!,
                          width: 56,
                          height: 56,
                          fit: BoxFit.cover,
                        )
                      : Container(
                          color: isDark
                              ? const Color(0xFF1F242D)
                              : CommerceDesignTokens.surfaceMutedLight,
                          child: const Icon(
                            Icons.storefront_rounded,
                            color: Color(0xFFF97316),
                            size: 24,
                          ),
                        ),
                ),
              ),
              const SizedBox(height: 10),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Flexible(
                    child: Text(
                      store.displayName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 13.5,
                        color: CommerceDesignTokens.textPrimaryOf(context),
                      ),
                    ),
                  ),
                  if (store.isVerified) ...[
                    const SizedBox(width: 4),
                    const Icon(
                      Icons.verified_rounded,
                      size: 14,
                      color: Color(0xFF38BDF8),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 4),
              Text(
                isArabic
                    ? '${store.listingsCount} منتج'
                    : '${store.listingsCount} products',
                style: TextStyle(
                  fontSize: 11.5,
                  color: CommerceDesignTokens.textSecondaryOf(context),
                ),
              ),
              const Spacer(),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 6),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: const Color(0xFFF97316),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  isArabic ? 'زيارة المتجر' : 'Visit Store',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
