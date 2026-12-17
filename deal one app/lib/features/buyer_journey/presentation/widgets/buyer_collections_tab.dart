import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:market_space/features/buyer_journey/application/providers/buyer_journey_provider.dart';
import 'package:market_space/features/buyer_journey/presentation/theme/buyer_journey_theme.dart';
import 'package:market_space/features/buyer_journey/presentation/theme/buyer_responsive_metrics.dart';
import 'package:market_space/features/buyer_journey/presentation/widgets/buyer_journey_states.dart';
import 'package:market_space/features/buyer_journey/presentation/widgets/buyer_listing_sheets.dart';
import 'package:market_space/features/listings/presentation/widgets/deal_one_listing_card.dart'
    show formatEgpPrice;

/// Buyer Journey Center — Tab 3: Collections Preview & Management.
class BuyerCollectionsTab extends ConsumerWidget {
  const BuyerCollectionsTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(buyerJourneyProvider);
    final notifier = ref.read(buyerJourneyProvider.notifier);
    final isArabic = Directionality.of(context) == TextDirection.rtl;

    final m = BuyerResponsiveMetrics.of(context);
    final hPad = m.pageHorizontalPadding;

    return ListView(
      key: const Key('buyer_collections_tab'),
      padding: EdgeInsets.fromLTRB(hPad, 10, hPad, 118),
      children: [
        // Header + Create Collection action
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    isArabic ? 'مجموعات المشتري' : 'Buyer Collections',
                    style: TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w700,
                      color: BuyerJourneyTheme.textPrimary(context),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    isArabic
                        ? 'رتّب إعلاناتك المحفوظة حسب مشروعك أو هدف الشراء'
                        : 'Organize saved listings by purchase goal',
                    style: TextStyle(
                      fontSize: 12,
                      color: BuyerJourneyTheme.textMuted(context),
                    ),
                  ),
                ],
              ),
            ),
            FilledButton.icon(
              key: const Key('buyer_create_collection_btn'),
              onPressed: () async {
                final created = await showCreateCollectionDialog(context);
                if (created != null) {
                  notifier.createCollection(
                    nameAr: created.name,
                    descriptionAr: created.description,
                  );
                }
              },
              style: FilledButton.styleFrom(
                backgroundColor: BuyerJourneyTheme.navyPrimary,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              icon: const Icon(Icons.add_rounded, size: 18),
              label: Text(
                isArabic ? 'مجموعة جديدة' : 'New List',
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        if (state.collections.isEmpty)
          BuyerEmptyStateView(
            icon: Icons.folder_open_rounded,
            title: isArabic ? 'لا توجد مجموعات بعد' : 'No collections yet',
            description: isArabic
                ? 'أنشئ مجموعتك الأولى لتنظيم الإعلانات المتشابهة.'
                : 'Create your first collection to organize saved listings.',
          )
        else
          ...state.collections.map((col) {
            final colListings = state.listingsInCollection(col.id);
            final totalValue = colListings.fold<double>(
              0,
              (sum, item) => sum + item.price,
            );

            return Padding(
              padding: EdgeInsets.only(bottom: m.cardGap),
              child: InkWell(
                onTap: () => notifier.setCollectionFilter(col.id),
                borderRadius: BorderRadius.circular(14),
                child: Container(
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
                            width: 42,
                            height: 42,
                            decoration: BoxDecoration(
                              color: col.accentColor.withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Icon(
                              col.icon,
                              color: col.accentColor,
                              size: 22,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  col.title(isArabic: isArabic),
                                  style: TextStyle(
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.w700,
                                    color:
                                        BuyerJourneyTheme.textPrimary(context),
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  col.descriptionAr,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: BuyerJourneyTheme.textMuted(context),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: col.accentColor.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              isArabic
                                  ? '${colListings.length} إعلانات'
                                  : '${colListings.length} items',
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                                color: col.accentColor,
                              ),
                            ),
                          ),
                        ],
                      ),
                      if (colListings.isNotEmpty) ...[
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: BuyerJourneyTheme.surfaceElevated(context),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Column(
                            children: [
                              ...colListings.take(2).map(
                                (item) => Padding(
                                  padding: const EdgeInsets.only(bottom: 6),
                                  child: Row(
                                    children: [
                                      Container(
                                        width: 6,
                                        height: 6,
                                        decoration: BoxDecoration(
                                          color: item.interestStatus?.color ??
                                              const Color(0xFF64748B),
                                          shape: BoxShape.circle,
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Text(
                                          item.title,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: BuyerJourneyTheme.textPrimary(
                                              context,
                                            ),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Text(
                                        formatEgpPrice(
                                          item.price,
                                          isArabic: isArabic,
                                        ),
                                        style: TextStyle(
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w700,
                                          color: BuyerJourneyTheme.priceColor(
                                            context,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              Divider(
                                height: 10,
                                color: BuyerJourneyTheme.border(context),
                              ),
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      isArabic
                                          ? 'إجمالي القيمة التقديرية'
                                          : 'Estimated total',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        color: BuyerJourneyTheme.textMuted(
                                          context,
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Flexible(
                                    child: Text(
                                      formatEgpPrice(
                                        totalValue,
                                        isArabic: isArabic,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w800,
                                        color: BuyerJourneyTheme.textPrimary(
                                          context,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            );
          }),
      ],
    );
  }
}
