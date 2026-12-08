import 'package:material_ui/material_ui.dart';
import 'package:market_space/features/appliances_decor/presentation/theme/commerce_design_tokens.dart';

class CategoryTitleWidget extends StatelessWidget {
  final String title;
  final String? subtitle;
  final IconData? icon;

  const CategoryTitleWidget({
    super.key,
    required this.title,
    this.subtitle,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        if (icon != null) ...[
          Icon(
            icon,
            size: 20,
            color: CommerceDesignTokens.priceAccentOf(context),
          ),
          const SizedBox(width: CommerceDesignTokens.spaceSm),
        ],
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: CommerceDesignTokens.titleMedium(context),
              ),
              if (subtitle != null && subtitle!.isNotEmpty) ...[
                const SizedBox(height: 2),
                Text(
                  subtitle!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: CommerceDesignTokens.caption(context),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}
