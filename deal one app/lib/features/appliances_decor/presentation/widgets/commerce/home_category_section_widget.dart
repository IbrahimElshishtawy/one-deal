import 'package:material_ui/material_ui.dart';
import 'package:market_space/features/appliances_decor/domain/models/commerce_category_models.dart';
import 'package:market_space/features/appliances_decor/presentation/theme/commerce_design_tokens.dart';
import 'package:market_space/features/appliances_decor/presentation/widgets/commerce/category_see_more_widget.dart';
import 'package:market_space/features/appliances_decor/presentation/widgets/commerce/category_title_widget.dart';
import 'package:market_space/features/appliances_decor/presentation/widgets/commerce/product_horizontal_list_widget.dart';

class HomeCategorySectionWidget extends StatelessWidget {
  final HomeShowcaseSection section;
  final bool isArabic;
  final VoidCallback onSeeMore;
  final ValueChanged<CommerceCategoryNode> onSubcategoryTap;
  final ValueChanged<CommerceProductItem> onProductTap;

  const HomeCategorySectionWidget({
    super.key,
    required this.section,
    required this.isArabic,
    required this.onSeeMore,
    required this.onSubcategoryTap,
    required this.onProductTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: CommerceDesignTokens.spaceXl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: CommerceDesignTokens.spaceLg,
            ),
            child: Row(
              children: [
                Expanded(
                  child: CategoryTitleWidget(
                    title: section.category.localizedName(isArabic: isArabic),
                    subtitle: section.category
                        .localizedDescription(isArabic: isArabic),
                  ),
                ),
                CategorySeeMoreWidget(
                  isArabic: isArabic,
                  onTap: onSeeMore,
                ),
              ],
            ),
          ),
          if (section.subcategories.isNotEmpty) ...[
            const SizedBox(height: CommerceDesignTokens.spaceSm),
            SizedBox(
              height: 38,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(
                  horizontal: CommerceDesignTokens.spaceLg,
                ),
                itemCount: section.subcategories.length,
                separatorBuilder: (_, _) =>
                    const SizedBox(width: CommerceDesignTokens.spaceSm),
                itemBuilder: (context, idx) {
                  final sub = section.subcategories[idx];
                  return ActionChip(
                    label: Text(sub.localizedName(isArabic: isArabic)),
                    onPressed: () => onSubcategoryTap(sub),
                    backgroundColor: CommerceDesignTokens.surfaceOf(context),
                    side: BorderSide(
                      color: CommerceDesignTokens.borderOf(context),
                    ),
                    labelStyle: CommerceDesignTokens.caption(context).copyWith(
                      color: CommerceDesignTokens.textPrimaryOf(context),
                    ),
                  );
                },
              ),
            ),
          ],
          const SizedBox(height: CommerceDesignTokens.spaceMd),
          if (section.products.isNotEmpty)
            ProductHorizontalListWidget(
              products: section.products,
              isArabic: isArabic,
              onProductTap: onProductTap,
            )
          else
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: CommerceDesignTokens.spaceLg,
              ),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(CommerceDesignTokens.spaceMd),
                decoration: CommerceDesignTokens.cardDecoration(context),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        isArabic
                            ? 'استكشف أحدث التصنيفات في ${section.category.localizedName(isArabic: true)}'
                            : 'Explore subcategories in ${section.category.localizedName(isArabic: false)}',
                        style: CommerceDesignTokens.bodyMedium(context),
                      ),
                    ),
                    CategorySeeMoreWidget(
                      isArabic: isArabic,
                      onTap: onSeeMore,
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
