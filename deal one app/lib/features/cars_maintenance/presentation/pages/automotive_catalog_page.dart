import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import '../../../../core/providers/core_providers.dart';
import '../providers/automotive_ecosystem_providers.dart';
import '../theme/automotive_dark_tokens.dart';

/// Production Automotive Catalog & Browse Page for Brands & Categories.
/// Supports `/cars/catalog?mode=brands|categories&brand=...&category=...&title=...`.
class AutomotiveCatalogPage extends ConsumerStatefulWidget {
  const AutomotiveCatalogPage({
    super.key,
    this.initialBrand,
    this.initialCategory,
    this.initialMode = 'all',
    this.title,
  });

  final String? initialBrand;
  final String? initialCategory;
  final String initialMode;
  final String? title;

  @override
  ConsumerState<AutomotiveCatalogPage> createState() =>
      _AutomotiveCatalogPageState();
}

class _AutomotiveCatalogPageState extends ConsumerState<AutomotiveCatalogPage> {
  final _searchCtrl = TextEditingController();
  late String _selectedBrand;
  late String _selectedCategory;
  String _sort = 'newest';
  bool _loading = true;
  String? _error;
  List<Map<String, dynamic>> _items = const [];

  bool get _isAr => Localizations.localeOf(context).languageCode == 'ar';

  static const _brands = <Map<String, String>>[
    {'slug': 'all', 'ar': 'الكل', 'en': 'All'},
    {'slug': 'toyota', 'ar': 'تويوتا', 'en': 'Toyota'},
    {'slug': 'hyundai', 'ar': 'هيونداي', 'en': 'Hyundai'},
    {'slug': 'kia', 'ar': 'كيا', 'en': 'Kia'},
    {'slug': 'nissan', 'ar': 'نيسان', 'en': 'Nissan'},
    {'slug': 'mercedes', 'ar': 'مرسيدس', 'en': 'Mercedes'},
    {'slug': 'bmw', 'ar': 'بي إم دبليو', 'en': 'BMW'},
    {'slug': 'chevrolet', 'ar': 'شيفروليه', 'en': 'Chevrolet'},
    {'slug': 'mg', 'ar': 'إم جي', 'en': 'MG'},
  ];

  static const _categories = <Map<String, String>>[
    {'slug': 'cars-maintenance', 'ar': 'الكل', 'en': 'All'},
    {'slug': 'cars', 'ar': 'سيارات للبيع', 'en': 'Cars for Sale'},
    {'slug': 'cars-for-rent', 'ar': 'سيارات للإيجار', 'en': 'Cars for Rent'},
    {'slug': 'motorcycles', 'ar': 'دراجات نارية وسكوتر', 'en': 'Motorcycles'},
    {'slug': 'spare-parts', 'ar': 'قطع غيار وإكسسوارات', 'en': 'Spare Parts'},
    {'slug': 'trucks-heavy', 'ar': 'شاحنات ومعدات ثقيلة', 'en': 'Trucks & Heavy'},
    {'slug': 'maintenance-centers', 'ar': 'مراكز الصيانة', 'en': 'Maintenance'},
  ];

