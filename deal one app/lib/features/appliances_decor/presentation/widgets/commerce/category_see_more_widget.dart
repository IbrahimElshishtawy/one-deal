import 'package:material_ui/material_ui.dart';
import 'package:market_space/features/appliances_decor/presentation/theme/commerce_design_tokens.dart';

class CategorySeeMoreWidget extends StatelessWidget {
  final bool isArabic;
  final VoidCallback onTap;
  final String? label;

  const CategorySeeMoreWidget({
    super.key,
    required this.isArabic,
    required this.onTap,
    this.label,
  });

  @override
  Widget build(BuildContext context) {
    return TextButton(
      onPressed: onTap,
      style: TextButton.styleFrom(
        foregroundColor: CommerceDesignTokens.primaryAccentOf(context),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        minimumSize: const Size(0, 36),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label ?? (isArabic ? 'عرض المزيد' : 'See More'),
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800),
          ),
          const SizedBox(width: 4),
          Icon(
            isArabic ? Icons.arrow_back_rounded : Icons.arrow_forward_rounded,
            size: 16,
          ),
        ],
      ),
    );
  }
}
