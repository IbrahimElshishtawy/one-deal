import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:market_space/core/theme/app_colors.dart';
import 'package:market_space/features/filters/domain/models/filter_models.dart';
import 'package:market_space/features/filters/presentation/providers/filter_providers.dart';
import 'package:market_space/features/search/data/dto/search_dto.dart';

class DynamicFilterSheet extends ConsumerStatefulWidget {
  final SearchQueryDto currentQuery;
  final void Function(SearchQueryDto updated) onApply;

  const DynamicFilterSheet({
    super.key,
    required this.currentQuery,
    required this.onApply,
  });

  static Future<void> show(
    BuildContext context, {
    required SearchQueryDto currentQuery,
    required void Function(SearchQueryDto updated) onApply,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => DynamicFilterSheet(
        currentQuery: currentQuery,
        onApply: onApply,
      ),
    );
  }

  @override
  ConsumerState<DynamicFilterSheet> createState() => _DynamicFilterSheetState();
}

class _DynamicFilterSheetState extends ConsumerState<DynamicFilterSheet> {
  late TextEditingController _minPriceCtrl;
  late TextEditingController _maxPriceCtrl;
  final Map<String, TextEditingController> _optionSearchCtrls = {};
  final Map<String, TextEditingController> _rangeMinCtrls = {};
  final Map<String, TextEditingController> _rangeMaxCtrls = {};
  final Map<String, TextEditingController> _textCtrls = {};

  String? _listingKind;
  String? _condition;
  String? _sellerType;
  bool _verifiedSeller = false;
  bool _hasImages = false;
  bool _hasVideo = false;
  bool _featured = false;
  bool _negotiable = false;
  bool _freeOnly = false;
  late Map<String, dynamic> _dynamicValues;
  int _selectedGroupIndex = 0;

  @override
  void initState() {
    super.initState();
    final q = widget.currentQuery;
    _minPriceCtrl = TextEditingController(
      text: q.minPrice != null ? q.minPrice!.toStringAsFixed(0) : '',
    );
    _maxPriceCtrl = TextEditingController(
      text: q.maxPrice != null ? q.maxPrice!.toStringAsFixed(0) : '',
    );
    _listingKind = q.listingKind;
    _condition = q.condition;
    _sellerType = q.sellerType;
    _verifiedSeller = q.verifiedSeller ?? false;
    _hasImages = q.hasImages ?? false;
    _hasVideo = q.hasVideo ?? false;
    _featured = q.featured ?? false;
    _negotiable = q.negotiable ?? false;
    _freeOnly = q.freeOnly ?? false;
    _dynamicValues = Map<String, dynamic>.from(q.dynamicFilters);
  }

  @override
  void dispose() {
    _minPriceCtrl.dispose();
    _maxPriceCtrl.dispose();
    for (final c in _optionSearchCtrls.values) {
      c.dispose();
    }
    for (final c in _rangeMinCtrls.values) {
      c.dispose();
    }
    for (final c in _rangeMaxCtrls.values) {
      c.dispose();
    }
    for (final c in _textCtrls.values) {
      c.dispose();
    }
    super.dispose();
  }

  Map<String, dynamic> get _combinedContextValues => {
        ..._dynamicValues,
        if (_listingKind != null) 'listingKind': _listingKind,
        if (_condition != null) 'condition': _condition,
      };

  int get _selectedCount {
    int c = 0;
    if (_minPriceCtrl.text.trim().isNotEmpty || _maxPriceCtrl.text.trim().isNotEmpty) c++;
    if (_listingKind != null) c++;
    if (_condition != null) c++;
    if (_sellerType != null) c++;
    if (_verifiedSeller) c++;
    if (_hasImages) c++;
    if (_hasVideo) c++;
    if (_featured) c++;
    if (_negotiable) c++;
    if (_freeOnly) c++;
    c += _dynamicValues.entries.where((e) {
      final v = e.value;
      if (v == null) return false;
      if (v is String && v.trim().isEmpty) return false;
      if (v is List && v.isEmpty) return false;
      if (v is Map &&
          (v['min'] == null || v['min'].toString().isEmpty) &&
          (v['max'] == null || v['max'].toString().isEmpty)) {
        return false;
      }
      return true;
    }).length;
    return c;
  }

