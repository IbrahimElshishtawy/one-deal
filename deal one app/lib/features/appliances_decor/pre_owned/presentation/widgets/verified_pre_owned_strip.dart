import 'package:material_ui/material_ui.dart';
import 'package:market_space/features/appliances_decor/pre_owned/domain/models/pre_owned_product_model.dart';
import 'package:market_space/features/appliances_decor/presentation/theme/commerce_design_tokens.dart';

class VerifiedPreOwnedStrip extends StatelessWidget {
  final List<PreOwnedProductModel> items;
  final ValueChanged<PreOwnedProductModel>? onItemTap;
  final double horizontalPadding;

  const VerifiedPreOwnedStrip({
    super.key,
    required this.items,
    this.onItemTap,
    this.horizontalPadding = CommerceDesignTokens.spaceLg,
  });

  String _conditionLabel(String grade, bool isArabic) {
    switch (grade.toUpperCase()) {
      case 'NEW':
        return isArabic ? 'جديد' : 'New';
      case 'REFURBISHED':
        return isArabic ? 'مجدد' : 'Refurbished';
      case 'EXCELLENT':
        return isArabic ? 'بحالة ممتازة' : 'Excellent';
      default:
        return isArabic ? 'مستعمل' : 'Used';
    }
  }

  @override
  Widget build(BuildContext context) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;

    return SizedBox(
      height: 244,
      child: ListView.separated(
        padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
        scrollDirection: Axis.horizontal,
        itemCount: items.length,
        separatorBuilder: (_, _) =>
            const SizedBox(width: CommerceDesignTokens.spaceMd),
        itemBuilder: (context, index) {
          final item = items[index];
          return InkWell(
            key: Key('pre_owned_card_${item.id}'),
            borderRadius: BorderRadius.circular(CommerceDesignTokens.radiusLg),
            onTap: onItemTap != null ? () => onItemTap!(item) : null,
            child: Container(
              width: 196,
              decoration: CommerceDesignTokens.cardDecoration(context),
              clipBehavior: Clip.antiAlias,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SizedBox(
                    height: 110,
                    child: item.imageUrl != null && item.imageUrl!.isNotEmpty
                        ? Image.network(
                            item.imageUrl!,
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) => Container(
                              color: CommerceDesignTokens.surfaceMutedOf(context),
                              alignment: Alignment.center,
                              child: const Icon(Icons.devices_other_outlined),
                            ),
                          )
                        : Container(
                            color: CommerceDesignTokens.surfaceMutedOf(context),
                            alignment: Alignment.center,
                            child: const Icon(Icons.devices_other_outlined),
                          ),
                  ),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.all(CommerceDesignTokens.spaceSm),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Wrap(
                            spacing: 4,
                            runSpacing: 4,
                            children: [
                              _StatusChip(
                                label: _conditionLabel(
                                  item.conditionGrade,
                                  isArabic,
                                ),
                                background: CommerceDesignTokens.surfaceMutedOf(
                                  context,
                                ),
                                foreground: CommerceDesignTokens.textPrimaryOf(
                                  context,
                                ),
                              ),
                              if (item.isInspectionVerified)
                                _StatusChip(
                                  key: Key('pre_owned_inspected_${item.id}'),
                                  label: isArabic ? 'تم فحصه' : 'Inspected',
                                  background:
                                      CommerceDesignTokens.preOwnedVerifiedSoft,
                                  foreground:
                                      CommerceDesignTokens.preOwnedVerified,
                                ),
                              if (item.isWarrantyVerified)
                                _StatusChip(
                                  key: Key('pre_owned_warranty_${item.id}'),
                                  label: isArabic ? 'ضمان موثق' : 'Warranty',
                                  background: CommerceDesignTokens.successSoft,
                                  foreground: CommerceDesignTokens.success,
                                ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            item.title,
                            style: CommerceDesignTokens.titleSmall(context),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const Spacer(),
                          Text(
                            '${item.price.toStringAsFixed(0)} ${item.currency}',
                            style: CommerceDesignTokens.priceStyle(context),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  final String label;
  final Color background;
  final Color foreground;

  const _StatusChip({
    super.key,
    required this.label,
    required this.background,
    required this.foreground,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(CommerceDesignTokens.radiusXs),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w700,
          color: foreground,
        ),
      ),
    );
  }
}
