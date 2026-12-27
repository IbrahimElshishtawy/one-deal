import 'package:material_ui/material_ui.dart';

import 'package:market_space/features/cars_maintenance/domain/entities/automotive_home_entities.dart';
import 'package:market_space/features/cars_maintenance/presentation/theme/automotive_dark_tokens.dart';

/// Automotive Filter Bottom Sheet:
/// Brand, Year Range, Price Range, Mileage, Transmission, Cash/Installment,
/// Condition (`جديد / مستعمل`), Verified Sellers, and Sort order.
Future<AutomotiveFilterState?> showAutomotiveFilterBottomSheet(
  BuildContext context, {
  required AutomotiveFilterState currentFilters,
  required List<CarBrand> brands,
}) {
  return showModalBottomSheet<AutomotiveFilterState>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AutomotiveDarkTokens.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
    ),
    builder: (ctx) => _AutomotiveFilterSheetBody(
      initialFilters: currentFilters,
      brands: brands,
    ),
  );
}

class _AutomotiveFilterSheetBody extends StatefulWidget {
  final AutomotiveFilterState initialFilters;
  final List<CarBrand> brands;

  const _AutomotiveFilterSheetBody({
    required this.initialFilters,
    required this.brands,
  });

  @override
  State<_AutomotiveFilterSheetBody> createState() =>
      _AutomotiveFilterSheetBodyState();
}

