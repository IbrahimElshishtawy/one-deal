import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:market_space/core/providers/core_providers.dart';
import 'package:market_space/features/appliances_decor/presentation/theme/commerce_design_tokens.dart';
import 'package:market_space/shared/widgets/app_network_image.dart';

/// Store Profile page strictly isolated to Appliances & Decor (`home-appliances`).
/// Shows ONLY this store's published & approved Appliances & Decor products.
class AppliancesStoreProfilePage extends ConsumerStatefulWidget {
  static const String sectionSlug = 'home-appliances';

  final String accountId;

  const AppliancesStoreProfilePage({super.key, required this.accountId});

  @override
  ConsumerState<AppliancesStoreProfilePage> createState() =>
      _AppliancesStoreProfilePageState();
}

class _AppliancesStoreProfilePageState
    extends ConsumerState<AppliancesStoreProfilePage> {
  final _searchCtrl = TextEditingController();
  final _scrollCtrl = ScrollController();
  Timer? _debounce;

  Map<String, dynamic>? _store;
  List<Map<String, dynamic>> _items = const [];
  bool _isLoading = true;
  bool _isLoadingMore = false;
  String? _error;
  int _page = 1;
  int _totalPages = 1;
  String _sort = 'newest';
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
        '/home/sections/${AppliancesStoreProfilePage.sectionSlug}/stores/${widget.accountId}',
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
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
      final meta = data['meta'] is Map ? Map<String, dynamic>.from(data['meta'] as Map) : const <String, dynamic>{};

      if (!mounted) return;
      setState(() {
        if (data['store'] is Map) {
          _store = Map<String, dynamic>.from(data['store'] as Map);
        }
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
    final storeName = _store?['displayName']?.toString() ??
        (isArabic ? 'المتجر' : 'Store');
    final logoUrl = _store?['logoUrl']?.toString();
    final description = _store?['description']?.toString();
    final isVerified = _store?['isVerified'] == true;
    final listingsCount = (_store?['listingsCount'] as num?)?.toInt() ?? _items.length;

    return Scaffold(
      key: const Key('appliances_store_profile_page'),
      backgroundColor: CommerceDesignTokens.backgroundOf(context),
      appBar: AppBar(
        backgroundColor: CommerceDesignTokens.surfaceOf(context),
        foregroundColor: CommerceDesignTokens.textPrimaryOf(context),
        elevation: 0,
        title: Text(
          storeName,
          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
        ),
      ),
      body: _isLoading && _store == null
          ? const Center(child: CircularProgressIndicator())
          : _error != null && _store == null
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        isArabic
                            ? 'تعذر تحميل بيانات المتجر'
                            : 'Failed to load store',
                      ),
                      const SizedBox(height: 8),
                      FilledButton(
                        onPressed: () => _load(reset: true),
                        child: Text(isArabic ? 'إعادة المحاولة' : 'Retry'),
                      ),
                    ],
                  ),
                )
              : RefreshIndicator(
                  onRefresh: () => _load(reset: true),
                  child: CustomScrollView(
                    controller: _scrollCtrl,
                    slivers: [
                      SliverToBoxAdapter(
                        child: Container(
                          margin: const EdgeInsets.fromLTRB(16, 12, 16, 10),
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: CommerceDesignTokens.surfaceOf(context),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: CommerceDesignTokens.borderOf(context),
                            ),
                          ),
                          child: Row(
                            children: [
                              ClipOval(
                                child: logoUrl != null && logoUrl.trim().isNotEmpty
                                    ? AppNetworkImage(
                                        imageUrl: logoUrl,
                                        width: 56,
                                        height: 56,
                                        fit: BoxFit.cover,
                                      )
                                    : Container(
                                        width: 56,
                                        height: 56,
                                        color: CommerceDesignTokens.borderOf(
                                          context,
                                        ),
                                        child: const Icon(
                                          Icons.storefront_rounded,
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
                                            storeName,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              fontSize: 16,
                                              fontWeight: FontWeight.w800,
                                              color: CommerceDesignTokens
                                                  .textPrimaryOf(context),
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
                                    if (description != null &&
                                        description.trim().isNotEmpty) ...[
                                      const SizedBox(height: 4),
                                      Text(
                                        description,
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: CommerceDesignTokens
                                              .textSecondaryOf(context),
                                        ),
                                      ),
                                    ],
                                    const SizedBox(height: 6),
                                    Text(
                                      isArabic
                                          ? '$listingsCount منتج في قسم الأجهزة والديكور'
                                          : '$listingsCount Appliances & Decor products',
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w600,
                                        color: CommerceDesignTokens
                                            .textSecondaryOf(context),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                          child: Row(
                            children: [
                              Expanded(
                                child: TextField(
                                  controller: _searchCtrl,
                                  onChanged: _onSearchChanged,
                                  decoration: InputDecoration(
                                    hintText: isArabic
                                        ? 'ابحث داخل منتجات المتجر...'
                                        : 'Search in store products...',
                                    prefixIcon: const Icon(
                                      Icons.search_rounded,
                                      size: 20,
                                    ),
                                    isDense: true,
                                    filled: true,
                                    fillColor: CommerceDesignTokens.surfaceOf(
                                      context,
                                    ),
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(12),
                                      borderSide: BorderSide(
                                        color: CommerceDesignTokens.borderOf(
                                          context,
                                        ),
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
                                    value: 'newest',
                                    child: Text(isArabic ? 'الأحدث' : 'Newest'),
                                  ),
                                  PopupMenuItem(
                                    value: 'price_asc',
                                    child: Text(
                                      isArabic
                                          ? 'الأقل سعراً'
                                          : 'Price: Low to High',
                                    ),
                                  ),
                                  PopupMenuItem(
                                    value: 'price_desc',
                                    child: Text(
                                      isArabic
                                          ? 'الأعلى سعراً'
                                          : 'Price: High to Low',
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                      if (_items.isEmpty)
                        SliverFillRemaining(
                          hasScrollBody: false,
                          child: Center(
                            child: Text(
                              isArabic
                                  ? 'لا توجد منتجات منشورة لهذا المتجر في قسم الأجهزة والديكور'
                                  : 'No published Appliances & Decor products for this store',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: CommerceDesignTokens.textSecondaryOf(
                                  context,
                                ),
                              ),
                            ),
                          ),
                        )
                      else
                        SliverPadding(
                          padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                          sliver: SliverGrid(
                            gridDelegate:
                                const SliverGridDelegateWithFixedCrossAxisCount(
                                  crossAxisCount: 2,
                                  mainAxisSpacing: 10,
                                  crossAxisSpacing: 10,
                                  childAspectRatio: 0.72,
                                ),
                            delegate: SliverChildBuilderDelegate(
                              (context, index) {
                                final item = _items[index];
                                final thumb = item['thumbnailUrl']?.toString();
                                final price = (item['price'] as num?)?.toDouble() ?? 0;
                                final currency = item['currency']?.toString() ?? 'EGP';
                                return Material(
                                  color: CommerceDesignTokens.surfaceOf(context),
                                  borderRadius: BorderRadius.circular(14),
                                  child: InkWell(
                                    onTap: () => context.push(
                                      '/listings/${item['id']}',
                                    ),
                                    borderRadius: BorderRadius.circular(14),
                                    child: Container(
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(14),
                                        border: Border.all(
                                          color: CommerceDesignTokens.borderOf(
                                            context,
                                          ),
                                        ),
                                      ),
                                      clipBehavior: Clip.antiAlias,
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Expanded(
                                            child: thumb != null &&
                                                    thumb.trim().isNotEmpty
                                                ? AppNetworkImage(
                                                    imageUrl: thumb,
                                                    width: double.infinity,
                                                    fit: BoxFit.cover,
                                                  )
                                                : Container(
                                                    color: CommerceDesignTokens
                                                        .borderOf(context),
                                                    child: const Center(
                                                      child: Icon(
                                                        Icons.image_outlined,
                                                      ),
                                                    ),
                                                  ),
                                          ),
                                          Padding(
                                            padding: const EdgeInsets.all(8),
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  item['title']?.toString() ??
                                                      '',
                                                  maxLines: 2,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: TextStyle(
                                                    fontSize: 12,
                                                    fontWeight: FontWeight.w700,
                                                    color: CommerceDesignTokens
                                                        .textPrimaryOf(context),
                                                  ),
                                                ),
                                                const SizedBox(height: 4),
                                                Text(
                                                  '${price.toStringAsFixed(0)} $currency',
                                                  style: const TextStyle(
                                                    fontSize: 13,
                                                    fontWeight: FontWeight.w800,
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
                              childCount: _items.length,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
    );
  }
}
