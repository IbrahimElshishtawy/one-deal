import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:market_space/core/design_system/deal_one_design_tokens.dart';
import 'package:market_space/core/providers/core_providers.dart';
import 'package:market_space/core/routing/route_names.dart';
import 'package:market_space/features/maps/domain/entities/map_category_config.dart';
import 'package:market_space/shared/widgets/app_network_image.dart';

enum StoreDirectoryViewStyle { showcase, grid, compact }

/// All Stores / Companies / Factories in a specific department (`/stores/:sectionSlug`).
/// Supports 3 professional view styles (Showcase Card, 2-Column Grid, Compact List)
/// and live filtering by entity type & verification status.
class DepartmentStoresPage extends ConsumerStatefulWidget {
  final String sectionSlug;

  const DepartmentStoresPage({super.key, required this.sectionSlug});

  @override
  ConsumerState<DepartmentStoresPage> createState() =>
      _DepartmentStoresPageState();
}

class _DepartmentStoresPageState extends ConsumerState<DepartmentStoresPage> {
  final _searchCtrl = TextEditingController();
  final _scrollCtrl = ScrollController();
  Timer? _debounce;

  List<Map<String, dynamic>> _items = const [];
  bool _isLoading = true;
  bool _isLoadingMore = false;
  String? _error;
  int _page = 1;
  int _totalPages = 1;
  String _sort = 'products_desc';
  String _query = '';
  String _typeFilter = 'all';
  StoreDirectoryViewStyle _viewStyle = StoreDirectoryViewStyle.showcase;

