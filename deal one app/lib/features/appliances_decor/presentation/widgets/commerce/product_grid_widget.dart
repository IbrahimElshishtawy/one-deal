import 'package:material_ui/material_ui.dart';
import 'package:market_space/features/appliances_decor/domain/models/commerce_category_models.dart';
import 'package:market_space/features/appliances_decor/presentation/theme/commerce_design_tokens.dart';
import 'package:market_space/features/appliances_decor/presentation/widgets/commerce/product_card_widget.dart';

class ProductGridWidget extends StatelessWidget {
  final List<CommerceProductItem> products;
  final bool isArabic;
  final ValueChanged<CommerceProductItem> onProductTap;

  const ProductGridWidget({
    super.key,
    required this.products,
    required this.isArabic,
    required this.onProductTap,
  });

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final crossAxisCount = width >= 900 ? 4 : (width >= 600 ? 3 : 2);
    final textScale = MediaQuery.textScalerOf(context).scale(1.0).clamp(1.0, 1.6);
    final mainAxisExtent = 274.0 + (textScale - 1.0) * 84.0;

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.symmetric(
        horizontal: CommerceDesignTokens.spaceLg,
      ),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: crossAxisCount,
        crossAxisSpacing: CommerceDesignTokens.spaceMd,
        mainAxisSpacing: CommerceDesignTokens.spaceMd,
        mainAxisExtent: mainAxisExtent,
      ),
      itemCount: products.length,
      itemBuilder: (context, index) {
        final item = products[index];
        return ProductCardWidget(
          product: item,
          isArabic: isArabic,
          onTap: () => onProductTap(item),
        );
      },
    );
  }
}
