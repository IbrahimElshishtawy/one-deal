import 'package:material_ui/material_ui.dart';
import 'package:market_space/features/appliances_decor/presentation/theme/commerce_design_tokens.dart';

class ProductConditionBadgeWidget extends StatelessWidget {
  final String? condition;
  final bool isArabic;

  const ProductConditionBadgeWidget({
    super.key,
    required this.condition,
    required this.isArabic,
  });

  @override
  Widget build(BuildContext context) {
    if (condition == null || condition!.trim().isEmpty) {
      return const SizedBox.shrink();
    }
    final normalized = condition!.trim().toUpperCase();
    final isNew = normalized == 'NEW' || condition!.contains('جديد');
    final label = isNew
        ? (isArabic ? 'جديد' : 'New')
        : (isArabic ? 'مستعمل' : 'Used');

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: isNew
            ? CommerceDesignTokens.successSoft
            : CommerceDesignTokens.warningSoft,
        borderRadius: BorderRadius.circular(CommerceDesignTokens.radiusSm),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 10.5,
          fontWeight: FontWeight.w800,
          color: isNew
              ? CommerceDesignTokens.success
              : CommerceDesignTokens.warning,
        ),
      ),
    );
  }
}
