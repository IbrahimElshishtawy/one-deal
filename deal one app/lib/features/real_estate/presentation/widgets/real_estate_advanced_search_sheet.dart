import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:market_space/core/design_system/deal_one_design_tokens.dart';
import 'package:market_space/core/marketplace/section_home_controller.dart';
import 'package:market_space/core/marketplace/section_home_models.dart';
import 'package:market_space/core/providers/core_providers.dart';
import 'package:market_space/core/theme/app_colors.dart';
import 'package:market_space/features/locations/domain/entities/location_entity.dart';
import 'package:market_space/features/locations/presentation/providers/locations_providers.dart';

/// Result returned when the user confirms filters inside
/// [RealEstateAdvancedSearchSheet].
class RealEstateAdvancedSearchResult {
  final SectionFilterState filters;
  final GovernorateEntity? governorate;
  final CityEntity? city;
  final AreaEntity? area;

  const RealEstateAdvancedSearchResult({
    required this.filters,
    this.governorate,
    this.city,
    this.area,
  });
}

/// Opens the Dark-Mode-ready Real Estate Advanced Search Bottom Sheet above
/// the floating navigation bar (`useRootNavigator: true`, `isScrollControlled: true`,
/// `useSafeArea: true`).
Future<RealEstateAdvancedSearchResult?> showRealEstateAdvancedSearchSheet({
  required BuildContext context,
  required SectionFilterConfig filterConfig,
  required SectionFilterState currentFilters,
  required int initialMatchCount,
  GovernorateEntity? initialGovernorate,
  CityEntity? initialCity,
  AreaEntity? initialArea,
}) {
  return showModalBottomSheet<RealEstateAdvancedSearchResult>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => RealEstateAdvancedSearchSheet(
      filterConfig: filterConfig,
      initialFilters: currentFilters,
      initialMatchCount: initialMatchCount,
      initialGovernorate: initialGovernorate,
      initialCity: initialCity,
      initialArea: initialArea,
    ),
  );
}

class RealEstateAdvancedSearchSheet extends ConsumerStatefulWidget {
  final SectionFilterConfig filterConfig;
  final SectionFilterState initialFilters;
  final int initialMatchCount;
  final GovernorateEntity? initialGovernorate;
  final CityEntity? initialCity;
  final AreaEntity? initialArea;

  const RealEstateAdvancedSearchSheet({
    super.key,
    required this.filterConfig,
    required this.initialFilters,
    required this.initialMatchCount,
    this.initialGovernorate,
    this.initialCity,
    this.initialArea,
  });

  @override
  ConsumerState<RealEstateAdvancedSearchSheet> createState() =>
      _RealEstateAdvancedSearchSheetState();
}

