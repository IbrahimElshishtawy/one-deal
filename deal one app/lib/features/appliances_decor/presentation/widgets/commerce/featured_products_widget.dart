import 'package:material_ui/material_ui.dart';
import 'package:market_space/features/appliances_decor/domain/models/commerce_category_models.dart';
import 'package:market_space/features/appliances_decor/presentation/theme/commerce_design_tokens.dart';
import 'package:market_space/features/appliances_decor/presentation/widgets/commerce/category_title_widget.dart';
import 'package:market_space/features/appliances_decor/presentation/widgets/commerce/product_horizontal_list_widget.dart';

class FeaturedProductsWidget extends StatelessWidget {
  final List<CommerceProductItem> products;
  final bool isArabic;
  final ValueChanged<CommerceProductItem> onProductTap;

  const FeaturedProductsWidget({
    super.key,
    required this.products,
    required this.isArabic,
    required this.onProductTap,
  });

  @override
  Widget build(BuildContext context) {
    if (products.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: CommerceDesignTokens.spaceLg,
          ),
          child: CategoryTitleWidget(
            title: isArabic ? 'منتجات مميزة' : 'Featured Products',
            icon: Icons.star_rounded,
          ),
        ),
        const SizedBox(height: CommerceDesignTokens.spaceSm),
        ProductHorizontalListWidget(
          products: products,
          isArabic: isArabic,
          onProductTap: onProductTap,
        ),
      ],
    );
  }
}
