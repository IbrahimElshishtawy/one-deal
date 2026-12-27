import 'package:material_ui/material_ui.dart';

import 'package:market_space/features/fashion_accessories/domain/entities/fashion_home_entities.dart';
import 'package:market_space/features/fashion_accessories/presentation/theme/fashion_dark_tokens.dart';

/// Fashion Filter Bottom Sheet:
/// Category, Brand, Size (`S/M/L/XL/EU`), Color swatches, Price Range,
/// Free Shipping (`شحن مجاني`), Discounted only, and Sort order.
Future<FashionFilterState?> showFashionFilterBottomSheet(
  BuildContext context, {
  required FashionFilterState currentFilters,
  required List<FashionCategory> categories,
  required List<VerifiedFashionBrand> brands,
}) {
  return showModalBottomSheet<FashionFilterState>(
    context: context,
    isScrollControlled: true,
    backgroundColor: FashionDarkTokens.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
    ),
    builder: (ctx) => _FashionFilterSheetBody(
      initialFilters: currentFilters,
      categories: categories,
      brands: brands,
    ),
  );
}

class _FashionFilterSheetBody extends StatefulWidget {
  final FashionFilterState initialFilters;
  final List<FashionCategory> categories;
  final List<VerifiedFashionBrand> brands;

  const _FashionFilterSheetBody({
    required this.initialFilters,
    required this.categories,
    required this.brands,
  });

  @override
  State<_FashionFilterSheetBody> createState() =>
      _FashionFilterSheetBodyState();
}

class _FashionFilterSheetBodyState extends State<_FashionFilterSheetBody> {
  late FashionFilterState _draft;
  late final TextEditingController _minPriceCtrl;
  late final TextEditingController _maxPriceCtrl;

  static const List<String> _sizes = ['S', 'M', 'L', 'XL', 'XXL', 'EU 42', 'EU 43'];
  static const List<({String name, Color color})> _colorSwatches = [
    (name: 'أسود', color: Color(0xFF111111)),
    (name: 'أبيض', color: Color(0xFFF5F5F5)),
    (name: 'كحلي', color: Color(0xFF1E3A8A)),
    (name: 'رمادي', color: Color(0xFF6B7280)),
    (name: 'بيج', color: Color(0xFFD6B98C)),
    (name: 'أحمر', color: Color(0xFFDC2626)),
  ];
  static const List<({String value, String label})> _sortOptions = [
    (value: 'popular', label: 'الأكثر مبيعاً'),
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
                  color: FashionDarkTokens.border,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'تصفية الأزياء والإكسسوارات',
                    style: TextStyle(
                      color: FashionDarkTokens.textPrimary,
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: () {
                    setState(() {
                      _draft = const FashionFilterState();
                      _minPriceCtrl.clear();
                      _maxPriceCtrl.clear();
                    });
                  },
                  style: TextButton.styleFrom(
                    foregroundColor: FashionDarkTokens.amber,
                  ),
                  child: const Text(
                    'إعادة تعيين',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            if (widget.categories.isNotEmpty) ...[
              const _Label('القسم'),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: widget.categories.map((cat) {
                  final selected = _draft.categorySlug == cat.slug;
                  return _Chip(
                    label: cat.nameAr,
                    selected: selected,
                    onTap: () => setState(() {
                      _draft = selected
                          ? _draft.copyWith(clearCategory: true)
                          : _draft.copyWith(categorySlug: cat.slug);
                    }),
                  );
                }).toList(),
              ),
              const SizedBox(height: 14),
            ],

            if (widget.brands.isNotEmpty) ...[
              const _Label('الماركة / المتجر'),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: widget.brands.map((b) {
                  final selected = _draft.brandSlug == b.slug;
                  return _Chip(
                    label: b.name,
                    selected: selected,
                    onTap: () => setState(() {
                      _draft = selected
                          ? _draft.copyWith(clearBrand: true)
                          : _draft.copyWith(brandSlug: b.slug);
                    }),
                  );
                }).toList(),
              ),
              const SizedBox(height: 14),
            ],

            const _Label('المقاس'),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _sizes.map((s) {
                final selected = _draft.size == s;
                return _Chip(
                  label: s,
                  selected: selected,
                  onTap: () => setState(() {
                    _draft = selected
                        ? _draft.copyWith(clearSize: true)
                        : _draft.copyWith(size: s);
                  }),
                );
              }).toList(),
            ),
            const SizedBox(height: 14),

