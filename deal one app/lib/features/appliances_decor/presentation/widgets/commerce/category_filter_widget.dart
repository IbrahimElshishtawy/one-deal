import 'package:material_ui/material_ui.dart';
import 'package:market_space/features/appliances_decor/domain/models/commerce_category_models.dart';
import 'package:market_space/features/appliances_decor/presentation/theme/commerce_design_tokens.dart';

class CategoryFilterWidget extends StatefulWidget {
  final List<CommerceCategoryField> schemaFields;
  final CategoryProductsFilterState currentFilter;
  final bool isArabic;
  final ValueChanged<CategoryProductsFilterState> onApply;
  final VoidCallback onReset;

  const CategoryFilterWidget({
    super.key,
    required this.schemaFields,
    required this.currentFilter,
    required this.isArabic,
    required this.onApply,
    required this.onReset,
  });

  static Future<void> showModal(
    BuildContext context, {
    required List<CommerceCategoryField> schemaFields,
    required CategoryProductsFilterState currentFilter,
    required bool isArabic,
    required ValueChanged<CategoryProductsFilterState> onApply,
    required VoidCallback onReset,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: CommerceDesignTokens.surfaceOf(context),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (_) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom,
        ),
        child: CategoryFilterWidget(
          schemaFields: schemaFields,
          currentFilter: currentFilter,
          isArabic: isArabic,
          onApply: onApply,
          onReset: onReset,
        ),
      ),
    );
  }

  @override
  State<CategoryFilterWidget> createState() => _CategoryFilterWidgetState();
}

class _CategoryFilterWidgetState extends State<CategoryFilterWidget> {
  late final TextEditingController _minPriceCtrl;
  late final TextEditingController _maxPriceCtrl;
  late Map<String, String> _selectedAttrs;

  @override
  void initState() {
    super.initState();
    _minPriceCtrl = TextEditingController(
      text: widget.currentFilter.minPrice?.toStringAsFixed(0) ?? '',
    );
    _maxPriceCtrl = TextEditingController(
      text: widget.currentFilter.maxPrice?.toStringAsFixed(0) ?? '',
    );
    _selectedAttrs = Map<String, String>.from(widget.currentFilter.attributes);
  }

  @override
  void dispose() {
    _minPriceCtrl.dispose();
    _maxPriceCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isAr = widget.isArabic;
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(CommerceDesignTokens.spaceXl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  isAr ? 'فلاتر القسم' : 'Category Filters',
                  style: CommerceDesignTokens.titleMedium(context),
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
            const SizedBox(height: CommerceDesignTokens.spaceMd),
            Text(
              isAr ? 'نطاق السعر' : 'Price Range',
              style: CommerceDesignTokens.titleSmall(context),
            ),
            const SizedBox(height: CommerceDesignTokens.spaceSm),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _minPriceCtrl,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: isAr ? 'من' : 'Min',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: CommerceDesignTokens.spaceSm),
                Expanded(
                  child: TextField(
                    controller: _maxPriceCtrl,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: isAr ? 'إلى' : 'Max',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            // Dynamic per-category attribute filters from Backend
            for (final field in widget.schemaFields) ...[
              if (field.options.isNotEmpty) ...[
                const SizedBox(height: CommerceDesignTokens.spaceLg),
                Text(
                  field.localizedLabel(isArabic: isAr),
                  style: CommerceDesignTokens.titleSmall(context),
                ),
                const SizedBox(height: CommerceDesignTokens.spaceSm),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: field.options.map((opt) {
                    final selected = _selectedAttrs[field.fieldKey] == opt;
                    return ChoiceChip(
                      label: Text(opt),
                      selected: selected,
                      onSelected: (isOn) {
                        setState(() {
                          if (isOn) {
                            _selectedAttrs[field.fieldKey] = opt;
                          } else {
                            _selectedAttrs.remove(field.fieldKey);
                          }
                        });
                      },
                    );
                  }).toList(),
                ),
              ],
            ],
            const SizedBox(height: CommerceDesignTokens.spaceXl),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () {
                  widget.onApply(
                    widget.currentFilter.copyWith(
                      minPrice: double.tryParse(_minPriceCtrl.text.trim()),
                      clearMinPrice: _minPriceCtrl.text.trim().isEmpty,
                      maxPrice: double.tryParse(_maxPriceCtrl.text.trim()),
                      clearMaxPrice: _maxPriceCtrl.text.trim().isEmpty,
                      attributes: _selectedAttrs,
                    ),
                  );
                  Navigator.of(context).pop();
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: CommerceDesignTokens.primary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(
                      CommerceDesignTokens.radiusMd,
                    ),
                  ),
                ),
                child: Text(
                  isAr ? 'تطبيق الفلاتر' : 'Apply Filters',
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
