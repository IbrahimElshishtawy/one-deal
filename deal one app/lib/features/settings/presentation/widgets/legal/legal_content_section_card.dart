import 'package:material_ui/material_ui.dart';
import 'package:market_space/core/design_system/deal_one_design_tokens.dart';
import 'package:market_space/core/theme/app_spacing.dart';

/// Structured legal section card with clear heading and readable body typography.
class LegalContentSectionCard extends StatelessWidget {
  final String heading;
  final String body;
  final bool isDraft;

  const LegalContentSectionCard({
    super.key,
    required this.heading,
    required this.body,
    this.isDraft = false,
  });

  @override
  Widget build(BuildContext context) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.md),
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: DealOneTokens.cardDecoration(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  heading,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: DealOneTokens.textPrimaryOf(context),
                  ),
                ),
              ),
              if (isDraft)
                Text(
                  isArabic ? 'مسودة' : 'Draft',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: DealOneTokens.amber,
                  ),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          SelectableText(
            body,
            style: TextStyle(
              fontSize: 13.8,
              height: 1.65,
              color: DealOneTokens.textSecondaryOf(context),
            ),
          ),
        ],
      ),
    );
  }
}
