import 'package:material_ui/material_ui.dart';
import 'package:market_space/features/appliances_decor/presentation/theme/commerce_design_tokens.dart';

class CategoryErrorWidget extends StatelessWidget {
  final bool isArabic;
  final String message;
  final VoidCallback onRetry;

  const CategoryErrorWidget({
    super.key,
    required this.isArabic,
    required this.message,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 36),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.error_outline_rounded,
              size: 44,
              color: CommerceDesignTokens.error,
            ),
            const SizedBox(height: CommerceDesignTokens.spaceSm),
            Text(
              isArabic ? 'تعذر تحميل بيانات القسم' : 'Unable to load category',
              style: CommerceDesignTokens.titleSmall(context),
            ),
            const SizedBox(height: 4),
            Text(
              message,
              textAlign: TextAlign.center,
              style: CommerceDesignTokens.bodyMedium(context),
            ),
            const SizedBox(height: CommerceDesignTokens.spaceMd),
            ElevatedButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh_rounded, size: 18),
              label: Text(isArabic ? 'إعادة المحاولة' : 'Retry'),
              style: ElevatedButton.styleFrom(
                backgroundColor: CommerceDesignTokens.primary,
                foregroundColor: Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
