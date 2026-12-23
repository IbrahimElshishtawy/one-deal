import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:market_space/core/design_system/deal_one_design_tokens.dart';
import 'package:market_space/core/providers/core_providers.dart';
import 'package:market_space/core/routing/route_names.dart';
import 'package:market_space/shared/widgets/app_network_image.dart';

class _DirectoryStoreItem {
  final String id;
  final String displayName;
  final String? description;
  final String? logoUrl;
  final bool isVerified;
  final int listingsCount;
  final double? avgRating;
  final int reviewsCount;
  final String departmentSlug;
  final String domain;

  const _DirectoryStoreItem({
    required this.id,
    required this.displayName,
    this.description,
    this.logoUrl,
    this.isVerified = false,
    this.listingsCount = 0,
    this.avgRating,
    this.reviewsCount = 0,
    required this.departmentSlug,
    required this.domain,
  });

  factory _DirectoryStoreItem.fromJson(Map<String, dynamic> json) {
    return _DirectoryStoreItem(
      id: json['id']?.toString() ?? '',
      displayName: json['displayName']?.toString() ?? '',
      description: json['description']?.toString(),
      logoUrl: json['logoUrl']?.toString(),
      isVerified: json['isVerified'] == true,
      listingsCount: (json['listingsCount'] as num?)?.toInt() ?? 0,
      avgRating: (json['avgRating'] as num?)?.toDouble(),
      reviewsCount: (json['reviewsCount'] as num?)?.toInt() ?? 0,
      departmentSlug: json['departmentSlug']?.toString() ?? '',
      domain: json['domain']?.toString() ?? 'general',
    );
  }
}

class _DirectoryDepartmentSection {
  final String slug;
  final String nameAr;
  final String nameEn;
  final String domain;
  final int totalStores;
  final List<_DirectoryStoreItem> stores;

  const _DirectoryDepartmentSection({
    required this.slug,
    required this.nameAr,
    required this.nameEn,
    required this.domain,
    required this.totalStores,
    required this.stores,
  });

  factory _DirectoryDepartmentSection.fromJson(Map<String, dynamic> json) {
    final rawStores = (json['stores'] as List? ?? const [])
        .whereType<Map>()
        .map((e) => _DirectoryStoreItem.fromJson(Map<String, dynamic>.from(e)))
        .toList();
    return _DirectoryDepartmentSection(
      slug: json['slug']?.toString() ?? '',
      nameAr: json['nameAr']?.toString() ?? '',
      nameEn: json['nameEn']?.toString() ?? '',
      domain: json['domain']?.toString() ?? 'general',
      totalStores: (json['totalStores'] as num?)?.toInt() ?? rawStores.length,
      stores: rawStores,
    );
  }
}

/// Global Stores Directory ("كل المتاجر — Deal One Stores").
/// Dynamically discovers active departments & real stores from `GET /home/stores`.
class GlobalStoresDirectoryPage extends ConsumerStatefulWidget {
  const GlobalStoresDirectoryPage({super.key});

  @override
  ConsumerState<GlobalStoresDirectoryPage> createState() =>
      _GlobalStoresDirectoryPageState();
}