class _AutomotiveFilterSheetBodyState
    extends State<_AutomotiveFilterSheetBody> {
  late AutomotiveFilterState _draft;
  late final TextEditingController _minPriceCtrl;
  late final TextEditingController _maxPriceCtrl;
  late final TextEditingController _minYearCtrl;
  late final TextEditingController _maxYearCtrl;
  late final TextEditingController _maxMileageCtrl;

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
    _minYearCtrl = TextEditingController(text: _draft.minYear?.toString() ?? '');
    _maxYearCtrl = TextEditingController(text: _draft.maxYear?.toString() ?? '');
    _maxMileageCtrl = TextEditingController(
      text: _draft.maxMileageKm?.toString() ?? '',
    );
  }

  @override
  void dispose() {
    _minPriceCtrl.dispose();
    _maxPriceCtrl.dispose();
    _minYearCtrl.dispose();
    _maxYearCtrl.dispose();
    _maxMileageCtrl.dispose();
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
                  color: AutomotiveDarkTokens.border,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'تصفية السيارات والصيانة',
                    style: TextStyle(
                      color: AutomotiveDarkTokens.textPrimary,
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: () {
                    setState(() {
                      _draft = const AutomotiveFilterState();
                      _minPriceCtrl.clear();
                      _maxPriceCtrl.clear();
                      _minYearCtrl.clear();
                      _maxYearCtrl.clear();
                      _maxMileageCtrl.clear();
                    });
                  },
                  style: TextButton.styleFrom(
                    foregroundColor: AutomotiveDarkTokens.amber,
                  ),
                  child: const Text(
                    'إعادة تعيين',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Brand
            const _FilterLabel('الماركة'),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: widget.brands.map((b) {
                final selected = _draft.brandSlug == b.slug;
                return _DarkChoiceChip(
                  label: b.nameAr,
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

            // Condition
            const _FilterLabel('الحالة'),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: [
                _DarkChoiceChip(
                  label: 'جديد',
                  selected: _draft.condition == 'new',
                  onTap: () => setState(() {
                    _draft = _draft.condition == 'new'
                        ? _draft.copyWith(clearCondition: true)
                        : _draft.copyWith(condition: 'new');
                  }),
                ),
                _DarkChoiceChip(
                  label: 'مستعمل',
                  selected: _draft.condition == 'used',
                  onTap: () => setState(() {
                    _draft = _draft.condition == 'used'
                        ? _draft.copyWith(clearCondition: true)
                        : _draft.copyWith(condition: 'used');
                  }),
                ),
              ],
            ),
            const SizedBox(height: 14),

            // Transmission & Payment
            const _FilterLabel('ناقل الحركة وطريقة الدفع'),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _DarkChoiceChip(
                  label: 'أوتوماتيك',
                  selected: _draft.transmission == 'automatic',
                  onTap: () => setState(() {
                    _draft = _draft.transmission == 'automatic'
                        ? _draft.copyWith(clearTransmission: true)
                        : _draft.copyWith(transmission: 'automatic');
                  }),
                ),
                _DarkChoiceChip(
                  label: 'مانيوال',
                  selected: _draft.transmission == 'manual',
                  onTap: () => setState(() {
                    _draft = _draft.transmission == 'manual'
                        ? _draft.copyWith(clearTransmission: true)
                        : _draft.copyWith(transmission: 'manual');
                  }),
                ),
                _DarkChoiceChip(
                  label: 'كاش',
                  selected: _draft.paymentType == 'cash',
                  onTap: () => setState(() {
                    _draft = _draft.paymentType == 'cash'
                        ? _draft.copyWith(clearPaymentType: true)
                        : _draft.copyWith(paymentType: 'cash');
                  }),
                ),
                _DarkChoiceChip(
                  label: 'تقسيط',
                  selected: _draft.paymentType == 'installment',
                  onTap: () => setState(() {
                    _draft = _draft.paymentType == 'installment'
                        ? _draft.copyWith(clearPaymentType: true)
                        : _draft.copyWith(paymentType: 'installment');
                  }),
                ),
              ],
            ),
            const SizedBox(height: 14),

            // Year Range
            const _FilterLabel('سنة الصنع'),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: _NumberInput(
                    controller: _minYearCtrl,
                    hint: 'من (مثلاً 2018)',
                    onChanged: (v) {
                      final p = int.tryParse(v.trim());
                      _draft = p == null
                          ? _draft.copyWith(clearMinYear: true)
                          : _draft.copyWith(minYear: p);
                    },
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _NumberInput(
                    controller: _maxYearCtrl,
                    hint: 'إلى (مثلاً 2026)',
                    onChanged: (v) {
                      final p = int.tryParse(v.trim());
                      _draft = p == null
                          ? _draft.copyWith(clearMaxYear: true)
                          : _draft.copyWith(maxYear: p);
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),

            // Price Range
            const _FilterLabel('نطاق السعر (ج.م)'),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: _NumberInput(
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
                  child: _NumberInput(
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

            // Max Mileage
            const _FilterLabel('الحد الأقصى للكيلومترات (كم)'),
            const SizedBox(height: 8),
            _NumberInput(
              controller: _maxMileageCtrl,
              hint: 'مثلاً 100000',
              onChanged: (v) {
                final p = int.tryParse(v.trim());
                _draft = p == null
                    ? _draft.copyWith(clearMaxMileage: true)
                    : _draft.copyWith(maxMileageKm: p);
              },
            ),
            const SizedBox(height: 8),

            SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              activeThumbColor: AutomotiveDarkTokens.amber,
              title: const Text(
                'معارض وبائعون موثقون فقط',
                style: TextStyle(
                  color: AutomotiveDarkTokens.textPrimary,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
              value: _draft.verifiedSellersOnly,
              onChanged: (v) => setState(
                () => _draft = _draft.copyWith(verifiedSellersOnly: v),
              ),
            ),
            const SizedBox(height: 14),

            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                onPressed: () => Navigator.of(context).pop(_draft),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AutomotiveDarkTokens.amber,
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

class _FilterLabel extends StatelessWidget {
  final String text;
  const _FilterLabel(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        color: AutomotiveDarkTokens.textSecondary,
        fontSize: 12.5,
        fontWeight: FontWeight.w700,
      ),
    );
  }
}

class _DarkChoiceChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _DarkChoiceChip({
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
      selectedColor: AutomotiveDarkTokens.amber,
      backgroundColor: AutomotiveDarkTokens.surfaceElevated,
      labelStyle: TextStyle(
        color: selected
            ? const Color(0xFF111317)
            : AutomotiveDarkTokens.textSecondary,
        fontWeight: FontWeight.w700,
        fontSize: 12,
      ),
      side: BorderSide(
        color: selected
            ? AutomotiveDarkTokens.amber
            : AutomotiveDarkTokens.border,
      ),
    );
  }
}

class _NumberInput extends StatelessWidget {
  final TextEditingController controller;
  final String hint;
  final ValueChanged<String> onChanged;

  const _NumberInput({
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
        color: AutomotiveDarkTokens.textPrimary,
        fontSize: 13.5,
        fontFeatures: [FontFeature.tabularFigures()],
      ),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: const TextStyle(
          color: AutomotiveDarkTokens.textMuted,
          fontSize: 12,
        ),
        filled: true,
        fillColor: AutomotiveDarkTokens.surfaceElevated,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 11,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: AutomotiveDarkTokens.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: AutomotiveDarkTokens.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: AutomotiveDarkTokens.amber),
        ),
      ),
    );
  }
}
