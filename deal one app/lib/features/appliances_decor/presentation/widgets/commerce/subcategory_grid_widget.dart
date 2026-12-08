import 'package:material_ui/material_ui.dart';
import 'package:market_space/features/appliances_decor/domain/models/commerce_category_models.dart';
import 'package:market_space/features/appliances_decor/presentation/theme/commerce_design_tokens.dart';
import 'package:market_space/features/appliances_decor/presentation/widgets/commerce/subcategory_card_widget.dart';

class SubcategoryGridWidget extends StatelessWidget {
  final List<CommerceCategoryNode> subcategories;
  final bool isArabic;
  final String? selectedId;
  final ValueChanged<CommerceCategoryNode> onSubcategoryTap;

  const SubcategoryGridWidget({
    super.key,
    required this.subcategories,
    required this.isArabic,
    this.selectedId,
    required this.onSubcategoryTap,
  });

  @override
  Widget build(BuildContext context) {
    if (subcategories.isEmpty) return const SizedBox.shrink();
    final width = MediaQuery.sizeOf(context).width;
    final crossAxisCount = width >= 900 ? 4 : (width >= 600 ? 3 : 2);
    final textScale = MediaQuery.textScalerOf(context).scale(1.0).clamp(1.0, 1.6);
    final mainAxisExtent = 64.0 + (textScale - 1.0) * 28.0;

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.symmetric(
        horizontal: CommerceDesignTokens.spaceLg,
        vertical: CommerceDesignTokens.spaceSm,
      ),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: crossAxisCount,
        crossAxisSpacing: CommerceDesignTokens.spaceSm,
        mainAxisSpacing: CommerceDesignTokens.spaceSm,
        mainAxisExtent: mainAxisExtent,
      ),
      itemCount: subcategories.length,
      itemBuilder: (context, index) {
        final sub = subcategories[index];
        return SubcategoryCardWidget(
          subcategory: sub,
          isArabic: isArabic,
          isSelected: sub.id == selectedId,
          onTap: () => onSubcategoryTap(sub),
        );
      },
    );
  }
}