  @override
  void initState() {
    super.initState();
    _scrollCtrl.addListener(_onScroll);
    unawaited(_load(reset: true));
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
        '/home/sections/${widget.sectionSlug}/stores',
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
          .map((e) => Map<String, dynamic>.from(e))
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

  String _titleForSlug(bool isArabic) {
    return switch (widget.sectionSlug) {
      'real-estate' => isArabic ? 'مكاتب وشركات العقارات' : 'Real Estate Offices',
      'home-appliances' =>
        isArabic ? 'متاجر الأجهزة والديكور' : 'Appliances & Decor Stores',
      'services' =>
        isArabic ? 'مقدمو الخدمات والهندسة' : 'Service & Engineering Providers',
      'building-materials' =>
        isArabic ? 'موردو مواد البناء' : 'Building Materials Suppliers',
      'cars' => isArabic ? 'معارض ومراكز السيارات' : 'Auto Dealers & Centers',
      'fashion' => isArabic ? 'متاجر الأزياء' : 'Fashion Stores',
      _ => isArabic ? 'متاجر القسم' : 'Department Stores',
    };
  }

  String _entityTypeLabel(Map<String, dynamic> item, bool isArabic) {
    final raw = (item['accountType'] ?? item['type'] ?? '')
        .toString()
        .toLowerCase();
    if (raw.contains('factory') || raw.contains('manufacturer')) {
      return isArabic ? 'مصنع' : 'Factory';
    }
    if (raw.contains('company') || raw.contains('enterprise')) {
      return isArabic ? 'شركة' : 'Company';
    }
    if (raw.contains('supplier') || raw.contains('wholesaler')) {
      return isArabic ? 'مورد' : 'Supplier';
    }
    return isArabic ? 'متجر' : 'Store';
  }

  List<Map<String, dynamic>> get _filteredItems {
    if (_typeFilter == 'all') return _items;
    return _items.where((item) {
      final raw = (item['accountType'] ?? item['type'] ?? '')
          .toString()
          .toLowerCase();
      switch (_typeFilter) {
        case 'verified':
          return item['isVerified'] == true;
        case 'company':
          return raw.contains('company') || raw.contains('enterprise');
        case 'factory':
          return raw.contains('factory') || raw.contains('manufacturer');
        case 'store':
          return raw.isEmpty ||
              raw.contains('store') ||
              raw.contains('shop') ||
              raw.contains('supplier');
        default:
          return true;
      }
    }).toList();
  }

  void _openStore(String id) {
    if (id.isEmpty) return;
    context.push(RouteNames.departmentStoreProfileFor(widget.sectionSlug, id));
  }

  @override
  Widget build(BuildContext context) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final isBm =
        widget.sectionSlug == MapCategoryRegistry.buildingMaterialsSlug;
    final filtered = _filteredItems;

    final typeChips = <({String id, String labelAr, String labelEn})>[
      (id: 'all', labelAr: 'الكل', labelEn: 'All'),
      (id: 'company', labelAr: 'شركات', labelEn: 'Companies'),
      (id: 'factory', labelAr: 'مصانع', labelEn: 'Factories'),
      (id: 'store', labelAr: 'متاجر وموردون', labelEn: 'Stores'),
      (id: 'verified', labelAr: 'موثّق فقط', labelEn: 'Verified'),
    ];

    return Scaffold(
      key: Key('department_stores_page_${widget.sectionSlug}'),
      backgroundColor: DealOneTokens.pageBgOf(context),
      appBar: AppBar(
        backgroundColor: DealOneTokens.cardSurfaceOf(context),
        foregroundColor: DealOneTokens.textPrimaryOf(context),
        elevation: 0,
        title: Text(
          _titleForSlug(isArabic),
          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
        ),
        actions: [
          // View Style Switcher (Showcase / Grid / Compact)
          SegmentedButton<StoreDirectoryViewStyle>(
            key: const Key('stores_view_style_switcher'),
            showSelectedIcon: false,
            style: ButtonStyle(
              visualDensity: VisualDensity.compact,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              padding: WidgetStateProperty.all(
                const EdgeInsets.symmetric(horizontal: 6),
              ),
            ),
            segments: const [
              ButtonSegment(
                value: StoreDirectoryViewStyle.showcase,
                icon: Icon(Icons.view_agenda_outlined, size: 17),
              ),
              ButtonSegment(
                value: StoreDirectoryViewStyle.grid,
                icon: Icon(Icons.grid_view_rounded, size: 17),
              ),
              ButtonSegment(
                value: StoreDirectoryViewStyle.compact,
                icon: Icon(Icons.view_list_rounded, size: 17),
              ),
            ],
            selected: {_viewStyle},
            onSelectionChanged: (set) =>
                setState(() => _viewStyle = set.first),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: Column(
        children: [
          // Search & Sort Bar
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _searchCtrl,
                    onChanged: _onSearchChanged,
                    decoration: InputDecoration(
                      hintText: isArabic
                          ? 'ابحث عن شركة، مصنع، أو متجر...'
                          : 'Search company, factory, or store...',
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
                const SizedBox(width: 8),
                PopupMenuButton<String>(
                  initialValue: _sort,
                  icon: const Icon(Icons.sort_rounded),
                  onSelected: (val) {
                    setState(() => _sort = val);
                    unawaited(_load(reset: true));
                  },
                  itemBuilder: (_) => [
                    PopupMenuItem(
                      value: 'products_desc',
                      child: Text(isArabic ? 'الأكثر نشاطاً' : 'Most Listings'),
                    ),
                    PopupMenuItem(
                      value: 'newest',
                      child: Text(isArabic ? 'الأحدث' : 'Newest'),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // Type Filter Chips
          SizedBox(
            height: 42,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: typeChips.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final chip = typeChips[index];
                final selected = _typeFilter == chip.id;
                return ChoiceChip(
                  label: Text(isArabic ? chip.labelAr : chip.labelEn),
                  selected: selected,
                  selectedColor: DealOneTokens.amberWarm,
                  backgroundColor: DealOneTokens.cardSurfaceOf(context),
                  labelStyle: TextStyle(
                    color: selected
                        ? Colors.black
                        : DealOneTokens.textSecondaryOf(context),
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                  ),
                  onSelected: (_) => setState(() => _typeFilter = chip.id),
                );
              },
            ),
          ),

          const SizedBox(height: 6),

          Expanded(
            child: _isLoading && _items.isEmpty
                ? const Center(child: CircularProgressIndicator())
                : _error != null && _items.isEmpty
                    ? Center(
                        child: FilledButton(
                          onPressed: () => _load(reset: true),
                          child: Text(isArabic ? 'إعادة المحاولة' : 'Retry'),
                        ),
                      )
                    : filtered.isEmpty
                        ? Center(
                            child: Text(
                              isArabic
                                  ? 'لا توجد نتائج مطابقة حالياً'
                                  : 'No matching stores found',
                              style: TextStyle(
                                color: DealOneTokens.textSecondaryOf(context),
                              ),
                            ),
                          )
                        : RefreshIndicator(
                            onRefresh: () => _load(reset: true),
                            child: _viewStyle == StoreDirectoryViewStyle.grid
                                ? GridView.builder(
                                    controller: _scrollCtrl,
                                    padding: const EdgeInsets.fromLTRB(
                                      16,
                                      4,
                                      16,
                                      110,
                                    ),
                                    gridDelegate:
                                        const SliverGridDelegateWithFixedCrossAxisCount(
                                      crossAxisCount: 2,
                                      crossAxisSpacing: 12,
                                      mainAxisSpacing: 12,
                                      childAspectRatio: 0.82,
                                    ),
                                    itemCount: filtered.length,
                                    itemBuilder: (context, index) =>
                                        _buildGridCard(
                                          context,
                                          filtered[index],
                                          isArabic,
                                        ),
                                  )
                                : ListView.separated(
                                    controller: _scrollCtrl,
                                    padding: const EdgeInsets.fromLTRB(
                                      16,
                                      4,
                                      16,
                                      110,
                                    ),
                                    itemCount: filtered.length +
                                        (_isLoadingMore ? 1 : 0),
                                    separatorBuilder: (_, _) =>
                                        const SizedBox(height: 12),
                                    itemBuilder: (context, index) {
                                      if (index >= filtered.length) {
                                        return const Padding(
                                          padding: EdgeInsets.all(16),
                                          child: Center(
                                            child: CircularProgressIndicator(),
                                          ),
                                        );
                                      }
                                      final item = filtered[index];
                                      return _viewStyle ==
                                              StoreDirectoryViewStyle.showcase
                                          ? _buildShowcaseCard(
                                              context,
                                              item,
                                              isArabic,
                                              isBm: isBm,
                                            )
                                          : _buildCompactCard(
                                              context,
                                              item,
                                              isArabic,
                                            );
                                    },
                                  ),
                          ),
          ),
        ],
      ),
    );
  }

  /// Style 1: Executive Showcase Card (Banner strip + Type badge + Stats + Quick CTAs)
  Widget _buildShowcaseCard(
    BuildContext context,
    Map<String, dynamic> item,
    bool isArabic, {
    required bool isBm,
  }) {
    final id = item['id']?.toString() ?? '';
    final name = item['displayName']?.toString() ?? '';
    final desc = item['description']?.toString();
    final logo = item['logoUrl']?.toString();
    final isVerified = item['isVerified'] == true;
    final count = (item['listingsCount'] as num?)?.toInt() ?? 0;
    final typeLabel = _entityTypeLabel(item, isArabic);

    return Material(
      color: DealOneTokens.cardSurfaceOf(context),
      borderRadius: BorderRadius.circular(18),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => _openStore(id),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: DealOneTokens.dividerOf(context)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Accent Header Strip
              Container(
                padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      DealOneTokens.amberWarm.withValues(alpha: 0.16),
                      Colors.transparent,
                    ],
                  ),
                ),
                child: Row(
                  children: [
                    _StoreLogo(logo: logo, size: 54),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 15.5,
                                    color: DealOneTokens.textPrimaryOf(context),
                                  ),
                                ),
                              ),
                              if (isVerified) ...[
                                const SizedBox(width: 5),
                                const Icon(
                                  Icons.verified_rounded,
                                  size: 17,
                                  color: Color(0xFF38BDF8),
                                ),
                              ],
                            ],
                          ),
                          const SizedBox(height: 5),
                          Wrap(
                            spacing: 6,
                            runSpacing: 4,
                            children: [
                              _MetaPill(
                                label: typeLabel,
                                accent: true,
                              ),
                              _MetaPill(
                                label: isArabic
                                    ? '$count منتج / إعلان'
                                    : '$count listings',
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              if (desc != null && desc.trim().isNotEmpty)
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 2, 14, 10),
                  child: Text(
                    desc,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12.5,
                      height: 1.4,
                      color: DealOneTokens.textSecondaryOf(context),
                    ),
                  ),
                ),
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
                child: Row(
                  children: [
                    Expanded(
                      child: FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: DealOneTokens.amberWarm,
                          foregroundColor: Colors.black,
                          visualDensity: VisualDensity.compact,
                        ),
                        onPressed: () => _openStore(id),
                        icon: const Icon(Icons.storefront_outlined, size: 16),
                        label: Text(
                          isArabic ? 'عرض المنتجات' : 'View Catalog',
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 12.5,
                          ),
                        ),
                      ),
                    ),
                    if (isBm) ...[
                      const SizedBox(width: 8),
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          visualDensity: VisualDensity.compact,
                          side: BorderSide(
                            color: DealOneTokens.dividerOf(context),
                          ),
                        ),
                        onPressed: () =>
                            context.go(RouteNames.buildingMaterialsRfq),
                        icon: const Icon(Icons.request_quote_outlined, size: 16),
                        label: Text(
                          isArabic ? 'طلب تسعير' : 'RFQ',
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 12.5,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Style 2: 2-Column Modern Grid Card
  Widget _buildGridCard(
    BuildContext context,
    Map<String, dynamic> item,
    bool isArabic,
  ) {
    final id = item['id']?.toString() ?? '';
    final name = item['displayName']?.toString() ?? '';
    final logo = item['logoUrl']?.toString();
    final isVerified = item['isVerified'] == true;
    final count = (item['listingsCount'] as num?)?.toInt() ?? 0;
    final typeLabel = _entityTypeLabel(item, isArabic);

    return Material(
      color: DealOneTokens.cardSurfaceOf(context),
      borderRadius: BorderRadius.circular(16),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => _openStore(id),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: DealOneTokens.dividerOf(context)),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _StoreLogo(logo: logo, size: 56),
              const SizedBox(height: 10),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Flexible(
                    child: Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 13.5,
                        color: DealOneTokens.textPrimaryOf(context),
                      ),
                    ),
                  ),
                  if (isVerified) ...[
                    const SizedBox(width: 4),
                    const Icon(
                      Icons.verified_rounded,
                      size: 15,
                      color: Color(0xFF38BDF8),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 6),
              _MetaPill(label: typeLabel, accent: true),
              const Spacer(),
              Text(
                isArabic ? '$count منتج منشور' : '$count items',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: DealOneTokens.textSecondaryOf(context),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Style 3: Sleek Compact List Row
  Widget _buildCompactCard(
    BuildContext context,
    Map<String, dynamic> item,
    bool isArabic,
  ) {
    final id = item['id']?.toString() ?? '';
    final name = item['displayName']?.toString() ?? '';
    final desc = item['description']?.toString();
    final logo = item['logoUrl']?.toString();
    final isVerified = item['isVerified'] == true;
    final count = (item['listingsCount'] as num?)?.toInt() ?? 0;

    return Material(
      color: DealOneTokens.cardSurfaceOf(context),
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: () => _openStore(id),
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: DealOneTokens.dividerOf(context)),
          ),
          child: Row(
            children: [
              _StoreLogo(logo: logo, size: 46),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 14,
                              color: DealOneTokens.textPrimaryOf(context),
                            ),
                          ),
                        ),
                        if (isVerified) ...[
                          const SizedBox(width: 4),
                          const Icon(
                            Icons.verified_rounded,
                            size: 16,
                            color: Color(0xFF38BDF8),
                          ),
                        ],
                      ],
                    ),
                    if (desc != null && desc.trim().isNotEmpty) ...[
                      const SizedBox(height: 3),
                      Text(
                        desc,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          color: DealOneTokens.textSecondaryOf(context),
                        ),
                      ),
                    ],
                    const SizedBox(height: 4),
                    Text(
                      isArabic
                          ? '$count إعلان منشور'
                          : '$count published items',
                      style: TextStyle(
                        fontSize: 11.5,
                        color: DealOneTokens.textSecondaryOf(context),
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded),
            ],
          ),
        ),
      ),
    );
  }
}

class _StoreLogo extends StatelessWidget {
  final String? logo;
  final double size;

  const _StoreLogo({required this.logo, required this.size});

  @override
  Widget build(BuildContext context) {
    return ClipOval(
      child: logo != null && logo!.trim().isNotEmpty
          ? AppNetworkImage(
              imageUrl: logo!,
              width: size,
              height: size,
              fit: BoxFit.cover,
            )
          : Container(
              width: size,
              height: size,
              color: DealOneTokens.inputFillOf(context),
              child: Icon(
                Icons.storefront_rounded,
                size: size * 0.48,
                color: DealOneTokens.amberWarm,
              ),
            ),
    );
  }
}

class _MetaPill extends StatelessWidget {
  final String label;
  final bool accent;

  const _MetaPill({required this.label, this.accent = false});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: accent
            ? DealOneTokens.amberWarm.withValues(alpha: 0.16)
            : DealOneTokens.inputFillOf(context),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: accent
              ? DealOneTokens.amberWarm
              : DealOneTokens.textSecondaryOf(context),
        ),
      ),
    );
  }
}
