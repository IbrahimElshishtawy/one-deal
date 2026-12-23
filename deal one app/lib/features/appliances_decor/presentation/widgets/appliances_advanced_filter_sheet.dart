import 'package:material_ui/material_ui.dart';
import 'package:market_space/core/marketplace/section_home_controller.dart';
import 'package:market_space/core/marketplace/section_home_models.dart';
import 'package:market_space/features/appliances_decor/application/providers/electronics_decor_config_provider.dart';
import 'package:market_space/features/appliances_decor/presentation/theme/commerce_design_tokens.dart';

/// Advanced E-Commerce Filter Bottom Sheet for Appliances & Decor.
/// - Grouped, expandable sections inspired by Amazon / Noon clarity.
/// - Exposes ONLY genuinely backend-supported filters (no fake/stub filters).
/// - Zero API calls on temporary edits; applies atomically on "Apply".
/// - Preserves current selections on reopen and supports "Clear All".
class AppliancesAdvancedFilterSheet extends StatefulWidget {
  final SectionFilterState initialFilters;
  final List<QuickCategoryItemConfig> subcategories;
  final List<SectionProviderItem> stores;

  const AppliancesAdvancedFilterSheet({
    super.key,
    required this.initialFilters,
    required this.subcategories,
    required this.stores,
  });

  static Future<SectionFilterState?> show(
    BuildContext context, {
    required SectionFilterState initialFilters,
    required List<QuickCategoryItemConfig> subcategories,
    required List<SectionProviderItem> stores,
  }) {
    return showModalBottomSheet<SectionFilterState>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: CommerceDesignTokens.backgroundOf(context),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => FractionallySizedBox(
        heightFactor: 0.88,
        child: AppliancesAdvancedFilterSheet(
          initialFilters: initialFilters,
          subcategories: subcategories,
          stores: stores,
        ),
      ),
    );
  }

  @override
  State<AppliancesAdvancedFilterSheet> createState() =>
      _AppliancesAdvancedFilterSheetState();
}

