import 'package:material_ui/material_ui.dart';
import 'package:market_space/features/appliances_decor/domain/models/commerce_category_models.dart';
import 'package:market_space/features/appliances_decor/presentation/theme/commerce_design_tokens.dart';
import 'package:market_space/features/appliances_decor/presentation/widgets/commerce/product_card_widget.dart';

class ProductHorizontalListWidget extends StatelessWidget {
  final List<CommerceProductItem> products;
  final bool isArabic;
  final ValueChanged<CommerceProductItem> onProductTap;

  const ProductHorizontalListWidget({
    super.key,
    required this.products,
    required this.isArabic,
    required this.onProductTap,
  });

  @override
  Widget build(BuildContext context) {
    if (products.isEmpty) return const SizedBox.shrink();
    final textScale = MediaQuery.textScalerOf(context).scale(1.0).clamp(1.0, 1.5);
    final cardWidth = (MediaQuery.sizeOf(context).width * 0.44).clamp(160.0, 210.0);
    final listHeight = (242.0 * textScale).clamp(242.0, 320.0);

    return SizedBox(
      height: listHeight,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(
          horizontal: CommerceDesignTokens.spaceLg,
        ),
        itemCount: products.length,
        separatorBuilder: (_, _) =>
            const SizedBox(width: CommerceDesignTokens.spaceMd),
        itemBuilder: (context, index) {
          final product = products[index];
          return ProductCardWidget(
            product: product,
            isArabic: isArabic,
            width: cardWidth,
            onTap: () => onProductTap(product),
          );
        },
      ),
    );
  }
}
