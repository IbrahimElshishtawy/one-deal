import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:market_space/features/buyer_journey/application/providers/buyer_journey_provider.dart';
import 'package:market_space/features/buyer_journey/domain/entities/buyer_interest_status.dart';
import 'package:market_space/features/buyer_journey/domain/entities/buyer_journey_models.dart';
import 'package:market_space/features/buyer_journey/presentation/theme/buyer_journey_theme.dart';
import 'package:market_space/features/buyer_journey/presentation/theme/buyer_responsive_metrics.dart';
import 'package:market_space/features/buyer_journey/presentation/widgets/buyer_journey_states.dart';
import 'package:market_space/features/listings/presentation/widgets/deal_one_listing_card.dart'
    show formatEgpPrice;

/// Buyer Journey Center — Tab 4: Side-by-Side Comparison Preview (up to 3 items).
class BuyerComparisonTab extends ConsumerWidget {
  const BuyerComparisonTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(buyerJourneyProvider);
    final notifier = ref.read(buyerJourneyProvider.notifier);
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final compared = state.comparedListings;

    if (compared.isEmpty) {
      return KeyedSubtree(
        key: const Key('buyer_comparison_tab'),
        child: BuyerEmptyStateView(
          icon: Icons.compare_arrows_rounded,
          title: isArabic
              ? 'لا توجد إعلانات في المقارنة'
              : 'No listings selected for comparison',
          description: isArabic
              ? 'اختر من ٢ إلى ٤ إعلانات من المحفوظات لمقارنة الأسعار والمواصفات وحالة البائع جنباً إلى جنب.'
              : 'Select 2 to 4 saved listings to compare prices, specs, and sellers.',
          actionLabel:
              isArabic ? 'اختيار من المحفوظات' : 'Browse Saved Listings',
          onAction: () => notifier.setSection(BuyerJourneySection.saved),
        ),
      );
    }

    // Collect union of spec keys across compared listings
    final specKeys = <String>{
      for (final item in compared) ...item.specs.keys,
    }.toList(growable: false);

    return LayoutBuilder(
      builder: (context, constraints) {
        final m = BuyerResponsiveMetrics.fromConstraints(context, constraints);
        final hPad = m.pageHorizontalPadding;
        final colWidth = m.comparisonColumnWidth;

        return ListView(
          key: const Key('buyer_comparison_tab'),
          padding: EdgeInsets.fromLTRB(hPad, 10, hPad, 118),
          children: [
            // Top header bar
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        isArabic
                            ? 'مقارنة الخيارات (${compared.length} / 3)'
                            : 'Compare Options (${compared.length} / 3)',
                        style: TextStyle(
                          fontSize: m.titleSize + 1,
                          fontWeight: FontWeight.w700,
                          color: BuyerJourneyTheme.textPrimary(context),
                        ),
                      ),
                      Text(
                        isArabic
                            ? 'مقارنة واضحة للسعر، الموقع، المواصفات، وحالة الاهتمام'
                            : 'Side-by-side price, location, specs, and status',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: m.metaSize,
                          color: BuyerJourneyTheme.textMuted(context),
                        ),
                      ),
                    ],
                  ),
                ),
                TextButton(
                  onPressed: notifier.clearComparison,
                  child: Text(
                    isArabic ? 'مسح الكل' : 'Clear',
                    style: const TextStyle(
                      color: Color(0xFFEF4444),
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),

            // Horizontal scrollable comparison columns (adaptive width)
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: compared.map((item) {
                  return Container(
                    width: colWidth,
                    margin: const EdgeInsetsDirectional.only(end: 10),
                    padding: EdgeInsets.all(m.cardPadding),
                    decoration: BuyerJourneyTheme.cardDecoration(
                      context,
                      radius: 14,
                    ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: item.accentColor.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            isArabic ? item.categoryNameAr : item.categoryNameEn,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: item.accentColor,
                            ),
                          ),
                        ),
                        const Spacer(),
                        InkWell(
                          onTap: () => notifier.toggleCompare(item.id),
                          borderRadius: BorderRadius.circular(8),
                          child: Icon(
                            Icons.close_rounded,
                            size: 18,
                            color: BuyerJourneyTheme.textMuted(context),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      item.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        height: 1.35,
                        color: BuyerJourneyTheme.textPrimary(context),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      formatEgpPrice(item.price, isArabic: isArabic),
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: BuyerJourneyTheme.priceColor(context),
                      ),
                    ),
                    const SizedBox(height: 12),
                    _CompareRow(
                      label: isArabic ? 'الحالة' : 'Status',
                      value: item.interestStatus?.label(isArabic: isArabic) ??
                          BuyerInterestStatus.unclassifiedLabel(
                            isArabic: isArabic,
                          ),
                      valueColor: item.interestStatus?.color ??
                          const Color(0xFF64748B),
                    ),
                    _CompareRow(
                      label: isArabic ? 'الموقع' : 'Location',
                      value: item.locationLabelAr,
                    ),
                    _CompareRow(
                      label: isArabic ? 'الحالة الفنية' : 'Condition',
                      value: item.conditionAr,
                    ),
                    _CompareRow(
                      label: isArabic ? 'البائع' : 'Seller',
                      value: item.isVerifiedSeller
                          ? '${item.sellerName} ✓'
                          : item.sellerName,
                    ),
                    _CompareRow(
                      label: isArabic ? 'المشاهدات / الحفظ' : 'Views / Saves',
                      value: '${item.viewsCount} / ${item.favoritesCount}',
                    ),
                    if (specKeys.isNotEmpty) ...[
                      Divider(
                        height: 18,
                        color: BuyerJourneyTheme.border(context),
                      ),
                      ...specKeys.map(
                        (k) => _CompareRow(
                          label: k,
                          value: item.specs[k] ?? '—',
                        ),
                      ),
                    ],
                  ],
                ),
              );
            }).toList(growable: false),
          ),
        ),

        if (compared.length < 3) ...[
          const SizedBox(height: 14),
          OutlinedButton.icon(
            onPressed: () => notifier.setSection(BuyerJourneySection.saved),
            style: OutlinedButton.styleFrom(
              foregroundColor: BuyerJourneyTheme.accentBlue(context),
              side: BorderSide(color: BuyerJourneyTheme.border(context)),
              padding: const EdgeInsets.symmetric(vertical: 11),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            icon: const Icon(Icons.add_rounded, size: 18),
            label: Text(
              isArabic
                  ? 'إضافة إعلان آخر للمقارنة (حتى ٣ إعلانات)'
                  : 'Add another listing to compare (up to 3)',
              style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
            ),
          ),
        ],
          ],
        );
      },
    );
  }
}

class _CompareRow extends StatelessWidget {
  final String label;
  final String value;
  final Color? valueColor;

  const _CompareRow({
    required this.label,
    required this.value,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 82,
            child: Text(
              label,
              style: TextStyle(
                fontSize: 11.5,
                color: BuyerJourneyTheme.textMuted(context),
              ),
            ),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              value,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: valueColor ?? BuyerJourneyTheme.textPrimary(context),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