class _GlobalStoresDirectoryPageState
    extends ConsumerState<GlobalStoresDirectoryPage> {
  final _searchCtrl = TextEditingController();
  Timer? _debounce;

  List<_DirectoryDepartmentSection> _sections = const [];
  String? _selectedDeptSlug;
  String _query = '';
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchCtrl.dispose();
    super.dispose();
  }

  void _onSearchChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), () {
      if (!mounted) return;
      _query = value.trim();
      unawaited(_load());
    });
  }

  Future<void> _load() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final res = await ref.read(apiClientProvider).get(
        '/home/stores',
        queryParameters: {
          if (_query.isNotEmpty) 'q': _query,
          'limitPerDepartment': 8,
        },
      );
      final raw = res.data is Map
          ? Map<String, dynamic>.from(res.data as Map)
          : const <String, dynamic>{};
      final data = raw['data'] is Map
          ? Map<String, dynamic>.from(raw['data'] as Map)
          : raw;
      final list = (data['departments'] as List? ?? const [])
          .whereType<Map>()
          .map(
            (e) => _DirectoryDepartmentSection.fromJson(
              Map<String, dynamic>.from(e),
            ),
          )
          .toList();

      if (!mounted) return;
      setState(() {
        _sections = list;
        if (_selectedDeptSlug != null &&
            !_sections.any((s) => s.slug == _selectedDeptSlug)) {
          _selectedDeptSlug = null;
        }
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

  String _itemCountLabel(String domain, int count, bool isArabic) {
    return switch (domain) {
      'real_estate' => isArabic ? '$count عقار' : '$count properties',
      'service' => isArabic ? '$count خدمة' : '$count services',
      _ => isArabic ? '$count منتج' : '$count products',
    };
  }

  IconData _domainIcon(String domain) {
    return switch (domain) {
      'real_estate' => Icons.apartment_rounded,
      'service' => Icons.engineering_rounded,
      'commerce' => Icons.storefront_rounded,
      _ => Icons.store_mall_directory_rounded,
    };
  }

  @override
  Widget build(BuildContext context) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final visibleSections = _selectedDeptSlug == null
        ? _sections
        : _sections.where((s) => s.slug == _selectedDeptSlug).toList();

    return Scaffold(
      key: const Key('global_stores_directory_page'),
      backgroundColor: DealOneTokens.pageBgOf(context),
      appBar: AppBar(
        backgroundColor: DealOneTokens.cardSurfaceOf(context),
        foregroundColor: DealOneTokens.textPrimaryOf(context),
        elevation: 0,
        title: Text(
          isArabic ? 'كل المتاجر' : 'Deal One Stores',
          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 17),
        ),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isArabic
                      ? 'اكتشف المتاجر والمكاتب ومقدمي الخدمات المعتمدين حسب كل قسم'
                      : 'Discover verified stores, offices, and providers across all departments',
                  style: TextStyle(
                    fontSize: 12.5,
                    color: DealOneTokens.textSecondaryOf(context),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  key: const Key('global_stores_search_field'),
                  controller: _searchCtrl,
                  onChanged: _onSearchChanged,
                  decoration: InputDecoration(
                    hintText: isArabic
                        ? 'ابحث باسم المتجر أو القسم...'
                        : 'Search stores or departments...',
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
              ],
            ),
          ),
          if (_sections.isNotEmpty)
            SizedBox(
              height: 40,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                children: [
                  Padding(
                    padding: const EdgeInsetsDirectional.only(end: 8),
                    child: ChoiceChip(
                      label: Text(isArabic ? 'الكل' : 'All'),
                      selected: _selectedDeptSlug == null,
                      onSelected: (_) =>
                          setState(() => _selectedDeptSlug = null),
                    ),
                  ),
                  ..._sections.map(
                    (sec) => Padding(
                      padding: const EdgeInsetsDirectional.only(end: 8),
                      child: ChoiceChip(
                        label: Text(
                          '${isArabic ? sec.nameAr : sec.nameEn} (${sec.totalStores})',
                        ),
                        selected: _selectedDeptSlug == sec.slug,
                        onSelected: (_) =>
                            setState(() => _selectedDeptSlug = sec.slug),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 6),
          Expanded(
            child: _isLoading && _sections.isEmpty
                ? const Center(child: CircularProgressIndicator())
                : _error != null && _sections.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              isArabic
                                  ? 'تعذر تحميل دليل المتاجر'
                                  : 'Failed to load stores directory',
                            ),
                            const SizedBox(height: 8),
                            FilledButton(
                              onPressed: _load,
                              child: Text(isArabic ? 'إعادة المحاولة' : 'Retry'),
                            ),
                          ],
                        ),
                      )
                    : visibleSections.isEmpty
                        ? Center(
                            child: Text(
                              isArabic
                                  ? 'لا توجد متاجر مطابقة حالياً'
                                  : 'No matching stores found',
                              style: TextStyle(
                                color: DealOneTokens.textSecondaryOf(context),
                              ),
                            ),
                          )
                        : RefreshIndicator(
                            onRefresh: _load,
                            child: ListView.separated(
                              padding: const EdgeInsets.fromLTRB(0, 6, 0, 28),
                              itemCount: visibleSections.length,
                              separatorBuilder: (_, _) =>
                                  const SizedBox(height: 16),
                              itemBuilder: (context, index) {
                                final sec = visibleSections[index];
                                return Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Padding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 16,
                                      ),
                                      child: Row(
                                        children: [
                                          Icon(
                                            _domainIcon(sec.domain),
                                            size: 18,
                                            color: DealOneTokens.primaryAccentOf(
                                              context,
                                            ),
                                          ),
                                          const SizedBox(width: 6),
                                          Expanded(
                                            child: Text(
                                              '${isArabic ? sec.nameAr : sec.nameEn} (${sec.totalStores})',
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                fontSize: 15,
                                                fontWeight: FontWeight.w800,
                                                color:
                                                    DealOneTokens.textPrimaryOf(
                                                      context,
                                                    ),
                                              ),
                                            ),
                                          ),
                                          TextButton(
                                            onPressed: () => context.push(
                                              RouteNames.departmentStoresFor(
                                                sec.slug,
                                              ),
                                            ),
                                            child: Text(
                                              isArabic ? 'عرض الكل' : 'View All',
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    SizedBox(
                                      height: 118,
                                      child: ListView.separated(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 16,
                                        ),
                                        scrollDirection: Axis.horizontal,
                                        itemCount: sec.stores.length,
                                        separatorBuilder: (_, _) =>
                                            const SizedBox(width: 10),
                                        itemBuilder: (context, idx) {
                                          final store = sec.stores[idx];
                                          final hasLogo = store.logoUrl != null &&
                                              store.logoUrl!.trim().isNotEmpty;
                                          return SizedBox(
                                            width: 184,
                                            child: Material(
                                              color:
                                                  DealOneTokens.cardSurfaceOf(
                                                    context,
                                                  ),
                                              borderRadius:
                                                  BorderRadius.circular(14),
                                              child: InkWell(
                                                onTap: () => context.push(
                                                  RouteNames
                                                      .departmentStoreProfileFor(
                                                        sec.slug,
                                                        store.id,
                                                      ),
                                                ),
                                                borderRadius:
                                                    BorderRadius.circular(14),
                                                child: Container(
                                                  padding: const EdgeInsets.all(
                                                    10,
                                                  ),
                                                  decoration: BoxDecoration(
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                          14,
                                                        ),
                                                    border: Border.all(
                                                      color: DealOneTokens
                                                          .dividerOf(context),
                                                    ),
                                                  ),
                                                  child: Column(
                                                    crossAxisAlignment:
                                                        CrossAxisAlignment.start,
                                                    mainAxisAlignment:
                                                        MainAxisAlignment
                                                            .spaceBetween,
                                                    children: [
                                                      Row(
                                                        children: [
                                                          ClipOval(
                                                            child: hasLogo
                                                                ? AppNetworkImage(
                                                                    imageUrl: store
                                                                        .logoUrl!,
                                                                    width: 40,
                                                                    height: 40,
                                                                    fit: BoxFit
                                                                        .cover,
                                                                  )
                                                                : Container(
                                                                    width: 40,
                                                                    height: 40,
                                                                    color: DealOneTokens
                                                                        .inputFillOf(
                                                                          context,
                                                                        ),
                                                                    child: Icon(
                                                                      _domainIcon(
                                                                        sec.domain,
                                                                      ),
                                                                      size: 20,
                                                                    ),
                                                                  ),
                                                          ),
                                                          const SizedBox(
                                                            width: 8,
                                                          ),
                                                          Expanded(
                                                            child: Text(
                                                              store.displayName,
                                                              maxLines: 2,
                                                              overflow:
                                                                  TextOverflow
                                                                      .ellipsis,
                                                              style: TextStyle(
                                                                fontSize: 12.5,
                                                                fontWeight:
                                                                    FontWeight
                                                                        .w700,
                                                                color: DealOneTokens
                                                                    .textPrimaryOf(
                                                                      context,
                                                                    ),
                                                              ),
                                                            ),
                                                          ),
                                                          if (store.isVerified)
                                                            const Icon(
                                                              Icons
                                                                  .verified_rounded,
                                                              size: 15,
                                                              color: Color(
                                                                0xFF38BDF8,
                                                              ),
                                                            ),
                                                        ],
                                                      ),
                                                      Row(
                                                        children: [
                                                          Expanded(
                                                            child: Text(
                                                              _itemCountLabel(
                                                                sec.domain,
                                                                store
                                                                    .listingsCount,
                                                                isArabic,
                                                              ),
                                                              style: TextStyle(
                                                                fontSize: 11,
                                                                color: DealOneTokens
                                                                    .textSecondaryOf(
                                                                      context,
                                                                    ),
                                                              ),
                                                            ),
                                                          ),
                                                          const Icon(
                                                            Icons
                                                                .chevron_right_rounded,
                                                            size: 16,
                                                          ),
                                                        ],
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                              ),
                                            ),
                                          );
                                        },
                                      ),
                                    ),
                                  ],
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
