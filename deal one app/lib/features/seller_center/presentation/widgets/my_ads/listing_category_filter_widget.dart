import 'package:material_ui/material_ui.dart';
import 'package:market_space/core/design_system/deal_one_design_tokens.dart';

class ListingFilterCategoryOption {
  final String slug;
  final String nameAr;
  final String nameEn;

  const ListingFilterCategoryOption({
    required this.slug,
    required this.nameAr,
    required this.nameEn,
  });

  String label({required bool isArabic}) => isArabic ? nameAr : nameEn;
}

class ListingAdvancedFilterValues {
  final String? categorySlug;
  final String? categoryLabel;
  final double? minPrice;
  final double? maxPrice;
  final DateTime? createdFrom;
  final DateTime? createdTo;
  final DateTime? expiresBefore;

  const ListingAdvancedFilterValues({
    this.categorySlug,
    this.categoryLabel,
    this.minPrice,
    this.maxPrice,
    this.createdFrom,
    this.createdTo,
    this.expiresBefore,
  });
}

/// Filter button + modal sheet for Category, Price Range, Creation Date, and Expiration Date.
class ListingCategoryFilterWidget extends StatelessWidget {
  final String? selectedCategorySlug;
  final String? selectedCategoryLabel;
  final double? minPrice;
  final double? maxPrice;
  final DateTime? createdFrom;
  final DateTime? createdTo;
  final DateTime? expiresBefore;
  final int activeCount;
  final List<ListingFilterCategoryOption> categories;
  final ValueChanged<ListingAdvancedFilterValues> onApply;
  final VoidCallback onReset;

  const ListingCategoryFilterWidget({
    super.key,
    this.selectedCategorySlug,
    this.selectedCategoryLabel,
    this.minPrice,
    this.maxPrice,
    this.createdFrom,
    this.createdTo,
    this.expiresBefore,
    this.activeCount = 0,
    this.categories = const [],
    required this.onApply,
    required this.onReset,
  });

