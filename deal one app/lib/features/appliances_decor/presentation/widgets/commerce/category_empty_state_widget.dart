import 'package:material_ui/material_ui.dart';
import 'package:market_space/features/appliances_decor/presentation/theme/commerce_design_tokens.dart';

class CategoryEmptyStateWidget extends StatelessWidget {
  final bool isArabic;
  final String? message;
  final VoidCallback? onResetFilters;

  const CategoryEmptyStateWidget({
    super.key,
    required this.isArabic,
    this.message,
    this.onResetFilters,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 36),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.inventory_2_outlined,
              size: 46,
              color: CommerceDesignTokens.textSecondaryOf(context),
            ),
            const SizedBox(height: CommerceDesignTokens.spaceMd),
            Text(
              message ??
                  (isArabic
                      ? 'لا توجد منتجات متاحة في هذا القسم حالياً'
                      : 'No products available in this category right now'),
              textAlign: TextAlign.center,
              style: CommerceDesignTokens.titleSmall(context),
            ),
            if (onResetFilters != null) ...[
              const SizedBox(height: CommerceDesignTokens.spaceMd),
              OutlinedButton(
                onPressed: onResetFilters,
                child: Text(isArabic ? 'إعادة ضبط الفلاتر' : 'Reset Filters'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
