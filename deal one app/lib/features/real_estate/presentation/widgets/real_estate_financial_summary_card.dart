import 'package:material_ui/material_ui.dart';
import 'package:market_space/core/design_system/deal_one_design_tokens.dart';
import 'package:market_space/core/theme/app_radii.dart';
import 'package:market_space/core/theme/app_spacing.dart';
import 'package:market_space/features/real_estate/domain/mappers/real_estate_attribute_mapper.dart';

/// Quick financial summary card displayed above the property description.
/// Shows ONLY fields that actually exist in the listing attributes or price;
/// never invents numbers, estimates, or zero placeholders.
class RealEstateFinancialSummaryCard extends StatelessWidget {
  final double? price;
  final String currency;
  final Map<String, dynamic> attributes;
  final bool isRent;

  const RealEstateFinancialSummaryCard({
    super.key,
    required this.price,
    required this.currency,
    required this.attributes,
    this.isRent = false,
  });

  @override
  Widget build(BuildContext context) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final items = <({String label, String value})>[];

    String? pickAttr(List<String> keys) {
      for (final key in keys) {
        final v = attributes[key];
        if (v == null) continue;
        final formatted = RealEstateAttributeMapper.formatValue(
          v,
          isArabic: isArabic,
        );
        if (formatted.isNotEmpty) return formatted;
      }
      return null;
    }

    if (price != null && price! > 0) {
      items.add((
        label: isRent
            ? (isArabic ? 'قيمة الإيجار' : 'Rent Amount')
            : (isArabic ? 'السعر الإجمالي' : 'Total Price'),
        value: '${price!.toStringAsFixed(0)} $currency',
      ));
    }

    final paymentMethod = pickAttr(['payment_method']);
    if (paymentMethod != null) {
      items.add((
        label: isArabic ? 'نظام الدفع' : 'Payment Method',
        value: paymentMethod,
      ));
    }

    final downPayment = pickAttr(['down_payment']);
    if (downPayment != null) {
      items.add((
        label: isArabic ? 'المقدم' : 'Down Payment',
        value: '$downPayment $currency',
      ));
    }

    final monthlyInstallment = pickAttr(['monthly_installment']);
    if (monthlyInstallment != null) {
      items.add((
        label: isArabic ? 'القسط الشهري' : 'Monthly Installment',
        value: '$monthlyInstallment $currency',
      ));
    }

    final installmentYears = pickAttr(['installment_years']);
    if (installmentYears != null) {
      items.add((
        label: isArabic ? 'مدة التقسيط' : 'Installment Years',
        value: isArabic ? '$installmentYears سنوات' : '$installmentYears years',
      ));
    }

    final deposit = pickAttr(['security_deposit']);
    if (deposit != null) {
      items.add((
        label: isArabic ? 'التأمين' : 'Security Deposit',
        value: '$deposit $currency',
      ));
    }

    final leaseDuration = pickAttr(['lease_duration_months']);
    if (leaseDuration != null) {
      items.add((
        label: isArabic ? 'مدة الإيجار' : 'Lease Duration',
        value: isArabic ? '$leaseDuration شهر' : '$leaseDuration months',
      ));
    }

    final delivery = pickAttr(['delivery_date', 'delivery_year']);
    if (delivery != null) {
      items.add((
        label: isArabic ? 'موعد التسليم' : 'Delivery',
        value: delivery,
      ));
    }

    if (items.isEmpty) return const SizedBox.shrink();

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: DealOneTokens.cardDecoration(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.account_balance_wallet_outlined,
                size: 18,
                color: DealOneTokens.textPrimaryOf(context),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  isArabic ? 'الملخص المالي' : 'Financial Summary',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: DealOneTokens.textPrimaryOf(context),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: items
                .map(
                  (entry) => Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.sm,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: DealOneTokens.softTileBgOf(context),
                      borderRadius: AppRadii.sm,
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          entry.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11,
                            color: DealOneTokens.textSecondaryOf(context),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          entry.value,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                            color: DealOneTokens.textPrimaryOf(context),
                          ),
                        ),
                      ],
                    ),
                  ),
                )
                .toList(),
          ),
        ],
      ),
    );
  }
}
