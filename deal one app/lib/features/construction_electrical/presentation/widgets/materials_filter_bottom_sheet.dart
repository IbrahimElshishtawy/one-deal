import 'package:material_ui/material_ui.dart';

import 'package:market_space/features/construction_electrical/domain/entities/materials_home_entities.dart';
import 'package:market_space/features/construction_electrical/presentation/theme/materials_dark_tokens.dart';

/// Section Filter Bottom Sheet for Building Materials & Infrastructure.
///
/// Supports: Category, Price Range, Unit Type (`طن / شكارة / ألف / متر`),
/// Immediate Delivery (`توريد فوري`), Verified Suppliers only, and Sort order.
Future<MaterialsFilterState?> showMaterialsFilterBottomSheet(
  BuildContext context, {
  required MaterialsFilterState currentFilters,
  required List<MaterialCategory> categories,
}) {
  return showModalBottomSheet<MaterialsFilterState>(
    context: context,
    isScrollControlled: true,
    backgroundColor: MaterialsDarkTokens.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
    ),
    builder: (ctx) => _MaterialsFilterSheetBody(
      initialFilters: currentFilters,
      categories: categories,
    ),
  );
}

class _MaterialsFilterSheetBody extends StatefulWidget {
  final MaterialsFilterState initialFilters;
  final List<MaterialCategory> categories;

  const _MaterialsFilterSheetBody({
    required this.initialFilters,
    required this.categories,
  });

  @override
  State<_MaterialsFilterSheetBody> createState() =>
      _MaterialsFilterSheetBodyState();
}

class _MaterialsFilterSheetBodyState extends State<_MaterialsFilterSheetBody> {
  late MaterialsFilterState _draft;
  late final TextEditingController _minPriceCtrl;
  late final TextEditingController _maxPriceCtrl;

  static const List<String> _unitTypes = ['طن', 'شكارة', 'ألف', 'متر'];
  static const List<({String value, String label})> _sortOptions = [
    (value: 'popular', label: 'الأكثر طلباً'),
    (value: 'newest', label: 'الأحدث'),
    (value: 'price_asc', label: 'الأقل سعراً'),
    (value: 'price_desc', label: 'الأعلى سعراً'),
  ];

  @override
  void initState() {
    super.initState();
    _draft = widget.initialFilters;
    _minPriceCtrl = TextEditingController(
      text: _draft.minPrice?.toStringAsFixed(0) ?? '',
    );
    _maxPriceCtrl = TextEditingController(
      text: _draft.maxPrice?.toStringAsFixed(0) ?? '',
    );
  }

