import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:market_space/core/providers/core_providers.dart';
import 'package:market_space/core/routing/route_names.dart';
import 'package:market_space/features/appliances_decor/presentation/theme/commerce_design_tokens.dart';
import 'package:market_space/shared/widgets/app_network_image.dart';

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

/// All Stores discovery page strictly scoped to Appliances & Decor (`home-appliances`).
class AppliancesAllStoresPage extends ConsumerStatefulWidget {
  static const String sectionSlug = 'home-appliances';

  const AppliancesAllStoresPage({super.key});

  @override
  ConsumerState<AppliancesAllStoresPage> createState() =>
      _AppliancesAllStoresPageState();
}

class _AppliancesAllStoresPageState
    extends ConsumerState<AppliancesAllStoresPage> {
  final _searchCtrl = TextEditingController();
  final _scrollCtrl = ScrollController();
  Timer? _debounce;

  List<_DepartmentStoreItem> _items = const [];
  bool _isLoading = true;
  bool _isLoadingMore = false;
  String? _error;
  int _page = 1;
  int _totalPages = 1;
  String _sort = 'products_desc';
  String _query = '';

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
        '/home/sections/${AppliancesAllStoresPage.sectionSlug}/stores',
        queryParameters: {
          'page': nextPage,
          'limit': 20,
          'sort': _sort,
          if (_query.isNotEmpty) 'q': _query,
        },
      );
      final raw = res.data is Map ? Map<String, dynamic>.from(res.data as Map) : const <String, dynamic>{};
      final data = raw['data'] is Map ? Map<String, dynamic>.from(raw['data'] as Map) : raw;
      final list = (data['items'] as List? ?? const [])
          .whereType<Map>()
          .map((e) => _DepartmentStoreItem.fromJson(Map<String, dynamic>.from(e)))
          .toList();
      final meta = data['meta'] is Map ? Map<String, dynamic>.from(data['meta'] as Map) : const <String, dynamic>{};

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

    return Scaffold(
      key: const Key('appliances_all_stores_page'),
      backgroundColor: CommerceDesignTokens.backgroundOf(context),
      appBar: AppBar(
        backgroundColor: CommerceDesignTokens.surfaceOf(context),
        foregroundColor: CommerceDesignTokens.textPrimaryOf(context),
        elevation: 0,
        title: Text(
          isArabic ? 'متاجر الأجهزة والديكور' : 'Appliances & Decor Stores',
          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
        ),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    key: const Key('all_stores_search_field'),
                    controller: _searchCtrl,
                    onChanged: _onSearchChanged,
                    decoration: InputDecoration(
                      hintText: isArabic
                          ? 'ابحث باسم المتجر...'
                          : 'Search stores...',
                      prefixIcon: const Icon(Icons.search_rounded, size: 20),
                      isDense: true,
                      filled: true,
                      fillColor: CommerceDesignTokens.surfaceOf(context),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(
                          color: CommerceDesignTokens.borderOf(context),
                        ),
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
              ],
            ),
          ),
          Expanded(
            child: _isLoading && _items.isEmpty
                ? const Center(child: CircularProgressIndicator())
                : _error != null && _items.isEmpty
                    ? Center(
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
                      )
                    : _items.isEmpty
                        ? Center(
                            child: Text(
                              isArabic
                                  ? 'لا توجد متاجر مطابقة'
                                  : 'No matching stores',
                              style: TextStyle(
                                color: CommerceDesignTokens.textSecondaryOf(
                                  context,
                                ),
                              ),
                            ),
                          )
                        : RefreshIndicator(
                            onRefresh: () => _load(reset: true),
                            child: ListView.separated(
                              controller: _scrollCtrl,
                              padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                              itemCount: _items.length + (_isLoadingMore ? 1 : 0),
                              separatorBuilder: (_, _) =>
                                  const SizedBox(height: 10),
                              itemBuilder: (context, index) {
                                if (index >= _items.length) {
                                  return const Padding(
                                    padding: EdgeInsets.all(16),
                                    child: Center(
                                      child: CircularProgressIndicator(),
                                    ),
                                  );
                                }
                                final store = _items[index];
                                final hasLogo = store.logoUrl != null &&
                                    store.logoUrl!.trim().isNotEmpty;
                                return Material(
                                  color: CommerceDesignTokens.surfaceOf(context),
                                  borderRadius: BorderRadius.circular(14),
                                  child: InkWell(
                                    onTap: () => context.push(
                                      RouteNames.appliancesStoreProfileFor(
                                        store.id,
                                      ),
                                    ),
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
                                          ClipOval(
                                            child: hasLogo
                                                ? AppNetworkImage(
                                                    imageUrl: store.logoUrl!,
                                                    width: 52,
                                                    height: 52,
                                                    fit: BoxFit.cover,
                                                  )
                                                : Container(
                                                    width: 52,
                                                    height: 52,
                                                    color: isDark
                                                        ? const Color(0xFF1F242D)
                                                        : CommerceDesignTokens
                                                            .surfaceMutedLight,
                                                    child: const Icon(
                                                      Icons.storefront_rounded,
                                                    ),
                                                  ),
                                          ),
                                          const SizedBox(width: 12),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Row(
                                                  children: [
                                                    Flexible(
                                                      child: Text(
                                                        store.displayName,
                                                        maxLines: 1,
                                                        overflow:
                                                            TextOverflow.ellipsis,
                                                        style: TextStyle(
                                                          fontWeight:
                                                              FontWeight.w700,
                                                          fontSize: 14,
                                                          color:
                                                              CommerceDesignTokens
                                                                  .textPrimaryOf(
                                                                    context,
                                                                  ),
                                                        ),
                                                      ),
                                                    ),
                                                    if (store.isVerified) ...[
                                                      const SizedBox(width: 4),
                                                      const Icon(
                                                        Icons.verified_rounded,
                                                        size: 16,
                                                        color: Color(0xFF38BDF8),
                                                      ),
                                                    ],
                                                  ],
                                                ),
                                                if (store.description != null &&
                                                    store.description!
                                                        .trim()
                                                        .isNotEmpty) ...[
                                                  const SizedBox(height: 3),
                                                  Text(
                                                    store.description!,
                                                    maxLines: 2,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                    style: TextStyle(
                                                      fontSize: 12,
                                                      color: CommerceDesignTokens
                                                          .textSecondaryOf(
                                                            context,
                                                          ),
                                                    ),
                                                  ),
                                                ],
                                                const SizedBox(height: 6),
                                                Row(
                                                  children: [
                                                    Text(
                                                      isArabic
                                                          ? '${store.listingsCount} منتج منشور'
                                                          : '${store.listingsCount} published products',
                                                      style: TextStyle(
                                                        fontSize: 11.5,
                                                        fontWeight:
                                                            FontWeight.w600,
                                                        color: CommerceDesignTokens
                                                            .textSecondaryOf(
                                                              context,
                                                            ),
                                                      ),
                                                    ),
                                                    if (store.avgRating !=
                                                        null) ...[
                                                      const SizedBox(width: 10),
                                                      const Icon(
                                                        Icons.star_rounded,
                                                        size: 14,
                                                        color:
                                                            Color(0xFFF59E0B),
                                                      ),
                                                      const SizedBox(width: 2),
                                                      Text(
                                                        '${store.avgRating!.toStringAsFixed(1)} (${store.reviewsCount})',
                                                        style: const TextStyle(
                                                          fontSize: 11.5,
                                                          fontWeight:
                                                              FontWeight.w700,
                                                        ),
                                                      ),
                                                    ],
                                                  ],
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
                              },
                            ),
                          ),
          ),
        ],
      ),
    );
  }
}