class _RealEstateAdvancedSearchSheetState
    extends ConsumerState<RealEstateAdvancedSearchSheet> {
  static const double _saleMaxSlider = 25000000;
  static const double _rentMaxSlider = 100000;

  late final TextEditingController _minPriceCtrl;
  late final TextEditingController _maxPriceCtrl;
  late final TextEditingController _minAreaCtrl;
  late final TextEditingController _maxAreaCtrl;

  String? _listingKind;
  String? _propertyTypeId; // apartments | villas | lands | shops | admin
  String _sort = 'newest';
  int? _rooms;
  int? _baths;
  String? _finishing;
  String? _paymentMethod;
  bool _furnished = false;
  late Map<String, dynamic> _dynamicValues;

  GovernorateEntity? _selectedGov;
  CityEntity? _selectedCity;
  AreaEntity? _selectedArea;

  Timer? _debounce;
  CancelToken? _countCancelToken;
  int _matchCount = 0;
  bool _hasMoreMatches = false;
  bool _isCounting = false;

  bool get _isLandSelected => _propertyTypeId == 'lands';

  double get _sliderMax =>
      _listingKind == 'rent' ? _rentMaxSlider : _saleMaxSlider;

  String? get _priceValidationError {
    final minVal = double.tryParse(_minPriceCtrl.text.trim());
    final maxVal = double.tryParse(_maxPriceCtrl.text.trim());
    if (minVal != null && maxVal != null && minVal > maxVal) {
      return Directionality.of(context) == TextDirection.rtl
          ? 'الحد الأدنى للسعر يجب أن يكون أقل من أو يساوي الحد الأقصى'
          : 'Minimum price must be less than or equal to maximum price';
    }
    return null;
  }

  String? get _areaValidationError {
    final minVal = double.tryParse(_minAreaCtrl.text.trim());
    final maxVal = double.tryParse(_maxAreaCtrl.text.trim());
    if (minVal != null && maxVal != null && minVal > maxVal) {
      return Directionality.of(context) == TextDirection.rtl
          ? 'الحد الأدنى للمساحة يجب أن يكون أقل من أو يساوي الحد الأقصى'
          : 'Minimum area must be less than or equal to maximum area';
    }
    return null;
  }

  bool get _hasValidationError =>
      _priceValidationError != null || _areaValidationError != null;

  @override
  void initState() {
    super.initState();
    final f = widget.initialFilters;
    _listingKind = f.listingKind;
    _sort = f.sort;
    _dynamicValues = Map<String, dynamic>.from(f.dynamicFilters);
    _propertyTypeId = _resolvePropertyTypeId(
      f.subcategorySlug,
      _dynamicValues['unit_type']?.toString(),
    );

    _rooms = _parseInt(_dynamicValues['rooms']);
    _baths = _parseInt(_dynamicValues['baths']);
    _finishing = _dynamicValues['finishing']?.toString();
    _paymentMethod = _dynamicValues['payment_method']?.toString();
    _furnished = _dynamicValues['furnished'] == true;

    _minPriceCtrl = TextEditingController(
      text: f.minPrice != null ? f.minPrice!.toStringAsFixed(0) : '',
    );
    _maxPriceCtrl = TextEditingController(
      text: f.maxPrice != null ? f.maxPrice!.toStringAsFixed(0) : '',
    );
    _minAreaCtrl = TextEditingController(
      text: _dynamicValues['min_area_sqm']?.toString() ?? '',
    );
    _maxAreaCtrl = TextEditingController(
      text: _dynamicValues['max_area_sqm']?.toString() ?? '',
    );

    _selectedGov = widget.initialGovernorate;
    _selectedCity = widget.initialCity;
    _selectedArea = widget.initialArea;
    _matchCount = widget.initialMatchCount;
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _countCancelToken?.cancel('Sheet disposed');
    _minPriceCtrl.dispose();
    _maxPriceCtrl.dispose();
    _minAreaCtrl.dispose();
    _maxAreaCtrl.dispose();
    super.dispose();
  }

  int? _parseInt(dynamic v) {
    if (v == null) return null;
    if (v is int) return v;
    if (v is num) return v.toInt();
    return int.tryParse(v.toString());
  }

  String? _resolvePropertyTypeId(String? slug, String? unitType) {
    if (slug == null || slug.isEmpty) return null;
    if (slug == 'apartments-for-sale' || slug == 'apartments-for-rent') {
      return 'apartments';
    }
    if (slug == 'villas-for-sale' || slug == 'villas-for-rent') {
      return 'villas';
    }
    if (slug == 'lands-for-sale') return 'lands';
    if (slug == 'commercial-units') {
      if (unitType == 'مكتب إداري') return 'admin';
      return 'shops';
    }
    return null;
  }

  String? _resolveSubcategorySlug() {
    switch (_propertyTypeId) {
      case 'apartments':
        return _listingKind == 'rent'
            ? 'apartments-for-rent'
            : 'apartments-for-sale';
      case 'villas':
        return _listingKind == 'rent' ? 'villas-for-rent' : 'villas-for-sale';
      case 'lands':
        return 'lands-for-sale';
      case 'shops':
      case 'admin':
        return 'commercial-units';
      default:
        return null;
    }
  }

  SectionFilterState _buildDraftFilterState() {
    final dyn = Map<String, dynamic>.from(_dynamicValues);

    // Property type unit_type mapping
    if (_propertyTypeId == 'shops') {
      dyn['unit_type'] = 'محل تجاري';
    } else if (_propertyTypeId == 'admin') {
      dyn['unit_type'] = 'مكتب إداري';
    } else {
      dyn.remove('unit_type');
    }

    // Conditional UI: hide & clear rooms/baths/finishing for lands
    if (_isLandSelected) {
      dyn.remove('rooms');
      dyn.remove('baths');
      dyn.remove('finishing');
      dyn.remove('furnished');
    } else {
      if (_rooms != null) {
        dyn['rooms'] = _rooms;
      } else {
        dyn.remove('rooms');
      }
      if (_baths != null) {
        dyn['baths'] = _baths;
      } else {
        dyn.remove('baths');
      }
      if (_finishing != null && _finishing!.isNotEmpty) {
        dyn['finishing'] = _finishing;
      } else {
        dyn.remove('finishing');
      }
      if (_furnished) {
        dyn['furnished'] = true;
      } else {
        dyn.remove('furnished');
      }
    }

    if (_paymentMethod != null && _paymentMethod!.isNotEmpty) {
      dyn['payment_method'] = _paymentMethod;
    } else {
      dyn.remove('payment_method');
    }

    final minArea = double.tryParse(_minAreaCtrl.text.trim());
    final maxArea = double.tryParse(_maxAreaCtrl.text.trim());
    if (minArea != null) {
      dyn['min_area_sqm'] = minArea.toInt();
    } else {
      dyn.remove('min_area_sqm');
    }
    if (maxArea != null) {
      dyn['max_area_sqm'] = maxArea.toInt();
    } else {
      dyn.remove('max_area_sqm');
    }

    if (_selectedArea != null) {
      dyn['area_id'] = _selectedArea!.id;
    } else {
      dyn.remove('area_id');
    }

    return SectionFilterState(
      subcategorySlug: _resolveSubcategorySlug(),
      searchQuery: widget.initialFilters.searchQuery,
      listingKind: _listingKind,
      condition: widget.initialFilters.condition,
      minPrice: double.tryParse(_minPriceCtrl.text.trim()),
      maxPrice: double.tryParse(_maxPriceCtrl.text.trim()),
      sort: _sort,
      dynamicFilters: dyn,
    );
  }

  void _scheduleCountRefresh() {
    _debounce?.cancel();
    if (_hasValidationError) return;
    _debounce = Timer(const Duration(milliseconds: 350), _fetchRealCount);
  }

  Future<void> _fetchRealCount() async {
    if (!mounted || _hasValidationError) return;
    _countCancelToken?.cancel('Superseded by newer filter draft');
    final token = CancelToken();
    _countCancelToken = token;

    setState(() => _isCounting = true);
    try {
      final draft = _buildDraftFilterState();
      final repo = ref.read(sectionHomeRepositoryProvider);
      final feed = await repo.fetchFilteredSectionListings(
        sectionSlug: 'real-estate',
        subcategorySlug: draft.subcategorySlug,
        query: draft.searchQuery,
        sort: draft.sort,
        governorateId: _selectedGov?.id,
        cityId: _selectedCity?.id,
        minPrice: draft.minPrice,
        maxPrice: draft.maxPrice,
        listingKind: draft.listingKind,
        condition: draft.condition,
        dynamicFilters: draft.dynamicFilters,
        limit: 50,
        cancelToken: token,
      );
      if (!mounted || token.isCancelled) return;
      setState(() {
        _matchCount = feed.items.length;
        _hasMoreMatches = feed.hasMore;
        _isCounting = false;
      });
    } catch (_) {
      if (!mounted || token.isCancelled) return;
      setState(() => _isCounting = false);
    }
  }

  void _resetAll() {
    setState(() {
      _listingKind = null;
      _propertyTypeId = null;
      _sort = 'newest';
      _rooms = null;
      _baths = null;
      _finishing = null;
      _paymentMethod = null;
      _furnished = false;
      _dynamicValues = {};
      _minPriceCtrl.clear();
      _maxPriceCtrl.clear();
      _minAreaCtrl.clear();
      _maxAreaCtrl.clear();
      _selectedGov = null;
      _selectedCity = null;
      _selectedArea = null;
    });
    _scheduleCountRefresh();
  }

  void _apply() {
    if (_hasValidationError) return;
    Navigator.of(context).pop(
      RealEstateAdvancedSearchResult(
        filters: _buildDraftFilterState(),
        governorate: _selectedGov,
        city: _selectedCity,
        area: _selectedArea,
      ),
    );
  }

  RangeValues _currentPriceRangeValues() {
    final maxLimit = _sliderMax;
    final parsedMin = (double.tryParse(_minPriceCtrl.text.trim()) ?? 0.0)
        .clamp(0.0, maxLimit);
    final parsedMax = (double.tryParse(_maxPriceCtrl.text.trim()) ?? maxLimit)
        .clamp(parsedMin, maxLimit);
    return RangeValues(parsedMin, parsedMax);
  }

  List<String> _finishingOptions(bool isArabic) {
    final field = widget.filterConfig.fields
        .where((f) => f.key == 'finishing')
        .firstOrNull;
    if (field != null && field.options.isNotEmpty) {
      return field.options;
    }
    return isArabic
        ? const ['بدون تشطيب', 'نصف تشطيب', 'لوكس', 'سوبر لوكس', 'ألترا سوبر لوكس']
        : const ['Unfinished', 'Semi-Finished', 'Lux', 'Super Lux', 'Ultra Super Lux'];
  }

  List<String> _paymentMethodOptions() {
    final field = widget.filterConfig.fields
        .where((f) => f.key == 'payment_method')
        .firstOrNull;
    return field?.options ?? const [];
  }

  List<SectionFilterField> _amenityBooleanFields() {
    const handledKeys = {
      'rooms',
      'baths',
      'finishing',
      'furnished',
      'area_sqm',
      'land_area_sqm',
      'min_area_sqm',
      'max_area_sqm',
      'payment_method',
      'unit_type',
      'area_id',
    };
    return widget.filterConfig.fields
        .where((f) => f.type == 'boolean' && !handledKeys.contains(f.key))
        .toList(growable: false);
  }

  @override
  Widget build(BuildContext context) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final surfaceBg = isDark ? AppColors.darkSurface : Colors.white;
    final sheetBg = isDark ? AppColors.darkBackground : const Color(0xFFF8FAFC);
    final borderColor = isDark
        ? AppColors.darkBorder
        : Colors.black.withValues(alpha: 0.08);
    final textPrimary =
        isDark ? AppColors.darkTextPrimary : DealOneDesignColors.navy;
    final viewInsetsBottom = MediaQuery.viewInsetsOf(context).bottom;
    final govsAsync = ref.watch(governoratesProvider);
    final areasAsync = _selectedCity != null
        ? ref.watch(cityAreasFamily(_selectedCity!.id))
        : null;

    final priceRange = _currentPriceRangeValues();
    final paymentOptions = _paymentMethodOptions();
    final amenityFields = _amenityBooleanFields();

    final ctaText = _isCounting
        ? (isArabic ? 'جاري حساب النتائج...' : 'Counting matches...')
        : isArabic
        ? 'عرض $_matchCount${_hasMoreMatches ? '+' : ''} عقار مطابق'
        : 'Show $_matchCount${_hasMoreMatches ? '+' : ''} Matching Properties';

    return Padding(
      padding: EdgeInsets.only(bottom: viewInsetsBottom),
      child: DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.86,
        minChildSize: 0.5,
        maxChildSize: 0.96,
        builder: (context, scrollController) {
          return Container(
            key: const Key('real_estate_advanced_search_sheet'),
            decoration: BoxDecoration(
              color: sheetBg,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(24),
              ),
              border: Border.all(color: borderColor),
            ),
            child: Column(
              children: [
                // Drag Handle + Header
                const SizedBox(height: 10),
                Container(
                  width: 42,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey.withValues(alpha: 0.4),
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
                  child: Row(
                    children: [
                      Icon(
                        Icons.tune,
                        size: 20,
                        color: isDark
                            ? DealOneTokens.amberWarm
                            : DealOneDesignColors.navy,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          isArabic ? 'البحث المتقدم للعقارات' : 'Advanced Property Search',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w900,
                            color: textPrimary,
                          ),
                        ),
                      ),
                      TextButton(
                        key: const Key('advanced_search_reset_btn'),
                        onPressed: _resetAll,
                        child: Text(
                          isArabic ? 'إعادة ضبط' : 'Reset',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            color: isDark
                                ? DealOneTokens.amberWarm
                                : DealOneDesignColors.navy,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Divider(height: 1, color: borderColor),

                // Scrollable Filters Body
                Expanded(
                  child: ListView(
                    controller: scrollController,
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
                    children: [
                      // 1. Operation Type
                      _SectionTitle(isArabic ? 'نوع العملية' : 'Operation Type'),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          _FilterPill(
                            key: const Key('adv_op_all'),
                            label: isArabic ? 'الكل' : 'All',
                            selected: _listingKind == null,
                            onTap: () {
                              setState(() => _listingKind = null);
                              _scheduleCountRefresh();
                            },
                          ),
                          _FilterPill(
                            key: const Key('adv_op_sale'),
                            label: isArabic ? 'بيع' : 'Sale',
                            selected: _listingKind == 'sale',
                            onTap: () {
                              setState(() => _listingKind = 'sale');
                              _scheduleCountRefresh();
                            },
                          ),
                          _FilterPill(
                            key: const Key('adv_op_rent'),
                            label: isArabic ? 'إيجار' : 'Rent',
                            selected: _listingKind == 'rent',
                            onTap: () {
                              setState(() => _listingKind = 'rent');
                              _scheduleCountRefresh();
                            },
                          ),
                        ],
                      ),
                      const SizedBox(height: 18),

                      // 2. Property Type
                      _SectionTitle(isArabic ? 'نوع العقار' : 'Property Type'),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final entry in [
                            ('apartments', isArabic ? 'شقق' : 'Apartments'),
                            ('villas', isArabic ? 'فلل' : 'Villas'),
                            ('lands', isArabic ? 'أراضي' : 'Lands'),
                            ('shops', isArabic ? 'محلات' : 'Shops'),
                            ('admin', isArabic ? 'إداري' : 'Office'),
                          ])
                            _FilterPill(
                              key: Key('adv_type_${entry.$1}'),
                              label: entry.$2,
                              selected: _propertyTypeId == entry.$1,
                              onTap: () {
                                setState(() {
                                  _propertyTypeId =
                                      _propertyTypeId == entry.$1
                                      ? null
                                      : entry.$1;
                                });
                                _scheduleCountRefresh();
                              },
                            ),
                        ],
                      ),
                      const SizedBox(height: 18),

                      // 3. Location (Governorate -> City -> Area)
                      if (widget.filterConfig.supportsLocation) ...[
                        _SectionTitle(isArabic ? 'الموقع' : 'Location'),
                        govsAsync.when(
                          loading: () => const Padding(
                            padding: EdgeInsets.symmetric(vertical: 8),
                            child: LinearProgressIndicator(minHeight: 2),
                          ),
                          error: (_, _) => const SizedBox.shrink(),
                          data: (govs) {
                            if (govs.isEmpty) return const SizedBox.shrink();
                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                DropdownButtonFormField<int?>(
                                  key: const Key('adv_governorate_dropdown'),
                                  initialValue: govs.any((g) => g.id == _selectedGov?.id)
                                      ? _selectedGov?.id
                                      : null,
                                  isExpanded: true,
                                  decoration: _inputDecoration(
                                    context,
                                    isArabic ? 'المحافظة' : 'Governorate',
                                  ),
                                  items: [
                                    DropdownMenuItem<int?>(
                                      value: null,
                                      child: Text(
                                        isArabic ? 'كل المحافظات' : 'All Governorates',
                                      ),
                                    ),
                                    ...govs.map(
                                      (g) => DropdownMenuItem<int?>(
                                        value: g.id,
                                        child: Text(isArabic ? g.nameAr : g.nameEn),
                                      ),
                                    ),
                                  ],
                                  onChanged: (id) {
                                    setState(() {
                                      _selectedGov = id == null
                                          ? null
                                          : govs.where((g) => g.id == id).firstOrNull;
                                      _selectedCity = null;
                                      _selectedArea = null;
                                    });
                                    _scheduleCountRefresh();
                                  },
                                ),
                                if (_selectedGov != null &&
                                    _selectedGov!.cities.isNotEmpty) ...[
                                  const SizedBox(height: 10),
                                  DropdownButtonFormField<int?>(
                                    key: const Key('adv_city_dropdown'),
                                    initialValue: _selectedGov!.cities.any(
                                          (c) => c.id == _selectedCity?.id,
                                        )
                                        ? _selectedCity?.id
                                        : null,
                                    isExpanded: true,
                                    decoration: _inputDecoration(
                                      context,
                                      isArabic ? 'المدينة' : 'City',
                                    ),
                                    items: [
                                      DropdownMenuItem<int?>(
                                        value: null,
                                        child: Text(
                                          isArabic ? 'كل المدن' : 'All Cities',
                                        ),
                                      ),
                                      ..._selectedGov!.cities.map(
                                        (c) => DropdownMenuItem<int?>(
                                          value: c.id,
                                          child: Text(isArabic ? c.nameAr : c.nameEn),
                                        ),
                                      ),
                                    ],
                                    onChanged: (id) {
                                      setState(() {
                                        _selectedCity = id == null
                                            ? null
                                            : _selectedGov!.cities
                                                  .where((c) => c.id == id)
                                                  .firstOrNull;
                                        _selectedArea = null;
                                      });
                                      _scheduleCountRefresh();
                                    },
                                  ),
                                ],
                                if (areasAsync != null)
                                  areasAsync.when(
                                    loading: () => const Padding(
                                      padding: EdgeInsets.only(top: 8),
                                      child: LinearProgressIndicator(minHeight: 2),
                                    ),
                                    error: (_, _) => const SizedBox.shrink(),
                                    data: (areas) {
                                      if (areas.isEmpty) {
                                        return const SizedBox.shrink();
                                      }
                                      return Padding(
                                        padding: const EdgeInsets.only(top: 10),
                                        child: DropdownButtonFormField<String?>(
                                          key: const Key('adv_area_dropdown'),
                                          initialValue: areas.any(
                                                (a) => a.id == _selectedArea?.id,
                                              )
                                              ? _selectedArea?.id
                                              : null,
                                          isExpanded: true,
                                          decoration: _inputDecoration(
                                            context,
                                            isArabic ? 'المنطقة' : 'District / Area',
                                          ),
                                          items: [
                                            DropdownMenuItem<String?>(
                                              value: null,
                                              child: Text(
                                                isArabic ? 'كل المناطق' : 'All Areas',
                                              ),
                                            ),
                                            ...areas.map(
                                              (a) => DropdownMenuItem<String?>(
                                                value: a.id,
                                                child: Text(
                                                  isArabic ? a.nameAr : a.nameEn,
                                                ),
                                              ),
                                            ),
                                          ],
                                          onChanged: (id) {
                                            setState(() {
                                              _selectedArea = id == null
                                                  ? null
                                                  : areas
                                                        .where((a) => a.id == id)
                                                        .firstOrNull;
                                            });
                                            _scheduleCountRefresh();
                                          },
                                        ),
                                      );
                                    },
                                  ),
                              ],
                            );
                          },
                        ),
                        const SizedBox(height: 18),
                      ],

                      // 4. Price Range (RangeSlider + Min/Max inputs + validation)
                      if (widget.filterConfig.supportsPriceRange) ...[
                        _SectionTitle(
                          isArabic ? 'السعر (ج.م)' : 'Price Range (EGP)',
                        ),
                        RangeSlider(
                          key: const Key('adv_price_slider'),
                          values: priceRange,
                          min: 0,
                          max: _sliderMax,
                          divisions: 50,
                          activeColor: DealOneTokens.amberWarm,
                          inactiveColor: borderColor,
                          onChanged: (values) {
                            setState(() {
                              _minPriceCtrl.text = values.start <= 0
                                  ? ''
                                  : values.start.round().toString();
                              _maxPriceCtrl.text = values.end >= _sliderMax
                                  ? ''
                                  : values.end.round().toString();
                            });
                          },
                          onChangeEnd: (_) => _scheduleCountRefresh(),
                        ),
                        Row(
                          children: [
                            Expanded(
                              child: TextField(
                                key: const Key('adv_min_price_field'),
                                controller: _minPriceCtrl,
                                keyboardType: TextInputType.number,
                                decoration: _inputDecoration(
                                  context,
                                  isArabic ? 'من' : 'Min',
                                ),
                                onChanged: (_) {
                                  setState(() {});
                                  _scheduleCountRefresh();
                                },
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: TextField(
                                key: const Key('adv_max_price_field'),
                                controller: _maxPriceCtrl,
                                keyboardType: TextInputType.number,
                                decoration: _inputDecoration(
                                  context,
                                  isArabic ? 'إلى' : 'Max',
                                ),
                                onChanged: (_) {
                                  setState(() {});
                                  _scheduleCountRefresh();
                                },
                              ),
                            ),
                          ],
                        ),
                        if (_priceValidationError != null)
                          Padding(
                            padding: const EdgeInsets.only(top: 6),
                            child: Text(
                              _priceValidationError!,
                              key: const Key('adv_price_validation_error'),
                              style: const TextStyle(
                                color: Color(0xFFEF4444),
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        const SizedBox(height: 18),
                      ],

                      // 5. Area (m²)
                      _SectionTitle(isArabic ? 'المساحة (م²)' : 'Area (m²)'),
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              key: const Key('adv_min_area_field'),
                              controller: _minAreaCtrl,
                              keyboardType: TextInputType.number,
                              decoration: _inputDecoration(
                                context,
                                isArabic ? 'الحد الأدنى' : 'Min m²',
                              ),
                              onChanged: (_) {
                                setState(() {});
                                _scheduleCountRefresh();
                              },
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: TextField(
                              key: const Key('adv_max_area_field'),
                              controller: _maxAreaCtrl,
                              keyboardType: TextInputType.number,
                              decoration: _inputDecoration(
                                context,
                                isArabic ? 'الحد الأقصى' : 'Max m²',
                              ),
                              onChanged: (_) {
                                setState(() {});
                                _scheduleCountRefresh();
                              },
                            ),
                          ),
                        ],
                      ),
                      if (_areaValidationError != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Text(
                            _areaValidationError!,
                            key: const Key('adv_area_validation_error'),
                            style: const TextStyle(
                              color: Color(0xFFEF4444),
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      const SizedBox(height: 18),

                      // 6. Conditional Property Specs (Hidden for Lands)
                      if (!_isLandSelected) ...[
                        _SectionTitle(
                          isArabic ? 'عدد الغرف' : 'Bedrooms',
                          key: const Key('adv_rooms_section'),
                        ),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            for (final n in const [1, 2, 3, 4, 5])
                              _FilterPill(
                                key: Key('adv_rooms_$n'),
                                label: n == 5 ? '5+' : '$n',
                                selected: _rooms == n,
                                onTap: () {
                                  setState(() => _rooms = _rooms == n ? null : n);
                                  _scheduleCountRefresh();
                                },
                              ),
                          ],
                        ),
                        const SizedBox(height: 16),

                        _SectionTitle(
                          isArabic ? 'عدد الحمامات' : 'Bathrooms',
                          key: const Key('adv_baths_section'),
                        ),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            for (final n in const [1, 2, 3, 4])
                              _FilterPill(
                                key: Key('adv_baths_$n'),
                                label: n == 4 ? '4+' : '$n',
                                selected: _baths == n,
                                onTap: () {
                                  setState(() => _baths = _baths == n ? null : n);
                                  _scheduleCountRefresh();
                                },
                              ),
                          ],
                        ),
                        const SizedBox(height: 16),

                        _SectionTitle(
                          isArabic ? 'مستوى التشطيب' : 'Finishing Level',
                          key: const Key('adv_finishing_section'),
                        ),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: _finishingOptions(isArabic).map((opt) {
                            return _FilterPill(
                              label: opt,
                              selected: _finishing == opt,
                              onTap: () {
                                setState(
                                  () => _finishing = _finishing == opt ? null : opt,
                                );
                                _scheduleCountRefresh();
                              },
                            );
                          }).toList(),
                        ),
                        const SizedBox(height: 16),
                      ],

                      // Payment Method (only when supported in filterConfig)
                      if (paymentOptions.isNotEmpty) ...[
                        _SectionTitle(isArabic ? 'طريقة الدفع' : 'Payment Method'),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: paymentOptions.map((opt) {
                            return _FilterPill(
                              label: opt,
                              selected: _paymentMethod == opt,
                              onTap: () {
                                setState(
                                  () => _paymentMethod =
                                      _paymentMethod == opt ? null : opt,
                                );
                                _scheduleCountRefresh();
                              },
                            );
                          }).toList(),
                        ),
                        const SizedBox(height: 16),
                      ],

                      // 7. Amenities (only supported fields)
                      if (!_isLandSelected || amenityFields.isNotEmpty) ...[
                        _SectionTitle(isArabic ? 'الكماليات والمرافق' : 'Amenities'),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            if (!_isLandSelected)
                              _FilterPill(
                                key: const Key('adv_amenity_furnished'),
                                label: isArabic ? 'مفروش' : 'Furnished',
                                selected: _furnished,
                                onTap: () {
                                  setState(() => _furnished = !_furnished);
                                  _scheduleCountRefresh();
                                },
                              ),
                            for (final field in amenityFields)
                              _FilterPill(
                                key: Key('adv_amenity_${field.key}'),
                                label: field.localizedLabel(isArabic),
                                selected: _dynamicValues[field.key] == true,
                                onTap: () {
                                  setState(() {
                                    if (_dynamicValues[field.key] == true) {
                                      _dynamicValues.remove(field.key);
                                    } else {
                                      _dynamicValues[field.key] = true;
                                    }
                                  });
                                  _scheduleCountRefresh();
                                },
                              ),
                          ],
                        ),
                        const SizedBox(height: 16),
                      ],

                      // 8. Sort Options
                      if (widget.filterConfig.sortOptions.isNotEmpty) ...[
                        _SectionTitle(isArabic ? 'الترتيب حسب' : 'Sort By'),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: widget.filterConfig.sortOptions.map((opt) {
                            return _FilterPill(
                              label: opt.localizedLabel(isArabic),
                              selected: _sort == opt.value,
                              onTap: () {
                                setState(() => _sort = opt.value);
                                _scheduleCountRefresh();
                              },
                            );
                          }).toList(),
                        ),
                      ],
                    ],
                  ),
                ),

                // Sticky Bottom CTA Bar
                Container(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                  decoration: BoxDecoration(
                    color: surfaceBg,
                    border: Border(top: BorderSide(color: borderColor)),
                  ),
                  child: Row(
                    children: [
                      OutlinedButton(
                        key: const Key('advanced_search_sticky_reset_btn'),
                        onPressed: _resetAll,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: textPrimary,
                          side: BorderSide(color: borderColor),
                          minimumSize: const Size(0, 48),
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: Text(
                          isArabic ? 'مسح' : 'Reset',
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: SizedBox(
                          height: 48,
                          child: ElevatedButton(
                            key: const Key('advanced_search_apply_btn'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: DealOneDesignColors.navy,
                              foregroundColor: Colors.white,
                              disabledBackgroundColor: Colors.grey.shade600,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            onPressed: _hasValidationError ? null : _apply,
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                if (_isCounting) ...[
                                  const SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      valueColor: AlwaysStoppedAnimation(
                                        Colors.white,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                ],
                                Flexible(
                                  child: Text(
                                    ctaText,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 14.5,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  InputDecoration _inputDecoration(BuildContext context, String label) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return InputDecoration(
      labelText: label,
      filled: true,
      fillColor: isDark ? AppColors.darkSurface : Colors.white,
      isDense: true,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(
          color: isDark ? AppColors.darkBorder : Colors.black12,
        ),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(
          color: isDark ? AppColors.darkBorder : Colors.black12,
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String title;

  const _SectionTitle(this.title, {super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        title,
        style: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w800,
          color: isDark ? AppColors.darkTextPrimary : DealOneDesignColors.navy,
        ),
      ),
    );
  }
}

class _FilterPill extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _FilterPill({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Material(
      color: selected
          ? (isDark ? const Color(0xFF2B4268) : DealOneDesignColors.navy)
          : (isDark ? AppColors.darkSurface : Colors.white),
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: selected
                  ? (isDark
                        ? const Color(0xFF4B6FA8)
                        : DealOneDesignColors.navy)
                  : (isDark
                        ? AppColors.darkBorder
                        : Colors.black.withValues(alpha: 0.1)),
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
              color: selected
                  ? Colors.white
                  : (isDark
                        ? AppColors.darkTextSecondary
                        : DealOneDesignColors.navy),
            ),
          ),
        ),
      ),
    );
  }
}