  @override
  void dispose() {
    _minPriceCtrl.dispose();
    _maxPriceCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(16, 12, 16, 16 + bottomInset),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: MaterialsDarkTokens.border,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'تصفية مواد البناء والتأسيس',
                    style: TextStyle(
                      color: MaterialsDarkTokens.textPrimary,
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: () {
                    setState(() {
                      _draft = const MaterialsFilterState();
                      _minPriceCtrl.clear();
                      _maxPriceCtrl.clear();
                    });
                  },
                  style: TextButton.styleFrom(
                    foregroundColor: MaterialsDarkTokens.amber,
                  ),
                  child: const Text(
                    'إعادة تعيين',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Category chips
            if (widget.categories.isNotEmpty) ...[
              const _SheetSectionLabel('القسم'),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: widget.categories.map((cat) {
                  final selected = _draft.categorySlug == cat.slug;
                  return ChoiceChip(
                    label: Text(cat.nameAr),
                    selected: selected,
                    onSelected: (_) {
                      setState(() {
                        _draft = selected
                            ? _draft.copyWith(clearCategory: true)
                            : _draft.copyWith(categorySlug: cat.slug);
                      });
                    },
                    selectedColor: MaterialsDarkTokens.amber,
                    backgroundColor: MaterialsDarkTokens.surfaceElevated,
                    labelStyle: TextStyle(
                      color: selected
                          ? const Color(0xFF111317)
                          : MaterialsDarkTokens.textSecondary,
                      fontWeight: FontWeight.w700,
                      fontSize: 12,
                    ),
                    side: BorderSide(
                      color: selected
                          ? MaterialsDarkTokens.amber
                          : MaterialsDarkTokens.border,
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 16),
            ],

            // Unit Type chips
            const _SheetSectionLabel('وحدة القياس'),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _unitTypes.map((unit) {
                final selected = _draft.unitType == unit;
                return ChoiceChip(
                  label: Text(unit),
                  selected: selected,
                  onSelected: (_) {
                    setState(() {
                      _draft = selected
                          ? _draft.copyWith(clearUnitType: true)
                          : _draft.copyWith(unitType: unit);
                    });
                  },
                  selectedColor: MaterialsDarkTokens.amber,
                  backgroundColor: MaterialsDarkTokens.surfaceElevated,
                  labelStyle: TextStyle(
                    color: selected
                        ? const Color(0xFF111317)
                        : MaterialsDarkTokens.textSecondary,
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                  ),
                  side: BorderSide(
                    color: selected
                        ? MaterialsDarkTokens.amber
                        : MaterialsDarkTokens.border,
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 16),

            // Price Range
            const _SheetSectionLabel('نطاق السعر (ج.م)'),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: _PriceField(
                    controller: _minPriceCtrl,
                    hint: 'من',
                    onChanged: (v) {
                      final parsed = double.tryParse(v.trim());
                      _draft = parsed == null
                          ? _draft.copyWith(clearMinPrice: true)
                          : _draft.copyWith(minPrice: parsed);
                    },
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _PriceField(
                    controller: _maxPriceCtrl,
                    hint: 'إلى',
                    onChanged: (v) {
                      final parsed = double.tryParse(v.trim());
                      _draft = parsed == null
                          ? _draft.copyWith(clearMaxPrice: true)
                          : _draft.copyWith(maxPrice: parsed);
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),

            // Toggles: Immediate Delivery & Verified Suppliers
            SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              activeThumbColor: MaterialsDarkTokens.amber,
              title: const Text(
                'توريد فوري للموقع',
                style: TextStyle(
                  color: MaterialsDarkTokens.textPrimary,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
              value: _draft.immediateDeliveryOnly,
              onChanged: (v) =>
                  setState(() => _draft = _draft.copyWith(immediateDeliveryOnly: v)),
            ),
            SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              activeThumbColor: MaterialsDarkTokens.amber,
              title: const Text(
                'موردون ومخازن موثقة فقط',
                style: TextStyle(
                  color: MaterialsDarkTokens.textPrimary,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
              value: _draft.verifiedSuppliersOnly,
              onChanged: (v) =>
                  setState(() => _draft = _draft.copyWith(verifiedSuppliersOnly: v)),
            ),
            const SizedBox(height: 10),

            // Sort order
            const _SheetSectionLabel('ترتيب حسب'),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _sortOptions.map((opt) {
                final selected = _draft.sortBy == opt.value;
                return ChoiceChip(
                  label: Text(opt.label),
                  selected: selected,
                  onSelected: (_) =>
                      setState(() => _draft = _draft.copyWith(sortBy: opt.value)),
                  selectedColor: MaterialsDarkTokens.amber,
                  backgroundColor: MaterialsDarkTokens.surfaceElevated,
                  labelStyle: TextStyle(
                    color: selected
                        ? const Color(0xFF111317)
                        : MaterialsDarkTokens.textSecondary,
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                  ),
                  side: BorderSide(
                    color: selected
                        ? MaterialsDarkTokens.amber
                        : MaterialsDarkTokens.border,
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 20),

            // Apply CTA
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                onPressed: () => Navigator.of(context).pop(_draft),
                style: ElevatedButton.styleFrom(
                  backgroundColor: MaterialsDarkTokens.amber,
                  foregroundColor: const Color(0xFF111317),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: const Text(
                  'تطبيق الفلاتر',
                  style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SheetSectionLabel extends StatelessWidget {
  final String text;

  const _SheetSectionLabel(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        color: MaterialsDarkTokens.textSecondary,
        fontSize: 12.5,
        fontWeight: FontWeight.w700,
      ),
    );
  }
}

class _PriceField extends StatelessWidget {
  final TextEditingController controller;
  final String hint;
  final ValueChanged<String> onChanged;

  const _PriceField({
    required this.controller,
    required this.hint,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      keyboardType: TextInputType.number,
      onChanged: onChanged,
      style: const TextStyle(
        color: MaterialsDarkTokens.textPrimary,
        fontSize: 13.5,
        fontFeatures: [FontFeature.tabularFigures()],
      ),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: const TextStyle(
          color: MaterialsDarkTokens.textMuted,
          fontSize: 12.5,
        ),
        filled: true,
        fillColor: MaterialsDarkTokens.surfaceElevated,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 11,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: MaterialsDarkTokens.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: MaterialsDarkTokens.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: MaterialsDarkTokens.amber),
        ),
      ),
    );
  }
}
