import 'package:material_ui/material_ui.dart';
import 'package:market_space/core/design_system/deal_one_design_tokens.dart';
import 'package:market_space/core/theme/app_spacing.dart';
import 'package:market_space/features/settings/domain/entities/user_settings_entities.dart';

/// Expandable FAQ question & answer card.
class FaqAccordionItem extends StatelessWidget {
  final FaqItemEntity item;
  final bool initiallyExpanded;

  const FaqAccordionItem({
    super.key,
    required this.item,
    this.initiallyExpanded = false,
  });

  @override
  Widget build(BuildContext context) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final question = isArabic ? item.titleAr : item.titleEn;
    final answer = isArabic ? item.bodyAr : item.bodyEn;

    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      decoration: DealOneTokens.cardDecoration(context),
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          initiallyExpanded: initiallyExpanded,
          tilePadding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: 2,
          ),
          childrenPadding: const EdgeInsets.fromLTRB(
            AppSpacing.md,
            0,
            AppSpacing.md,
            AppSpacing.md,
          ),
          leading: Icon(
            Icons.help_outline_rounded,
            size: 20,
            color: DealOneTokens.primaryAccentOf(context),
          ),
          title: Text(
            question,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: DealOneTokens.textPrimaryOf(context),
            ),
          ),
          children: [
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: Text(
                answer,
                style: TextStyle(
                  fontSize: 13.5,
                  height: 1.55,
                  color: DealOneTokens.textSecondaryOf(context),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