            const _Label('اللون'),
            const SizedBox(height: 8),
            Wrap(
              spacing: 10,
              runSpacing: 8,
              children: _colorSwatches.map((swatch) {
                final selected = _draft.color == swatch.name;
                return InkWell(
                  onTap: () => setState(() {
                    _draft = selected
                        ? _draft.copyWith(clearColor: true)
                        : _draft.copyWith(color: swatch.name);
                  }),
                  borderRadius: BorderRadius.circular(20),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: FashionDarkTokens.surfaceElevated,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: selected
                            ? FashionDarkTokens.amber
                            : FashionDarkTokens.border,
                        width: selected ? 1.5 : 1,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 14,
                          height: 14,
                          decoration: BoxDecoration(
                            color: swatch.color,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.3),
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          swatch.name,
                          style: TextStyle(
                            color: selected
                                ? FashionDarkTokens.amber
                                : FashionDarkTokens.textSecondary,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 14),

            const _Label('نطاق السعر (ج.م)'),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: _PriceField(
                    controller: _minPriceCtrl,
                    hint: 'من',
                    onChanged: (v) {
                      final p = double.tryParse(v.trim());
                      _draft = p == null
                          ? _draft.copyWith(clearMinPrice: true)
                          : _draft.copyWith(minPrice: p);
                    },
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _PriceField(
                    controller: _maxPriceCtrl,
                    hint: 'إلى',
                    onChanged: (v) {
                      final p = double.tryParse(v.trim());
                      _draft = p == null
                          ? _draft.copyWith(clearMaxPrice: true)
                          : _draft.copyWith(maxPrice: p);
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),

            SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              activeThumbColor: FashionDarkTokens.amber,
              title: const Text(
                'شحن مجاني فقط',
                style: TextStyle(
                  color: FashionDarkTokens.textPrimary,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
              value: _draft.freeShippingOnly,
              onChanged: (v) =>
                  setState(() => _draft = _draft.copyWith(freeShippingOnly: v)),
            ),
            SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              activeThumbColor: FashionDarkTokens.amber,
              title: const Text(
                'عروض وخصومات فقط',
                style: TextStyle(
                  color: FashionDarkTokens.textPrimary,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
              value: _draft.discountedOnly,
              onChanged: (v) =>
                  setState(() => _draft = _draft.copyWith(discountedOnly: v)),
            ),
            const SizedBox(height: 10),

            const _Label('ترتيب حسب'),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _sortOptions.map((opt) {
                return _Chip(
                  label: opt.label,
                  selected: _draft.sortBy == opt.value,
                  onTap: () =>
                      setState(() => _draft = _draft.copyWith(sortBy: opt.value)),
                );
              }).toList(),
            ),
            const SizedBox(height: 18),

            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                onPressed: () => Navigator.of(context).pop(_draft),
                style: ElevatedButton.styleFrom(
                  backgroundColor: FashionDarkTokens.amber,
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

class _Label extends StatelessWidget {
  final String text;
  const _Label(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        color: FashionDarkTokens.textSecondary,
        fontSize: 12.5,
        fontWeight: FontWeight.w700,
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _Chip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onTap(),
      selectedColor: FashionDarkTokens.amber,
      backgroundColor: FashionDarkTokens.surfaceElevated,
      labelStyle: TextStyle(
        color: selected
            ? const Color(0xFF111317)
            : FashionDarkTokens.textSecondary,
        fontWeight: FontWeight.w700,
        fontSize: 12,
      ),
      side: BorderSide(
        color: selected ? FashionDarkTokens.amber : FashionDarkTokens.border,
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
        color: FashionDarkTokens.textPrimary,
        fontSize: 13.5,
        fontFeatures: [FontFeature.tabularFigures()],
      ),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: const TextStyle(
          color: FashionDarkTokens.textMuted,
          fontSize: 12.5,
        ),
        filled: true,
        fillColor: FashionDarkTokens.surfaceElevated,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 11,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: FashionDarkTokens.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: FashionDarkTokens.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: FashionDarkTokens.amber),
        ),
      ),
    );
  }
}
