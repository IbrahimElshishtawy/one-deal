import 'package:material_ui/material_ui.dart';
import 'package:market_space/shared/widgets/app_network_image.dart';
import 'package:market_space/features/appliances_decor/domain/models/commerce_category_models.dart';
import 'package:market_space/features/appliances_decor/presentation/theme/commerce_design_tokens.dart';

class CategoryBannerWidget extends StatelessWidget {
  final CommerceCategoryNode category;
  final bool isArabic;

  const CategoryBannerWidget({
    super.key,
    required this.category,
    required this.isArabic,
  });

  @override
  Widget build(BuildContext context) {
    final bannerUrl = category.bannerUrl ?? category.imageUrl;
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: CommerceDesignTokens.spaceLg,
        vertical: CommerceDesignTokens.spaceSm,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(CommerceDesignTokens.radiusXl),
        child: Container(
          constraints: const BoxConstraints(minHeight: 112),
          width: double.infinity,
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [
                CommerceDesignTokens.primary,
                CommerceDesignTokens.primaryDark,
              ],
              begin: AlignmentDirectional.topStart,
              end: AlignmentDirectional.bottomEnd,
            ),
          ),
          child: Stack(
            children: [
              if (bannerUrl != null && bannerUrl.isNotEmpty)
                Positioned.fill(
                  child: AppNetworkImage(
                    imageUrl: bannerUrl,
                    variantSize: ImageVariantSize.mediumCard,
                    fit: BoxFit.cover,
                    errorWidget: const SizedBox.shrink(),
                  ),
                ),
              if (bannerUrl != null && bannerUrl.isNotEmpty)
                Positioned.fill(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: CommerceDesignTokens.primaryDark
                          .withValues(alpha: 0.62),
                    ),
                  ),
                ),
              Padding(
                padding: const EdgeInsets.all(CommerceDesignTokens.spaceLg),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      category.localizedName(isArabic: isArabic),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    if (category.localizedDescription(isArabic: isArabic) !=
                        null) ...[
                      const SizedBox(height: 6),
                      Text(
                        category.localizedDescription(isArabic: isArabic)!,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.88),
                          fontSize: 12.5,
                          height: 1.35,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
