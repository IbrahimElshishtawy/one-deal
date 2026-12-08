import 'package:material_ui/material_ui.dart';
import 'package:market_space/features/appliances_decor/presentation/theme/commerce_design_tokens.dart';

class CategorySortWidget extends StatelessWidget {
  final String currentSort;
  final bool isArabic;
  final ValueChanged<String> onSelectSort;

  const CategorySortWidget({
    super.key,
    required this.currentSort,
    required this.isArabic,
    required this.onSelectSort,
  });

  @override
  Widget build(BuildContext context) {
    final options = <(String, String)>[
      ('newest', isArabic ? 'الأحدث' : 'Newest'),
      ('featured', isArabic ? 'المميزة' : 'Featured'),
      ('popular', isArabic ? 'الأكثر طلباً' : 'Popular'),
      ('price_asc', isArabic ? 'الأقل سعراً' : 'Price: Low'),
      ('price_desc', isArabic ? 'الأعلى سعراً' : 'Price: High'),
    ];

    return SizedBox(
      height: 40,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(
          horizontal: CommerceDesignTokens.spaceLg,
        ),
        itemCount: options.length,
        separatorBuilder: (_, _) =>
            const SizedBox(width: CommerceDesignTokens.spaceSm),
        itemBuilder: (context, idx) {
          final (key, label) = options[idx];
          final selected = currentSort == key;
          return ChoiceChip(
            label: Text(label),
            selected: selected,
            onSelected: (_) => onSelectSort(key),
            selectedColor: CommerceDesignTokens.primary,
            backgroundColor: CommerceDesignTokens.surfaceOf(context),
            side: BorderSide(
              color: selected
                  ? CommerceDesignTokens.primary
                  : CommerceDesignTokens.borderOf(context),
            ),
            labelStyle: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: selected
                  ? Colors.white
                  : CommerceDesignTokens.textPrimaryOf(context),
            ),
          );
        },
      ),
    );
  }
}
