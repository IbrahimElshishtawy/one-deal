import 'package:material_ui/material_ui.dart';
import 'package:market_space/features/appliances_decor/presentation/theme/commerce_design_tokens.dart';

class ProductImageWidget extends StatelessWidget {
  final String? imageUrl;
  final double aspectRatio;
  final double borderRadius;

  const ProductImageWidget({
    super.key,
    this.imageUrl,
    this.aspectRatio = 1.25,
    this.borderRadius = CommerceDesignTokens.radiusMd,
  });

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.vertical(top: Radius.circular(borderRadius)),
      child: AspectRatio(
        aspectRatio: aspectRatio,
        child: imageUrl != null && imageUrl!.isNotEmpty
            ? Image.network(
                imageUrl!,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => _placeholder(context),
                loadingBuilder: (context, child, progress) {
                  if (progress == null) return child;
                  return _placeholder(context);
                },
              )
            : _placeholder(context),
      ),
    );
  }

  Widget _placeholder(BuildContext context) {
    return Container(
      color: CommerceDesignTokens.surfaceMutedOf(context),
      child: Center(
        child: Icon(
          Icons.chair_outlined,
          size: 36,
          color: CommerceDesignTokens.textSecondaryOf(context),
        ),
      ),
    );
  }
}