class _AppliancesAdvancedFilterSheetState
    extends State<AppliancesAdvancedFilterSheet> {
  late final TextEditingController _minPriceCtrl;
  late final TextEditingController _maxPriceCtrl;
  late final TextEditingController _brandCtrl;
  final TextEditingController _storeSearchCtrl = TextEditingController();

  String? _subcategorySlug;
  String? _condition; // null | NEW | USED
  String _sort = 'newest';
  bool _hasWarranty = false;
  bool _hasDiscount = false;
  String? _selectedStoreId;
  String _storeQuery = '';

  @override
  void initState() {
    super.initState();
    final f = widget.initialFilters;
    _minPriceCtrl = TextEditingController(
      text: f.minPrice != null ? f.minPrice!.toStringAsFixed(0) : '',
    );
    _maxPriceCtrl = TextEditingController(
      text: f.maxPrice != null ? f.maxPrice!.toStringAsFixed(0) : '',
    );
    _brandCtrl = TextEditingController(
      text: f.dynamicFilters['brand']?.toString() ?? '',
    );
    _subcategorySlug = f.subcategorySlug;
    _condition = f.condition;
    _sort = f.sort.isNotEmpty ? f.sort : 'newest';
    _hasWarranty = f.dynamicFilters['hasWarranty'] == true;
    _hasDiscount = f.dynamicFilters['hasDiscount'] == true;
    _selectedStoreId = f.dynamicFilters['storeId']?.toString();
  }

  @override
  void dispose() {
    _minPriceCtrl.dispose();
    _maxPriceCtrl.dispose();
    _brandCtrl.dispose();
    _storeSearchCtrl.dispose();
    super.dispose();
  }

  int get _activeCount {
    var count = 0;
    if (_minPriceCtrl.text.trim().isNotEmpty ||
        _maxPriceCtrl.text.trim().isNotEmpty) {
      count++;
    }
    if (_subcategorySlug != null && _subcategorySlug!.isNotEmpty) count++;
    if (_condition != null && _condition!.isNotEmpty) count++;
    if (_brandCtrl.text.trim().isNotEmpty) count++;
    if (_hasWarranty) count++;
    if (_hasDiscount) count++;
    if (_selectedStoreId != null && _selectedStoreId!.isNotEmpty) count++;
    if (_sort != 'newest') count++;
    return count;
  }

  void _clearAll() {
    setState(() {
      _minPriceCtrl.clear();
      _maxPriceCtrl.clear();
      _brandCtrl.clear();
      _storeSearchCtrl.clear();
      _storeQuery = '';
      _subcategorySlug = null;
      _condition = null;
      _sort = 'newest';
      _hasWarranty = false;
      _hasDiscount = false;
      _selectedStoreId = null;
    });
  }

  void _apply() {
    final minPrice = double.tryParse(_minPriceCtrl.text.trim());
    final maxPrice = double.tryParse(_maxPriceCtrl.text.trim());
    final nextDynamic = Map<String, dynamic>.from(
      widget.initialFilters.dynamicFilters,
    );

    final brand = _brandCtrl.text.trim();
    if (brand.isNotEmpty) {
      nextDynamic['brand'] = brand;
    } else {
      nextDynamic.remove('brand');
    }

    if (_hasWarranty) {
      nextDynamic['hasWarranty'] = true;
    } else {
      nextDynamic.remove('hasWarranty');
    }

    if (_hasDiscount) {
      nextDynamic['hasDiscount'] = true;
    } else {
      nextDynamic.remove('hasDiscount');
    }

    if (_selectedStoreId != null && _selectedStoreId!.isNotEmpty) {
      nextDynamic['storeId'] = _selectedStoreId;
    } else {
      nextDynamic.remove('storeId');
    }

    final result = widget.initialFilters.copyWith(
      subcategorySlug: _subcategorySlug,
      clearSubcategory: _subcategorySlug == null || _subcategorySlug!.isEmpty,
      condition: _condition,
      clearCondition: _condition == null || _condition!.isEmpty,
      minPrice: minPrice,
      clearMinPrice: minPrice == null,
      maxPrice: maxPrice,
      clearMaxPrice: maxPrice == null,
      sort: _sort,
      dynamicFilters: nextDynamic,
    );
    Navigator.of(context).pop(result);
  }

  @override
  Widget build(BuildContext context) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final filteredStores = _storeQuery.isEmpty
        ? widget.stores
        : widget.stores
              .where(
                (s) => s.displayName.toLowerCase().contains(
                  _storeQuery.toLowerCase(),
                ),
              )
              .toList();

    return Column(
      key: const Key('appliances_advanced_filter_sheet'),
      children: [
        // Header
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
          child: Row(
            children: [
              Expanded(
                child: Row(
                  children: [
                    Text(
                      isArabic ? 'تصفية المنتجات' : 'Filter Products',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: CommerceDesignTokens.textPrimaryOf(context),
                      ),
                    ),
                    if (_activeCount > 0) ...[
                      const SizedBox(width: 8),
                      Container(
                        key: const Key('filter_active_count_badge'),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF97316),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          '$_activeCount',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              TextButton(
                key: const Key('filter_clear_all_button'),
                onPressed: _clearAll,
                child: Text(isArabic ? 'مسح الكل' : 'Clear All'),
              ),
              IconButton(
                icon: const Icon(Icons.close_rounded),
                onPressed: () => Navigator.of(context).pop(),
              ),
            ],
          ),
        ),
        const Divider(height: 1),

        // Scrollable filter groups
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
            children: [
              // 1. Sorting
              ExpansionTile(
                initiallyExpanded: true,
                tilePadding: EdgeInsets.zero,
                title: Text(
                  isArabic ? 'الترتيب' : 'Sort By',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                children: [
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      ChoiceChip(
                        label: Text(isArabic ? 'الأحدث' : 'Newest'),
                        selected: _sort == 'newest',
                        onSelected: (_) => setState(() => _sort = 'newest'),
                      ),
                      ChoiceChip(
                        label: Text(
                          isArabic ? 'الأقل سعراً' : 'Price: Low to High',
                        ),
                        selected: _sort == 'price_asc',
                        onSelected: (_) => setState(() => _sort = 'price_asc'),
                      ),
                      ChoiceChip(
                        label: Text(
                          isArabic ? 'الأعلى سعراً' : 'Price: High to Low',
                        ),
                        selected: _sort == 'price_desc',
                        onSelected: (_) => setState(() => _sort = 'price_desc'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                ],
              ),

              // 2. Price Range
              ExpansionTile(
                initiallyExpanded: true,
                tilePadding: EdgeInsets.zero,
                title: Text(
                  isArabic ? 'نطاق السعر (ج.م)' : 'Price Range (EGP)',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          key: const Key('filter_min_price_field'),
                          controller: _minPriceCtrl,
                          keyboardType: TextInputType.number,
                          onChanged: (_) => setState(() {}),
                          decoration: InputDecoration(
                            labelText: isArabic ? 'الحد الأدنى' : 'Min Price',
                            isDense: true,
                            border: const OutlineInputBorder(),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextField(
                          key: const Key('filter_max_price_field'),
                          controller: _maxPriceCtrl,
                          keyboardType: TextInputType.number,
                          onChanged: (_) => setState(() {}),
                          decoration: InputDecoration(
                            labelText: isArabic ? 'الحد الأقصى' : 'Max Price',
                            isDense: true,
                            border: const OutlineInputBorder(),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                ],
              ),

              // 3. Product Condition
              ExpansionTile(
                initiallyExpanded: true,
                tilePadding: EdgeInsets.zero,
                title: Text(
                  isArabic ? 'حالة المنتج' : 'Condition',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                children: [
                  Wrap(
                    spacing: 8,
                    children: [
                      ChoiceChip(
                        label: Text(isArabic ? 'الكل' : 'All'),
                        selected: _condition == null,
                        onSelected: (_) => setState(() => _condition = null),
                      ),
                      ChoiceChip(
                        label: Text(isArabic ? 'جديد' : 'New'),
                        selected: _condition == 'NEW',
                        onSelected: (_) => setState(() => _condition = 'NEW'),
                      ),
                      ChoiceChip(
                        label: Text(isArabic ? 'مستعمل' : 'Pre-Owned'),
                        selected: _condition == 'USED',
                        onSelected: (_) => setState(() => _condition = 'USED'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                ],
              ),

              // 4. Category
              if (widget.subcategories.isNotEmpty)
                ExpansionTile(
                  tilePadding: EdgeInsets.zero,
                  title: Text(
                    isArabic ? 'التصنيف الفرعي' : 'Subcategory',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  children: [
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        ChoiceChip(
                          label: Text(isArabic ? 'الكل' : 'All'),
                          selected: _subcategorySlug == null,
                          onSelected: (_) =>
                              setState(() => _subcategorySlug = null),
                        ),
                        ...widget.subcategories
                            .where((c) => c.id != 'all' && c.slug.isNotEmpty)
                            .map(
                              (cat) => ChoiceChip(
                                label: Text(
                                  isArabic ? cat.titleAr : cat.titleEn,
                                ),
                                selected: _subcategorySlug == cat.slug,
                                onSelected: (_) =>
                                    setState(() => _subcategorySlug = cat.slug),
                              ),
                            ),
                      ],
                    ),
                    const SizedBox(height: 8),
                  ],
                ),

              // 5. Brand
              ExpansionTile(
                tilePadding: EdgeInsets.zero,
                title: Text(
                  isArabic ? 'العلامة التجارية (الماركة)' : 'Brand',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                children: [
                  TextField(
                    key: const Key('filter_brand_field'),
                    controller: _brandCtrl,
                    onChanged: (_) => setState(() {}),
                    decoration: InputDecoration(
                      hintText: isArabic
                          ? 'مثال: سامسونج، إل جي، توشيبا...'
                          : 'e.g. Samsung, LG, Toshiba...',
                      isDense: true,
                      border: const OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 10),
                ],
              ),

              // 6. Warranty & Offers
              ExpansionTile(
                initiallyExpanded: true,
                tilePadding: EdgeInsets.zero,
                title: Text(
                  isArabic ? 'الضمان والعروض' : 'Warranty & Offers',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                children: [
                  CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    value: _hasWarranty,
                    onChanged: (v) => setState(() => _hasWarranty = v == true),
                    title: Text(isArabic ? 'منتجات بضمان فقط' : 'With Warranty'),
                  ),
                  CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    value: _hasDiscount,
                    onChanged: (v) => setState(() => _hasDiscount = v == true),
                    title: Text(
                      isArabic ? 'عروض وخصومات فقط' : 'Offers & Discounts',
                    ),
                  ),
                ],
              ),

              // 7. Store
              if (widget.stores.isNotEmpty)
                ExpansionTile(
                  tilePadding: EdgeInsets.zero,
                  title: Text(
                    isArabic ? 'المتجر' : 'Store',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  children: [
                    if (widget.stores.length > 5) ...[
                      TextField(
                        controller: _storeSearchCtrl,
                        onChanged: (v) => setState(() => _storeQuery = v.trim()),
                        decoration: InputDecoration(
                          hintText: isArabic
                              ? 'ابحث عن متجر...'
                              : 'Search store...',
                          prefixIcon: const Icon(Icons.search_rounded, size: 18),
                          isDense: true,
                          border: const OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 8),
                    ],
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        ChoiceChip(
                          label: Text(isArabic ? 'كل المتاجر' : 'All Stores'),
                          selected: _selectedStoreId == null,
                          onSelected: (_) =>
                              setState(() => _selectedStoreId = null),
                        ),
                        ...filteredStores.map(
                          (store) => ChoiceChip(
                            label: Text(store.displayName),
                            selected: _selectedStoreId == store.id,
                            onSelected: (_) =>
                                setState(() => _selectedStoreId = store.id),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                  ],
                ),
            ],
          ),
        ),

        // Bottom Apply Bar
        const Divider(height: 1),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
          child: SizedBox(
            width: double.infinity,
            child: FilledButton(
              key: const Key('filter_apply_button'),
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFFF97316),
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              onPressed: _apply,
              child: Text(
                _activeCount > 0
                    ? (isArabic
                          ? 'تطبيق الفلاتر ($_activeCount)'
                          : 'Apply Filters ($_activeCount)')
                    : (isArabic ? 'تطبيق الفلاتر' : 'Apply Filters'),
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 14.5,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
