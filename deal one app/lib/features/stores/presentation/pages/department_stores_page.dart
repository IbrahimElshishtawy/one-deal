import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:market_space/core/design_system/deal_one_design_tokens.dart';
import 'package:market_space/core/providers/core_providers.dart';
import 'package:market_space/core/routing/route_names.dart';
import 'package:market_space/shared/widgets/app_network_image.dart';

/// All Stores in a specific department (`/stores/:sectionSlug`).
/// Dynamically supports any active marketplace department.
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

  @override
  Widget build(BuildContext context) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;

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
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _searchCtrl,
                    onChanged: _onSearchChanged,
                    decoration: InputDecoration(
                      hintText: isArabic ? 'ابحث بالاسم...' : 'Search by name...',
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
                    : _items.isEmpty
                        ? Center(
                            child: Text(
                              isArabic
                                  ? 'لا توجد متاجر في هذا القسم حالياً'
                                  : 'No stores in this department yet',
                              style: TextStyle(
                                color: DealOneTokens.textSecondaryOf(context),
                              ),
                            ),
                          )
                        : RefreshIndicator(
                            onRefresh: () => _load(reset: true),
                            child: ListView.separated(
                              controller: _scrollCtrl,
                              padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                              itemCount:
                                  _items.length + (_isLoadingMore ? 1 : 0),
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
                                final item = _items[index];
                                final id = item['id']?.toString() ?? '';
                                final name =
                                    item['displayName']?.toString() ?? '';
                                final desc = item['description']?.toString();
                                final logo = item['logoUrl']?.toString();
                                final isVerified = item['isVerified'] == true;
                                final count =
                                    (item['listingsCount'] as num?)?.toInt() ??
                                    0;
                                return Material(
                                  color: DealOneTokens.cardSurfaceOf(context),
                                  borderRadius: BorderRadius.circular(14),
                                  child: InkWell(
                                    onTap: () => context.push(
                                      RouteNames.departmentStoreProfileFor(
                                        widget.sectionSlug,
                                        id,
                                      ),
                                    ),
                                    borderRadius: BorderRadius.circular(14),
                                    child: Container(
                                      padding: const EdgeInsets.all(12),
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(14),
                                        border: Border.all(
                                          color: DealOneTokens.dividerOf(
                                            context,
                                          ),
                                        ),
                                      ),
                                      child: Row(
                                        children: [
                                          ClipOval(
                                            child: logo != null &&
                                                    logo.trim().isNotEmpty
                                                ? AppNetworkImage(
                                                    imageUrl: logo,
                                                    width: 48,
                                                    height: 48,
                                                    fit: BoxFit.cover,
                                                  )
                                                : Container(
                                                    width: 48,
                                                    height: 48,
                                                    color: DealOneTokens
                                                        .inputFillOf(context),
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
                                                        name,
                                                        maxLines: 1,
                                                        overflow:
                                                            TextOverflow.ellipsis,
                                                        style: TextStyle(
                                                          fontWeight:
                                                              FontWeight.w700,
                                                          fontSize: 14,
                                                          color: DealOneTokens
                                                              .textPrimaryOf(
                                                                context,
                                                              ),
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
                                                if (desc != null &&
                                                    desc.trim().isNotEmpty) ...[
                                                  const SizedBox(height: 3),
                                                  Text(
                                                    desc,
                                                    maxLines: 2,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                    style: TextStyle(
                                                      fontSize: 12,
                                                      color: DealOneTokens
                                                          .textSecondaryOf(
                                                            context,
                                                          ),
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
                                                    color: DealOneTokens
                                                        .textSecondaryOf(
                                                          context,
                                                        ),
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
                              },
                            ),
                          ),
          ),
        ],
      ),
    );
  }
}
