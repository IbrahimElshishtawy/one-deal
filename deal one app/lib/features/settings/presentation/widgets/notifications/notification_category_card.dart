import 'package:material_ui/material_ui.dart';
import 'package:market_space/core/design_system/deal_one_design_tokens.dart';
import 'package:market_space/core/theme/app_radii.dart';
import 'package:market_space/core/theme/app_spacing.dart';

/// Groups related notification preference switches under a titled card.
class NotificationCategoryCard extends StatelessWidget {
  final String title;
  final String? description;
  final List<Widget> children;

  const NotificationCategoryCard({
    super.key,
    required this.title,
    required this.children,
    this.description,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Text(
            title,
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w800,
              color: DealOneTokens.textSecondaryOf(context),
            ),
          ),
        ),
        if (description != null) ...[
          const SizedBox(height: 2),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Text(
              description!,
              style: TextStyle(
                fontSize: 12,
                color: DealOneTokens.textSecondaryOf(context),
              ),
            ),
          ),
        ],
        const SizedBox(height: AppSpacing.xs),
        Container(
          decoration: DealOneTokens.cardDecoration(context),
          child: ClipRRect(
            borderRadius: AppRadii.lg,
            child: Column(
              children: [
                for (var i = 0; i < children.length; i++) ...[
                  children[i],
                  if (i < children.length - 1)
                    Divider(
                      height: 1,
                      indent: 56,
                      color: DealOneTokens.dividerOf(context),
                    ),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}