  Future<void> _openFilterSheet(BuildContext context) async {
    final result = await showModalBottomSheet<ListingAdvancedFilterValues>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: DealOneTokens.cardSurfaceOf(context),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => _AdvancedFiltersSheet(
        selectedCategorySlug: selectedCategorySlug,
        minPrice: minPrice,
        maxPrice: maxPrice,
        createdFrom: createdFrom,
        createdTo: createdTo,
        expiresBefore: expiresBefore,
        categories: categories,
      ),
    );
    if (result != null) {
      onApply(result);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final hasActive = activeCount > 0;

    return InkWell(
      onTap: () => _openFilterSheet(context),
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
        decoration: BoxDecoration(
          color: hasActive
              ? DealOneTokens.navy.withValues(alpha: 0.10)
              : DealOneTokens.cardSurfaceOf(context),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: hasActive
                ? DealOneTokens.navy
                : DealOneTokens.cardBorderOf(context),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.tune_rounded,
              size: 18,
              color: hasActive
                  ? DealOneTokens.navy
                  : DealOneTokens.textPrimaryOf(context),
            ),
            const SizedBox(width: 4),
            Text(
              hasActive
                  ? '${isArabic ? 'تصفية' : 'Filters'} ($activeCount)'
                  : (isArabic ? 'تصفية' : 'Filters'),
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: hasActive
                    ? DealOneTokens.navy
                    : DealOneTokens.textPrimaryOf(context),
              ),
            ),
            if (hasActive) ...[
              const SizedBox(width: 4),
              GestureDetector(
                onTap: onReset,
                child: const Icon(
                  Icons.close_rounded,
                  size: 15,
                  color: DealOneTokens.navy,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _AdvancedFiltersSheet extends StatefulWidget {
  final String? selectedCategorySlug;
  final double? minPrice;
  final double? maxPrice;
  final DateTime? createdFrom;
  final DateTime? createdTo;
  final DateTime? expiresBefore;
  final List<ListingFilterCategoryOption> categories;

  const _AdvancedFiltersSheet({
    this.selectedCategorySlug,
    this.minPrice,
    this.maxPrice,
    this.createdFrom,
    this.createdTo,
    this.expiresBefore,
    required this.categories,
  });

  @override
  State<_AdvancedFiltersSheet> createState() => _AdvancedFiltersSheetState();
}

class _AdvancedFiltersSheetState extends State<_AdvancedFiltersSheet> {
  String? _categorySlug;
  late final TextEditingController _minPriceCtrl;
  late final TextEditingController _maxPriceCtrl;
  DateTime? _createdFrom;
  DateTime? _createdTo;
  DateTime? _expiresBefore;

  static const _defaultCategories = [
    ListingFilterCategoryOption(
      slug: 'real-estate',
      nameAr: 'العقارات',
      nameEn: 'Real Estate',
    ),
    ListingFilterCategoryOption(
      slug: 'vehicles',
      nameAr: 'السيارات',
      nameEn: 'Vehicles',
    ),
    ListingFilterCategoryOption(
      slug: 'furniture',
      nameAr: 'الأثاث والديكور',
      nameEn: 'Furniture & Decor',
    ),
    ListingFilterCategoryOption(
      slug: 'appliances',
      nameAr: 'الأجهزة المنزلية',
      nameEn: 'Appliances',
    ),
    ListingFilterCategoryOption(
      slug: 'services',
      nameAr: 'الخدمات',
      nameEn: 'Services',
    ),
    ListingFilterCategoryOption(
      slug: 'electronics',
      nameAr: 'الإلكترونيات',
      nameEn: 'Electronics',
    ),
  ];

  @override
  void initState() {
    super.initState();
    _categorySlug = widget.selectedCategorySlug;
    _minPriceCtrl = TextEditingController(
      text: widget.minPrice != null ? widget.minPrice!.toStringAsFixed(0) : '',
    );
    _maxPriceCtrl = TextEditingController(
      text: widget.maxPrice != null ? widget.maxPrice!.toStringAsFixed(0) : '',
    );
    _createdFrom = widget.createdFrom;
    _createdTo = widget.createdTo;
    _expiresBefore = widget.expiresBefore;
  }

  @override
  void dispose() {
    _minPriceCtrl.dispose();
    _maxPriceCtrl.dispose();
    super.dispose();
  }

  String _fmtDate(DateTime? dt, {required bool isArabic}) {
    if (dt == null) return isArabic ? 'اختر تاريخاً' : 'Select date';
    return '${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}';
  }

  Future<void> _pickDate({
    required DateTime? initial,
    required ValueChanged<DateTime> onPicked,
  }) async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: initial ?? now,
      firstDate: DateTime(now.year - 3),
      lastDate: DateTime(now.year + 2),
    );
    if (picked != null) {
      setState(() => onPicked(picked));
    }
  }

  @override
  Widget build(BuildContext context) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final options =
        widget.categories.isNotEmpty ? widget.categories : _defaultCategories;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(16, 16, 16, 16 + bottomInset),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  isArabic ? 'تصفية المنشورات' : 'Filter Listings',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const Spacer(),
                TextButton(
                  onPressed: () {
                    Navigator.of(context).pop(
                      const ListingAdvancedFilterValues(),
                    );
                  },
                  child: Text(isArabic ? 'إعادة ضبط' : 'Reset'),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              isArabic ? 'القسم' : 'Category',
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                ChoiceChip(
                  selected: _categorySlug == null || _categorySlug!.isEmpty,
                  onSelected: (_) => setState(() => _categorySlug = null),
                  label: Text(isArabic ? 'كل الأقسام' : 'All Categories'),
                ),
                ...options.map(
                  (c) => ChoiceChip(
                    selected: _categorySlug == c.slug,
                    onSelected: (_) => setState(() => _categorySlug = c.slug),
                    label: Text(c.label(isArabic: isArabic)),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Text(
              isArabic ? 'نطاق السعر' : 'Price Range',
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _minPriceCtrl,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: isArabic ? 'من سعر' : 'Min Price',
                      isDense: true,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    controller: _maxPriceCtrl,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: isArabic ? 'إلى سعر' : 'Max Price',
                      isDense: true,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Text(
              isArabic ? 'تاريخ الإنشاء والانتهاء' : 'Creation & Expiration Dates',
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _pickDate(
                      initial: _createdFrom,
                      onPicked: (d) => _createdFrom = d,
                    ),
                    icon: const Icon(Icons.calendar_today_outlined, size: 15),
                    label: Text(
                      '${isArabic ? 'من: ' : 'From: '}${_fmtDate(_createdFrom, isArabic: isArabic)}',
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 11.5),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _pickDate(
                      initial: _createdTo,
                      onPicked: (d) => _createdTo = d,
                    ),
                    icon: const Icon(Icons.calendar_today_outlined, size: 15),
                    label: Text(
                      '${isArabic ? 'إلى: ' : 'To: '}${_fmtDate(_createdTo, isArabic: isArabic)}',
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 11.5),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () => _pickDate(
                  initial: _expiresBefore,
                  onPicked: (d) => _expiresBefore = d,
                ),
                icon: const Icon(Icons.event_busy_outlined, size: 16),
                label: Text(
                  '${isArabic ? 'ينتهي قبل: ' : 'Expires before: '}${_fmtDate(_expiresBefore, isArabic: isArabic)}',
                  style: const TextStyle(fontSize: 12),
                ),
              ),
            ),
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: DealOneTokens.navy,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 13),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: () {
                  final selectedOpt = options
                      .where((c) => c.slug == _categorySlug)
                      .firstOrNull;
                  Navigator.of(context).pop(
                    ListingAdvancedFilterValues(
                      categorySlug: _categorySlug,
                      categoryLabel: selectedOpt?.label(isArabic: isArabic),
                      minPrice: double.tryParse(_minPriceCtrl.text.trim()),
                      maxPrice: double.tryParse(_maxPriceCtrl.text.trim()),
                      createdFrom: _createdFrom,
                      createdTo: _createdTo,
                      expiresBefore: _expiresBefore,
                    ),
                  );
                },
                child: Text(
                  isArabic ? 'تطبيق الفلاتر' : 'Apply Filters',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
