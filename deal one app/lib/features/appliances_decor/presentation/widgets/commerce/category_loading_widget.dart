import 'package:material_ui/material_ui.dart';
import 'package:market_space/features/appliances_decor/presentation/theme/commerce_design_tokens.dart';

class CategoryLoadingWidget extends StatelessWidget {
  final int itemCount;

  const CategoryLoadingWidget({super.key, this.itemCount = 4});

  @override
  Widget build(BuildContext context) {
    final fill = CommerceDesignTokens.surfaceMutedOf(context);
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.all(CommerceDesignTokens.spaceLg),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: CommerceDesignTokens.spaceMd,
        mainAxisSpacing: CommerceDesignTokens.spaceMd,
        mainAxisExtent: 230,
      ),
      itemCount: itemCount,
      itemBuilder: (context, index) {
        return Container(
          decoration: CommerceDesignTokens.cardDecoration(context),
          clipBehavior: Clip.antiAlias,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(height: 125, color: fill),
              Padding(
                padding: const EdgeInsets.all(10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(height: 14, width: 120, color: fill),
                    const SizedBox(height: 8),
                    Container(height: 14, width: 80, color: fill),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
