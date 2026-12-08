import 'package:material_ui/material_ui.dart';
import 'package:market_space/features/appliances_decor/domain/models/commerce_category_models.dart';
import 'package:market_space/features/appliances_decor/presentation/theme/commerce_design_tokens.dart';

class CategoryHeaderWidget extends StatelessWidget {
  final CommerceCategoryNode category;
  final int totalProducts;
  final bool isArabic;

  const CategoryHeaderWidget({
    super.key,
    required this.category,
    required this.totalProducts,
    required this.isArabic,
  });

  @override
  Widget build(BuildContext context) {
    final description = category.localizedDescription(isArabic: isArabic);
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        CommerceDesignTokens.spaceLg,
        CommerceDesignTokens.spaceMd,
        CommerceDesignTokens.spaceLg,
        CommerceDesignTokens.spaceSm,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  category.localizedName(isArabic: isArabic),
                  style: CommerceDesignTokens.titleLarge(context),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: CommerceDesignTokens.surfaceMutedOf(context),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  isArabic ? '$totalProducts منتج' : '$totalProducts items',
                  style: CommerceDesignTokens.caption(context).copyWith(
                    color: CommerceDesignTokens.primaryAccentOf(context),
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          if (description != null && description.isNotEmpty) ...[
            const SizedBox(height: CommerceDesignTokens.spaceXs),
            Text(
              description,
              style: CommerceDesignTokens.bodyMedium(context),
            ),
          ],
        ],
      ),
    );
  }
}
