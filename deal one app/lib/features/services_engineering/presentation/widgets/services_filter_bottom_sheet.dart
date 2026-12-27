import 'package:material_ui/material_ui.dart';

import 'package:market_space/features/services_engineering/domain/entities/services_home_entities.dart';
import 'package:market_space/features/services_engineering/presentation/theme/services_dark_tokens.dart';

/// Services Filter Bottom Sheet:
/// Category, Price Range, Warranty included (`بضمان`), Immediate Visit (`زيارة فورية`),
/// Minimum Rating, Verified Technicians only, and Sort order.
Future<ServicesFilterState?> showServicesFilterBottomSheet(
  BuildContext context, {
  required ServicesFilterState currentFilters,
  required List<ServiceCategory> categories,
}) {
  return showModalBottomSheet<ServicesFilterState>(
    context: context,
    isScrollControlled: true,
    backgroundColor: ServicesDarkTokens.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
    ),
    builder: (ctx) => _ServicesFilterSheetBody(
      initialFilters: currentFilters,
      categories: categories,
    ),
  );
}

class _ServicesFilterSheetBody extends StatefulWidget {
  final ServicesFilterState initialFilters;
  final List<ServiceCategory> categories;

  const _ServicesFilterSheetBody({
    required this.initialFilters,
    required this.categories,
  });

  @override
  State<_ServicesFilterSheetBody> createState() =>
      _ServicesFilterSheetBodyState();
}

class _ServicesFilterSheetBodyState extends State<_ServicesFilterSheetBody> {
  late ServicesFilterState _draft;
  late final TextEditingController _minPriceCtrl;
  late final TextEditingController _maxPriceCtrl;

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
                  color: ServicesDarkTokens.border,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'تصفية الخدمات والصيانة',
                    style: TextStyle(
                      color: ServicesDarkTokens.textPrimary,
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: () {
                    setState(() {
                      _draft = const ServicesFilterState();
                      _minPriceCtrl.clear();
                      _maxPriceCtrl.clear();
                    });
                  },
                  style: TextButton.styleFrom(
                    foregroundColor: ServicesDarkTokens.amber,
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
            const SizedBox(height: 14),

            const _Label('الحد الأدنى للتقييم'),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: [4.5, 4.8].map((r) {
                final selected = _draft.minRating == r;
                return _Chip(
                  label: '★ $r فأعلى',
                  selected: selected,
                  onTap: () => setState(() {
                    _draft = selected
                        ? _draft.copyWith(clearMinRating: true)
                        : _draft.copyWith(minRating: r);
                  }),
                );
              }).toList(),
            ),
            const SizedBox(height: 10),

            SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              activeThumbColor: ServicesDarkTokens.amber,
              title: const Text(
                'خدمة بضمان شامل',
                style: TextStyle(
                  color: ServicesDarkTokens.textPrimary,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
              value: _draft.warrantyIncludedOnly,
              onChanged: (v) => setState(
                () => _draft = _draft.copyWith(warrantyIncludedOnly: v),
              ),
            ),
            SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              activeThumbColor: ServicesDarkTokens.amber,
              title: const Text(
                'زيارة فورية متاحة',
                style: TextStyle(
                  color: ServicesDarkTokens.textPrimary,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
              value: _draft.immediateVisitOnly,
              onChanged: (v) => setState(
                () => _draft = _draft.copyWith(immediateVisitOnly: v),
              ),
            ),
            SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              activeThumbColor: ServicesDarkTokens.amber,
              title: const Text(
                'فنيون وشركات موثقة فقط',
                style: TextStyle(
                  color: ServicesDarkTokens.textPrimary,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
              value: _draft.verifiedProvidersOnly,
              onChanged: (v) => setState(
                () => _draft = _draft.copyWith(verifiedProvidersOnly: v),
              ),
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
                  backgroundColor: ServicesDarkTokens.amber,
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
        color: ServicesDarkTokens.textSecondary,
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
      selectedColor: ServicesDarkTokens.amber,
      backgroundColor: ServicesDarkTokens.surfaceElevated,
      labelStyle: TextStyle(
        color: selected
            ? const Color(0xFF111317)
            : ServicesDarkTokens.textSecondary,
        fontWeight: FontWeight.w700,
        fontSize: 12,
      ),
      side: BorderSide(
        color: selected
            ? ServicesDarkTokens.amber
            : ServicesDarkTokens.border,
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
        color: ServicesDarkTokens.textPrimary,
        fontSize: 13.5,
        fontFeatures: [FontFeature.tabularFigures()],
      ),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: const TextStyle(
          color: ServicesDarkTokens.textMuted,
          fontSize: 12.5,
        ),
        filled: true,
        fillColor: ServicesDarkTokens.surfaceElevated,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 11,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: ServicesDarkTokens.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: ServicesDarkTokens.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: ServicesDarkTokens.amber),
        ),
      ),
    );
  }
}