  void _clearAll() {
    setState(() {
      _minPriceCtrl.clear();
      _maxPriceCtrl.clear();
      _listingKind = null;
      _condition = null;
      _sellerType = null;
      _verifiedSeller = false;
      _hasImages = false;
      _hasVideo = false;
      _featured = false;
      _negotiable = false;
      _freeOnly = false;
      _dynamicValues.clear();
      for (final c in _rangeMinCtrls.values) {
        c.clear();
      }
      for (final c in _rangeMaxCtrls.values) {
        c.clear();
      }
      for (final c in _textCtrls.values) {
        c.clear();
      }
    });
  }

  void _resetGroup(List<FilterDefinitionModel> defs) {
    setState(() {
      for (final d in defs) {
        _dynamicValues.remove(d.key);
        _rangeMinCtrls[d.key]?.clear();
        _rangeMaxCtrls[d.key]?.clear();
        _textCtrls[d.key]?.clear();
      }
    });
  }

  void _apply() {
    final cleanedDynamic = <String, dynamic>{};
    for (final entry in _dynamicValues.entries) {
      final v = entry.value;
      if (v == null) continue;
      if (v is String && v.trim().isEmpty) continue;
      if (v is List && v.isEmpty) continue;
      cleanedDynamic[entry.key] = v;
    }

    final minP = double.tryParse(_minPriceCtrl.text.trim());
    final maxP = double.tryParse(_maxPriceCtrl.text.trim());

    final updated = widget.currentQuery.copyWith(
      minPrice: minP,
      clearMinPrice: minP == null,
      maxPrice: maxP,
      clearMaxPrice: maxP == null,
      listingKind: _listingKind,
      clearListingKind: _listingKind == null,
      condition: _condition,
      clearCondition: _condition == null,
      sellerType: _sellerType,
      clearSellerType: _sellerType == null,
      verifiedSeller: _verifiedSeller ? true : null,
      clearVerifiedSeller: !_verifiedSeller,
      hasImages: _hasImages ? true : null,
      clearHasImages: !_hasImages,
      hasVideo: _hasVideo ? true : null,
      clearHasVideo: !_hasVideo,
      featured: _featured ? true : null,
      clearFeatured: !_featured,
      negotiable: _negotiable ? true : null,
      clearNegotiable: !_negotiable,
      freeOnly: _freeOnly ? true : null,
      clearFreeOnly: !_freeOnly,
      unitOfMeasure: cleanedDynamic['unit_of_measure']?.toString(),
      clearUnitOfMeasure: cleanedDynamic['unit_of_measure'] == null,
      dynamicFilters: cleanedDynamic,
      page: 1,
    );

    widget.onApply(updated);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final configAsync = ref.watch(
      publishedFilterConfigProvider(widget.currentQuery.categorySlug),
    );
    final screenWidth = MediaQuery.sizeOf(context).width;
    final isWide = screenWidth >= 720;

    return DraggableScrollableSheet(
      initialChildSize: 0.88,
      minChildSize: 0.5,
      maxChildSize: 0.96,
      expand: false,
      builder: (context, scrollController) {
        return Material(
          color: Theme.of(context).colorScheme.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              // Handle & Header
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
                child: Column(
                  children: [
                    Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: Colors.grey.shade400,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            isArabic ? 'تصفية متقدمة' : 'Advanced Filters',
                            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                                  fontWeight: FontWeight.bold,
                                ),
                          ),
                        ),
                        if (_selectedCount > 0)
                          TextButton(
                            onPressed: _clearAll,
                            child: Text(
                              isArabic ? 'مسح الكل ($_selectedCount)' : 'Clear All ($_selectedCount)',
                            ),
                          ),
                        IconButton(
                          onPressed: () => Navigator.of(context).pop(),
                          icon: const Icon(Icons.close),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const Divider(height: 1),

              // Body
              Expanded(
                child: configAsync.when(
                  loading: () => const Center(child: CircularProgressIndicator()),
                  error: (err, _) => Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.error_outline, size: 40),
                          const SizedBox(height: 8),
                          Text(
                            isArabic
                                ? 'تعذر تحميل فلاتر القسم'
                                : 'Could not load category filters',
                          ),
                          const SizedBox(height: 12),
                          OutlinedButton(
                            onPressed: () => ref.invalidate(
                              publishedFilterConfigProvider(
                                widget.currentQuery.categorySlug,
                              ),
                            ),
                            child: Text(isArabic ? 'إعادة المحاولة' : 'Retry'),
                          ),
                        ],
                      ),
                    ),
                  ),
                  data: (config) => _buildBody(
                    context,
                    config,
                    isArabic,
                    isWide,
                    scrollController,
                  ),
                ),
              ),

              // Sticky Footer
              const Divider(height: 1),
              SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                  child: Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: _clearAll,
                          child: Text(isArabic ? 'إعادة ضبط' : 'Reset'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        flex: 2,
                        child: FilledButton(
                          style: FilledButton.styleFrom(
                            backgroundColor: DealOneDesignColors.navy,
                          ),
                          onPressed: _apply,
                          child: Text(
                            _selectedCount > 0
                                ? (isArabic
                                    ? 'تطبيق الفلاتر ($_selectedCount)'
                                    : 'Apply Filters ($_selectedCount)')
                                : (isArabic ? 'عرض النتائج' : 'Show Results'),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildBody(
    BuildContext context,
    PublishedFilterConfigModel config,
    bool isArabic,
    bool isWide,
    ScrollController scrollController,
  ) {
    final visibleDefs = config.definitions
        .where((d) => d.isVisible && evaluateFilterVisibility(d, _combinedContextValues))
        .toList();

    // Organize sections: Universal + each FilterGroup + Ungrouped
    final sections = <({String title, List<FilterDefinitionModel> defs, bool isUniversal})>[
      (
        title: isArabic ? 'الفلاتر الأساسية والسعر' : 'Price, Seller & Details',
        defs: const [],
        isUniversal: true,
      ),
    ];

    for (final grp in config.groups) {
      final grpDefs = visibleDefs.where((d) => d.groupId == grp.id).toList();
      if (grpDefs.isNotEmpty) {
        sections.add((title: grp.label(isArabic), defs: grpDefs, isUniversal: false));
      }
    }

    final groupedIds = config.groups.map((g) => g.id).toSet();
    final ungrouped = visibleDefs
        .where((d) => d.groupId == null || !groupedIds.contains(d.groupId))
        .toList();
    if (ungrouped.isNotEmpty) {
      sections.add((
        title: isArabic ? 'مواصفات إضافية' : 'Additional Specifications',
        defs: ungrouped,
        isUniversal: false,
      ));
    }

    if (isWide) {
      final safeIdx = _selectedGroupIndex.clamp(0, sections.length - 1);
      final activeSection = sections[safeIdx];
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 220,
            child: ListView.builder(
              itemCount: sections.length,
              itemBuilder: (_, idx) {
                final selected = idx == safeIdx;
                return ListTile(
                  selected: selected,
                  title: Text(
                    sections[idx].title,
                    style: TextStyle(
                      fontWeight: selected ? FontWeight.bold : FontWeight.normal,
                    ),
                  ),
                  onTap: () => setState(() => _selectedGroupIndex = idx),
                );
              },
            ),
          ),
          const VerticalDivider(width: 1),
          Expanded(
            child: ListView(
              controller: scrollController,
              padding: const EdgeInsets.all(20),
              children: [
                if (activeSection.isUniversal)
                  _buildUniversalSection(config.universalFilters, isArabic)
                else
                  _buildDynamicDefsList(activeSection.defs, isArabic),
              ],
            ),
          ),
        ],
      );
    }

    return ListView(
      controller: scrollController,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      children: [
        for (int i = 0; i < sections.length; i++)
          Card(
            margin: const EdgeInsets.only(bottom: 12),
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
              side: BorderSide(color: Theme.of(context).dividerColor),
            ),
            child: ExpansionTile(
              initiallyExpanded: i <= 1,
              title: Text(
                sections[i].title,
                style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
              ),
              trailing: !sections[i].isUniversal
                  ? TextButton(
                      onPressed: () => _resetGroup(sections[i].defs),
                      child: Text(isArabic ? 'مسح' : 'Reset', style: const TextStyle(fontSize: 12)),
                    )
                  : null,
              childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              children: [
                if (sections[i].isUniversal)
                  _buildUniversalSection(config.universalFilters, isArabic)
                else
                  _buildDynamicDefsList(sections[i].defs, isArabic),
              ],
            ),
          ),
      ],
    );
  }

  Widget _buildUniversalSection(UniversalFiltersModel u, bool isArabic) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (u.priceEnabled) ...[
          Text(
            isArabic ? 'نطاق السعر (ج.م)' : 'Price Range (EGP)',
            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _minPriceCtrl,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: isArabic ? 'الحد الأدنى' : 'Min Price',
                    border: const OutlineInputBorder(),
                    isDense: true,
                  ),
                  onChanged: (_) => setState(() {}),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: _maxPriceCtrl,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: isArabic ? 'الحد الأقصى' : 'Max Price',
                    border: const OutlineInputBorder(),
                    isDense: true,
                  ),
                  onChanged: (_) => setState(() {}),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              if (u.supportsNegotiable)
                FilterChip(
                  label: Text(isArabic ? 'قابل للتفاوض' : 'Negotiable'),
                  selected: _negotiable,
                  onSelected: (v) => setState(() => _negotiable = v),
                ),
              if (u.supportsFree)
                FilterChip(
                  label: Text(isArabic ? 'مجاني' : 'Free'),
                  selected: _freeOnly,
                  onSelected: (v) => setState(() => _freeOnly = v),
                ),
            ],
          ),
          const SizedBox(height: 14),
        ],
        if (u.listingKindEnabled && u.listingKindOptions.isNotEmpty) ...[
          Text(
            isArabic ? 'نوع الإعلان' : 'Listing Type',
            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: u.listingKindOptions.map((opt) {
              final selected = _listingKind == opt.value;
              return ChoiceChip(
                label: Text(opt.label(isArabic)),
                selected: selected,
                onSelected: (v) => setState(() => _listingKind = v ? opt.value : null),
              );
            }).toList(),
          ),
          const SizedBox(height: 14),
        ],
        if (u.conditionEnabled && u.conditionOptions.isNotEmpty) ...[
          Text(
            isArabic ? 'الحالة' : 'Condition',
            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: u.conditionOptions.map((opt) {
              final selected = _condition == opt.value;
              return ChoiceChip(
                label: Text(opt.label(isArabic)),
                selected: selected,
                onSelected: (v) => setState(() => _condition = v ? opt.value : null),
              );
            }).toList(),
          ),
          const SizedBox(height: 14),
        ],
        Text(
          isArabic ? 'البائع والتفاصيل' : 'Seller & Listing Details',
          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 6,
          children: [
            FilterChip(
              label: Text(isArabic ? 'بائع موثق فقط' : 'Verified Seller'),
              selected: _verifiedSeller,
              onSelected: (v) => setState(() => _verifiedSeller = v),
            ),
            FilterChip(
              label: Text(isArabic ? 'إعلانات مميزة' : 'Featured'),
              selected: _featured,
              onSelected: (v) => setState(() => _featured = v),
            ),
            FilterChip(
              label: Text(isArabic ? 'بصور فقط' : 'With Images'),
              selected: _hasImages,
              onSelected: (v) => setState(() => _hasImages = v),
            ),
            FilterChip(
              label: Text(isArabic ? 'بفيديو' : 'With Video'),
              selected: _hasVideo,
              onSelected: (v) => setState(() => _hasVideo = v),
            ),
          ],
        ),
        if (u.sellerTypeOptions.isNotEmpty) ...[
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: u.sellerTypeOptions.map((opt) {
              final selected = _sellerType == opt.value;
              return ChoiceChip(
                label: Text(opt.label(isArabic)),
                selected: selected,
                onSelected: (v) => setState(() => _sellerType = v ? opt.value : null),
              );
            }).toList(),
          ),
        ],
      ],
    );
  }

  Widget _buildDynamicDefsList(List<FilterDefinitionModel> defs, bool isArabic) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: defs
          .map((def) => Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: _buildControl(def, isArabic),
              ))
          .toList(),
    );
  }

  Widget _buildControl(FilterDefinitionModel def, bool isArabic) {
    final unit = def.unit(isArabic);
    final titleText = unit != null && unit.isNotEmpty
        ? '${def.label(isArabic)} ($unit)'
        : def.label(isArabic);

    if (def.controlType == 'boolean') {
      final val = _dynamicValues[def.key] == true;
      return SwitchListTile(
        contentPadding: EdgeInsets.zero,
        title: Text(titleText, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
        value: val,
        onChanged: (v) => setState(() {
          if (v) {
            _dynamicValues[def.key] = true;
          } else {
            _dynamicValues.remove(def.key);
          }
        }),
      );
    }

    if (def.controlType == 'number_range' ||
        def.controlType == 'price_range' ||
        def.controlType == 'slider') {
      final current = _dynamicValues[def.key] is Map
          ? Map<String, dynamic>.from(_dynamicValues[def.key] as Map)
          : <String, dynamic>{};
      final minCtrl = _rangeMinCtrls.putIfAbsent(
        def.key,
        () => TextEditingController(text: current['min']?.toString() ?? ''),
      );
      final maxCtrl = _rangeMaxCtrls.putIfAbsent(
        def.key,
        () => TextEditingController(text: current['max']?.toString() ?? ''),
      );
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(titleText, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: minCtrl,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: isArabic ? 'من' : 'Min',
                    border: const OutlineInputBorder(),
                    isDense: true,
                  ),
                  onChanged: (v) => setState(() {
                    final next = Map<String, dynamic>.from(current);
                    if (v.trim().isEmpty) {
                      next.remove('min');
                    } else {
                      next['min'] = num.tryParse(v.trim()) ?? v.trim();
                    }
                    if (next.isEmpty) {
                      _dynamicValues.remove(def.key);
                    } else {
                      _dynamicValues[def.key] = next;
                    }
                  }),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextField(
                  controller: maxCtrl,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: isArabic ? 'إلى' : 'Max',
                    border: const OutlineInputBorder(),
                    isDense: true,
                  ),
                  onChanged: (v) => setState(() {
                    final next = Map<String, dynamic>.from(current);
                    if (v.trim().isEmpty) {
                      next.remove('max');
                    } else {
                      next['max'] = num.tryParse(v.trim()) ?? v.trim();
                    }
                    if (next.isEmpty) {
                      _dynamicValues.remove(def.key);
                    } else {
                      _dynamicValues[def.key] = next;
                    }
                  }),
                ),
              ),
            ],
          ),
        ],
      );
    }

    // Filter options for dependent_select & searchable_select
    var opts = def.options;
    final parentKey = def.dependsOnKey;
    if (parentKey != null && parentKey.isNotEmpty) {
      final parentVal = _dynamicValues[parentKey];
      if (parentVal != null && parentVal.toString().isNotEmpty) {
        final parentSet = parentVal is List
            ? parentVal.map((e) => e.toString()).toSet()
            : {parentVal.toString()};
        opts = opts
            .where((o) =>
                o.parentOptionValue == null ||
                parentSet.contains(o.parentOptionValue))
            .toList();
      }
    }

    if (opts.isNotEmpty) {
      final searchCtrl = def.isSearchable || def.controlType == 'searchable_select'
          ? _optionSearchCtrls.putIfAbsent(def.key, () => TextEditingController())
          : null;
      final filterQuery = searchCtrl?.text.trim().toLowerCase() ?? '';
      if (filterQuery.isNotEmpty) {
        opts = opts
            .where((o) =>
                o.labelAr.toLowerCase().contains(filterQuery) ||
                o.labelEn.toLowerCase().contains(filterQuery) ||
                o.value.toLowerCase().contains(filterQuery))
            .toList();
      }

      final isMulti = def.isMultiSelect ||
          def.controlType == 'multi_select' ||
          def.controlType == 'color_selector' ||
          def.controlType == 'size_selector';

      final selectedList = _dynamicValues[def.key] is List
          ? (_dynamicValues[def.key] as List).map((e) => e.toString()).toList()
          : (_dynamicValues[def.key] != null
              ? [_dynamicValues[def.key].toString()]
              : <String>[]);

      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(titleText, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
          if (searchCtrl != null) ...[
            const SizedBox(height: 6),
            TextField(
              controller: searchCtrl,
              decoration: InputDecoration(
                hintText: isArabic ? 'ابحث في الخيارات...' : 'Search options...',
                prefixIcon: const Icon(Icons.search, size: 18),
                border: const OutlineInputBorder(),
                isDense: true,
              ),
              onChanged: (_) => setState(() {}),
            ),
          ],
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: opts.map((opt) {
              final selected = selectedList.contains(opt.value);
              final colorDot = opt.colorHex != null ? _parseHexColor(opt.colorHex!) : null;
              return FilterChip(
                avatar: colorDot != null
                    ? CircleAvatar(
                        backgroundColor: colorDot,
                        radius: 8,
                      )
                    : null,
                label: Text(opt.label(isArabic)),
                selected: selected,
                onSelected: (v) => setState(() {
                  if (isMulti) {
                    final next = List<String>.from(selectedList);
                    if (v) {
                      if (!next.contains(opt.value)) next.add(opt.value);
                    } else {
                      next.remove(opt.value);
                    }
                    if (next.isEmpty) {
                      _dynamicValues.remove(def.key);
                    } else {
                      _dynamicValues[def.key] = next;
                    }
                  } else {
                    if (v) {
                      _dynamicValues[def.key] = opt.value;
                    } else {
                      _dynamicValues.remove(def.key);
                    }
                  }
                }),
              );
            }).toList(),
          ),
        ],
      );
    }

    // Fallback: Text or single Number input
    final ctrl = _textCtrls.putIfAbsent(
      def.key,
      () => TextEditingController(text: _dynamicValues[def.key]?.toString() ?? ''),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(titleText, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
        const SizedBox(height: 6),
        TextField(
          controller: ctrl,
          keyboardType:
              def.dataType == 'number' ? TextInputType.number : TextInputType.text,
          decoration: InputDecoration(
            hintText: titleText,
            border: const OutlineInputBorder(),
            isDense: true,
          ),
          onChanged: (v) => setState(() {
            if (v.trim().isEmpty) {
              _dynamicValues.remove(def.key);
            } else {
              _dynamicValues[def.key] = def.dataType == 'number'
                  ? (num.tryParse(v.trim()) ?? v.trim())
                  : v.trim();
            }
          }),
        ),
      ],
    );
  }

  Color? _parseHexColor(String hex) {
    final cleaned = hex.replaceFirst('#', '').trim();
    if (cleaned.length != 6) return null;
    final val = int.tryParse('FF$cleaned', radix: 16);
    return val != null ? Color(val) : null;
  }
}
