import 'package:material_ui/material_ui.dart';
import 'package:market_space/core/design_system/deal_one_design_tokens.dart';
import 'package:market_space/features/live_viewings/domain/models/property_viewing_models.dart';

class ViewingFilterWidget extends StatefulWidget {
  final ViewingFilterState initialFilter;
  final bool isArabic;
  final ValueChanged<ViewingFilterState> onApply;
  final VoidCallback onReset;

  const ViewingFilterWidget({
    super.key,
    required this.initialFilter,
    required this.isArabic,
    required this.onApply,
    required this.onReset,
  });

  static Future<void> showModal(
    BuildContext context, {
    required ViewingFilterState initialFilter,
    required bool isArabic,
    required ValueChanged<ViewingFilterState> onApply,
    required VoidCallback onReset,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: DealOneTokens.cardSurfaceOf(context),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (_) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom,
        ),
        child: ViewingFilterWidget(
          initialFilter: initialFilter,
          isArabic: isArabic,
          onApply: onApply,
          onReset: onReset,
        ),
      ),
    );
  }

  @override
  State<ViewingFilterWidget> createState() => _ViewingFilterWidgetState();
}

class _ViewingFilterWidgetState extends State<ViewingFilterWidget> {
  late final TextEditingController _areaCtrl;
  late final TextEditingController _propertyTypeCtrl;
  late final TextEditingController _minPriceCtrl;
  late final TextEditingController _maxPriceCtrl;
  PropertyViewingType? _viewingType;
  String? _dateFrom;
  String? _dateTo;
  late String _sort;

  @override
  void initState() {
    super.initState();
    final f = widget.initialFilter;
    _areaCtrl = TextEditingController(text: f.area ?? '');
    _propertyTypeCtrl = TextEditingController(text: f.propertyType ?? '');
    _minPriceCtrl =
        TextEditingController(text: f.minPrice?.toStringAsFixed(0) ?? '');
    _maxPriceCtrl =
        TextEditingController(text: f.maxPrice?.toStringAsFixed(0) ?? '');
    _viewingType = f.viewingType;
    _dateFrom = f.dateFrom;
    _dateTo = f.dateTo;
    _sort = f.sort;
  }

  @override
  void dispose() {
    _areaCtrl.dispose();
    _propertyTypeCtrl.dispose();
    _minPriceCtrl.dispose();
    _maxPriceCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDate({required bool isFrom}) async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: now,
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 2),
    );
    if (picked == null) return;
    final formatted =
        '${picked.year.toString().padLeft(4, '0')}-${picked.month.toString().padLeft(2, '0')}-${picked.day.toString().padLeft(2, '0')}';
    setState(() {
      if (isFrom) {
        _dateFrom = formatted;
      } else {
        _dateTo = formatted;
      }
    });
  }

  void _apply() {
    final minP = double.tryParse(_minPriceCtrl.text.trim());
    final maxP = double.tryParse(_maxPriceCtrl.text.trim());
    widget.onApply(
      ViewingFilterState(
        searchQuery: widget.initialFilter.searchQuery,
        timeframe: widget.initialFilter.timeframe,
        propertyId: widget.initialFilter.propertyId,
        viewingType: _viewingType,
        area: _areaCtrl.text.trim().isEmpty ? null : _areaCtrl.text.trim(),
        propertyType: _propertyTypeCtrl.text.trim().isEmpty
            ? null
            : _propertyTypeCtrl.text.trim(),
        minPrice: minP,
        maxPrice: maxP,
        dateFrom: _dateFrom,
        dateTo: _dateTo,
        sort: _sort,
      ),
    );
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final isAr = widget.isArabic;
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 42,
                height: 4,
                decoration: BoxDecoration(
                  color: DealOneTokens.cardBorderOf(context),
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  isAr ? 'تصفية المعاينات' : 'Filter Viewings',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: DealOneTokens.textPrimaryOf(context),
                  ),
                ),
                TextButton(
                  onPressed: () {
                    widget.onReset();
                    Navigator.of(context).pop();
                  },
                  child: Text(isAr ? 'إعادة ضبط' : 'Reset'),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              isAr ? 'نوع المعاينة' : 'Viewing Type',
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                ChoiceChip(
                  label: Text(isAr ? 'الكل' : 'All'),
                  selected: _viewingType == null,
                  onSelected: (_) => setState(() => _viewingType = null),
                ),
                ...PropertyViewingType.values.map(
                  (type) => ChoiceChip(
                    label: Text(type.label(isArabic: isAr)),
                    selected: _viewingType == type,
                    onSelected: (_) => setState(() => _viewingType = type),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _areaCtrl,
              decoration: InputDecoration(
                labelText: isAr ? 'المنطقة / المدينة' : 'Area / City',
                prefixIcon: const Icon(Icons.location_city_rounded, size: 18),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _propertyTypeCtrl,
              decoration: InputDecoration(
                labelText: isAr
                    ? 'نوع العقار (شقة، فيلا، sale، rent)'
                    : 'Property Type (apartments, villa, sale, rent)',
                prefixIcon: const Icon(Icons.home_work_outlined, size: 18),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _minPriceCtrl,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: isAr ? 'أقل سعر' : 'Min Price',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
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
                      labelText: isAr ? 'أعلى سعر' : 'Max Price',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _pickDate(isFrom: true),
                    icon: const Icon(Icons.date_range_rounded, size: 16),
                    label: Text(
                      _dateFrom ?? (isAr ? 'من تاريخ' : 'From Date'),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _pickDate(isFrom: false),
                    icon: const Icon(Icons.date_range_rounded, size: 16),
                    label: Text(
                      _dateTo ?? (isAr ? 'إلى تاريخ' : 'To Date'),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _apply,
                style: ElevatedButton.styleFrom(
                  backgroundColor: DealOneTokens.navy,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: Text(
                  isAr ? 'تطبيق الفلاتر' : 'Apply Filters',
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