  @override
  void initState() {
    super.initState();
    _selectedBrand = widget.initialBrand?.trim().isNotEmpty == true
        ? widget.initialBrand!.trim()
        : 'all';
    _selectedCategory = widget.initialCategory?.trim().isNotEmpty == true
        ? widget.initialCategory!.trim()
        : 'cars-maintenance';
    _fetchListings();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _fetchListings() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final api = ref.read(apiClientProvider);
      final qParts = <String>[];
      if (_selectedBrand != 'all') qParts.add(_selectedBrand);
      if (_searchCtrl.text.trim().isNotEmpty) qParts.add(_searchCtrl.text.trim());

      final res = await api.get(
        '/listings',
        queryParameters: {
          'categorySlug': _selectedCategory,
          'sort': _sort,
          'limit': 30,
          if (qParts.isNotEmpty) 'q': qParts.join(' '),
        },
      );

      final body = res.data;
      List<dynamic> rawList = const [];
      if (body is Map<String, dynamic>) {
        final data = body['data'];
        if (data is List) {
          rawList = data;
        } else if (data is Map<String, dynamic> && data['items'] is List) {
          rawList = data['items'] as List;
        } else if (body['items'] is List) {
          rawList = body['items'] as List;
        }
      }

      if (!mounted) return;
      setState(() {
        _items = rawList
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final pageTitle = widget.title?.isNotEmpty == true
        ? widget.title!
        : widget.initialMode == 'brands'
            ? (_isAr ? 'تصفح حسب الماركة' : 'Browse by Brand')
            : (_isAr ? 'أقسام السيارات والصيانة' : 'Automotive Categories');

    return Scaffold(
      backgroundColor: AutomotiveDarkTokens.canvas,
      appBar: AppBar(
        backgroundColor: AutomotiveDarkTokens.surface,
        foregroundColor: AutomotiveDarkTokens.textPrimary,
        title: Text(pageTitle),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: TextField(
              controller: _searchCtrl,
              style: const TextStyle(color: AutomotiveDarkTokens.textPrimary),
              decoration: InputDecoration(
                hintText: _isAr ? 'ابحث في السيارات والأقسام...' : 'Search cars & categories...',
                hintStyle: const TextStyle(color: AutomotiveDarkTokens.textSecondary),
                prefixIcon: const Icon(Icons.search, color: AutomotiveDarkTokens.amber),
                filled: true,
                fillColor: AutomotiveDarkTokens.surface,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide.none,
                ),
              ),
              onSubmitted: (_) => _fetchListings(),
            ),
          ),
          // Brands rail
          SizedBox(
            height: 44,
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              scrollDirection: Axis.horizontal,
              itemCount: _brands.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (_, i) {
                final b = _brands[i];
                final active = _selectedBrand == b['slug'];
                return ChoiceChip(
                  label: Text(_isAr ? b['ar']! : b['en']!),
                  selected: active,
                  selectedColor: AutomotiveDarkTokens.amber,
                  backgroundColor: AutomotiveDarkTokens.surfaceElevated,
                  labelStyle: TextStyle(
                    color: active ? Colors.black : AutomotiveDarkTokens.textPrimary,
                  ),
                  onSelected: (_) {
                    setState(() => _selectedBrand = b['slug']!);
                    _fetchListings();
                  },
                );
              },
            ),
          ),
          const SizedBox(height: 6),
          // Categories rail
          SizedBox(
            height: 44,
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              scrollDirection: Axis.horizontal,
              itemCount: _categories.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (_, i) {
                final c = _categories[i];
                final active = _selectedCategory == c['slug'];
                return ChoiceChip(
                  label: Text(_isAr ? c['ar']! : c['en']!),
                  selected: active,
                  selectedColor: AutomotiveDarkTokens.amber,
                  backgroundColor: AutomotiveDarkTokens.surface,
                  labelStyle: TextStyle(
                    color: active ? Colors.black : AutomotiveDarkTokens.textPrimary,
                  ),
                  onSelected: (_) {
                    setState(() => _selectedCategory = c['slug']!);
                    _fetchListings();
                  },
                );
              },
            ),
          ),
          // Sort bar
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            child: Row(
              children: [
                Text(
                  _isAr ? '${_items.length} نتيجة' : '${_items.length} results',
                  style: const TextStyle(color: AutomotiveDarkTokens.textSecondary, fontSize: 12),
                ),
                const Spacer(),
                DropdownButton<String>(
                  value: _sort,
                  dropdownColor: AutomotiveDarkTokens.surfaceElevated,
                  underline: const SizedBox.shrink(),
                  style: const TextStyle(color: AutomotiveDarkTokens.amber, fontSize: 13),
                  items: [
                    DropdownMenuItem(value: 'newest', child: Text(_isAr ? 'الأحدث' : 'Newest')),
                    DropdownMenuItem(value: 'price_asc', child: Text(_isAr ? 'الأقل سعرًا' : 'Price: Low')),
                    DropdownMenuItem(value: 'price_desc', child: Text(_isAr ? 'الأعلى سعرًا' : 'Price: High')),
                  ],
                  onChanged: (v) {
                    if (v != null) {
                      setState(() => _sort = v);
                      _fetchListings();
                    }
                  },
                ),
              ],
            ),
          ),
          Expanded(
            child: _loading
                ? const Align(
                    alignment: Alignment.topCenter,
                    child: LinearProgressIndicator(color: AutomotiveDarkTokens.amber),
                  )
                : _error != null
                    ? Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              _isAr ? 'تعذر تحميل النتائج' : 'Failed to load listings',
                              style: const TextStyle(color: AutomotiveDarkTokens.textPrimary),
                            ),
                            const SizedBox(height: 10),
                            ElevatedButton(
                              onPressed: _fetchListings,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AutomotiveDarkTokens.amber,
                                foregroundColor: Colors.black,
                              ),
                              child: Text(_isAr ? 'إعادة المحاولة' : 'Retry'),
                            ),
                          ],
                        ),
                      )
                    : _items.isEmpty
                        ? Center(
                            child: Text(
                              _isAr
                                  ? 'لا توجد إعلانات مطابقة حاليًا'
                                  : 'No matching listings yet',
                              style: const TextStyle(color: AutomotiveDarkTokens.textSecondary),
                            ),
                          )
                        : RefreshIndicator(
                            color: AutomotiveDarkTokens.amber,
                            onRefresh: _fetchListings,
                            child: ListView.separated(
                              padding: const EdgeInsets.all(16),
                              itemCount: _items.length,
                              separatorBuilder: (_, _) => const SizedBox(height: 12),
                              itemBuilder: (_, i) {
                                final item = _items[i];
                                final id = (item['id'] ?? '').toString();
                                final imageUrl = _extractListingImageUrl(item);
                                return Material(
                                  color: AutomotiveDarkTokens.surface,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(16),
                                    side: const BorderSide(color: Colors.white12),
                                  ),
                                  clipBehavior: Clip.antiAlias,
                                  child: InkWell(
                                    onTap: () => context.push('/listings/$id'),
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        SizedBox(
                                          height: 170,
                                          width: double.infinity,
                                          child: imageUrl != null
                                              ? CachedNetworkImage(
                                                  imageUrl: imageUrl,
                                                  fit: BoxFit.cover,
                                                  placeholder: (_, _) => Container(
                                                    color: AutomotiveDarkTokens.surfaceElevated,
                                                    child: const Center(
                                                      child: Icon(
                                                        Icons.directions_car_outlined,
                                                        color: AutomotiveDarkTokens.amber,
                                                        size: 36,
                                                      ),
                                                    ),
                                                  ),
                                                  errorWidget: (_, _, _) => Container(
                                                    color: AutomotiveDarkTokens.surfaceElevated,
                                                    child: const Center(
                                                      child: Icon(
                                                        Icons.directions_car_outlined,
                                                        color: AutomotiveDarkTokens.textSecondary,
                                                        size: 36,
                                                      ),
                                                    ),
                                                  ),
                                                )
                                              : Container(
                                                  color: AutomotiveDarkTokens.surfaceElevated,
                                                  child: const Center(
                                                    child: Icon(
                                                      Icons.directions_car_outlined,
                                                      color: AutomotiveDarkTokens.amber,
                                                      size: 36,
                                                    ),
                                                  ),
                                                ),
                                        ),
                                        Padding(
                                          padding: const EdgeInsets.all(14),
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                item['title']?.toString() ?? '',
                                                style: const TextStyle(
                                                  color: AutomotiveDarkTokens.textPrimary,
                                                  fontWeight: FontWeight.bold,
                                                  fontSize: 15,
                                                ),
                                              ),
                                              const SizedBox(height: 6),
                                              Text(
                                                '${item['price'] ?? '—'} ${item['currency'] ?? 'EGP'}',
                                                style: const TextStyle(
                                                  color: AutomotiveDarkTokens.amber,
                                                  fontWeight: FontWeight.w700,
                                                ),
                                              ),
                                              const SizedBox(height: 10),
                                              Row(
                                                children: [
                                                  OutlinedButton.icon(
                                                    onPressed: () async {
                                                      await ref
                                                          .read(automotiveEcosystemDatasourceProvider)
                                                          .addOrReplaceComparisonCar(id);
                                                      if (context.mounted) {
                                                        ScaffoldMessenger.of(context).showSnackBar(
                                                          SnackBar(
                                                            content: Text(_isAr
                                                                ? 'تمت الإضافة للمقارنة'
                                                                : 'Added to comparison'),
                                                          ),
                                                        );
                                                      }
                                                    },
                                                    icon: const Icon(Icons.compare_arrows, size: 16),
                                                    label: Text(_isAr ? 'مقارنة' : 'Compare'),
                                                  ),
                                                  const SizedBox(width: 8),
                                                  ElevatedButton(
                                                    onPressed: () => context.push('/listings/$id'),
                                                    style: ElevatedButton.styleFrom(
                                                      backgroundColor: AutomotiveDarkTokens.amber,
                                                      foregroundColor: Colors.black,
                                                    ),
                                                    child: Text(_isAr ? 'التفاصيل' : 'Details'),
                                                  ),
                                                ],
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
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

  String? _extractListingImageUrl(Map<String, dynamic> item) {
    final direct = item['thumbnailUrl'] ??
        item['primaryImageUrl'] ??
        item['imageUrl'] ??
        item['coverUrl'];
    if (direct is String && direct.trim().isNotEmpty) return direct.trim();
    final media = item['media'];
    if (media is List && media.isNotEmpty) {
      final first = media.first;
      if (first is Map) {
        final url = first['thumbnailUrl'] ?? first['publicUrl'] ?? first['url'];
        if (url is String && url.trim().isNotEmpty) return url.trim();
      } else if (first is String && first.trim().isNotEmpty) {
        return first.trim();
      }
    }
    final images = item['images'];
    if (images is List && images.isNotEmpty && images.first is String) {
      final s = (images.first as String).trim();
      if (s.isNotEmpty) return s;
    }
    return null;
  }
}
