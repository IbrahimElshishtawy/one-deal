import 'dart:async';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import 'package:market_space/features/construction_electrical/domain/entities/materials_home_entities.dart';
import 'package:market_space/features/construction_electrical/presentation/theme/materials_dark_tokens.dart';

/// Module 2: Live Daily Market Prices Ticker Strip ("أسعار السوق اليوم").
///
/// - Slim horizontal scrollable strip (`#14171C`) with subtle top/bottom border.
/// - Green up-arrow / red down-arrow indicators & `FontFeature.tabularFigures()`.
/// - Tapping an item opens a daily prices detail bottom sheet or filters by category.
class MarketPriceTickerBar extends StatefulWidget {
  final List<MarketPriceTickerItem> items;
  final ValueChanged<MarketPriceTickerItem>? onItemTap;

  const MarketPriceTickerBar({
    super.key,
    required this.items,
    this.onItemTap,
  });

  @override
  State<MarketPriceTickerBar> createState() => _MarketPriceTickerBarState();
}

class _MarketPriceTickerBarState extends State<MarketPriceTickerBar> {
  final ScrollController _scrollController = ScrollController();
  Timer? _autoScrollTimer;

  @override
  void initState() {
    super.initState();
    _autoScrollTimer = Timer.periodic(const Duration(milliseconds: 50), (_) {
      if (!_scrollController.hasClients) return;
      final maxExtent = _scrollController.position.maxScrollExtent;
      if (maxExtent <= 0) return;
      final next = _scrollController.offset + 1.2;
      if (next >= maxExtent) {
        _scrollController.jumpTo(0);
      } else {
        _scrollController.jumpTo(next);
      }
    });
  }

  @override
  void dispose() {
    _autoScrollTimer?.cancel();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final items = widget.items;
    if (items.isEmpty) return const SizedBox.shrink();
    final formatter = NumberFormat('#,##0', 'en_US');

    return RepaintBoundary(
      child: Container(
        height: 36,
        decoration: const BoxDecoration(
          color: MaterialsDarkTokens.tickerBackground,
          border: Border.symmetric(
            horizontal: BorderSide(color: MaterialsDarkTokens.borderSubtle),
          ),
        ),
        child: Row(
          children: [
            // Pinned label on Start (Right in RTL)
            Container(
              padding: const EdgeInsetsDirectional.fromSTEB(14, 0, 10, 0),
              decoration: const BoxDecoration(
                color: MaterialsDarkTokens.tickerBackground,
                border: BorderDirectional(
                  end: BorderSide(color: MaterialsDarkTokens.borderSubtle),
                ),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'أسعار السوق اليوم',
                    style: TextStyle(
                      color: MaterialsDarkTokens.textPrimary,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  SizedBox(width: 5),
                  Icon(
                    Icons.trending_up_rounded,
                    size: 14,
                    color: MaterialsDarkTokens.amber,
                  ),
                ],
              ),
            ),

            // Horizontally auto-scrolling live ticker items
            Expanded(
              child: ListView.separated(
                controller: _scrollController,
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 10),
                itemCount: items.length * 2,
                separatorBuilder: (_, _) => const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 8),
                  child: Center(
                    child: Text(
                      '•',
                      style: TextStyle(
                        color: MaterialsDarkTokens.border,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ),
                itemBuilder: (context, index) {
                  final item = items[index % items.length];
                  final isUp = item.trend == PriceTrend.up;
                  final isDown = item.trend == PriceTrend.down;
                  final trendColor = isUp
                      ? MaterialsDarkTokens.trendUp
                      : isDown
                          ? MaterialsDarkTokens.trendDown
                          : MaterialsDarkTokens.textMuted;
                  final trendSymbol = isUp ? '▲' : (isDown ? '▼' : '•');

                  return InkWell(
                    onTap: () {
                      if (widget.onItemTap != null) {
                        widget.onItemTap!(item);
                      } else {
                        showMarketPricesDetailSheet(context, items: items);
                      }
                    },
                    borderRadius: BorderRadius.circular(6),
                    child: Center(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              '${item.nameAr}: ',
                              style: const TextStyle(
                                color: MaterialsDarkTokens.textSecondary,
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            Text(
                              '${formatter.format(item.price)} ${item.currencyAr}/${item.unitAr}',
                              style: const TextStyle(
                                color: MaterialsDarkTokens.textPrimary,
                                fontSize: 11.5,
                                fontWeight: FontWeight.w800,
                                fontFeatures: [FontFeature.tabularFigures()],
                              ),
                            ),
                            const SizedBox(width: 4),
                            Text(
                              trendSymbol,
                              style: TextStyle(
                                color: trendColor,
                                fontSize: 9.5,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Bottom sheet displaying full daily market prices breakdown.
Future<void> showMarketPricesDetailSheet(
  BuildContext context, {
  required List<MarketPriceTickerItem> items,
  ValueChanged<String>? onCategoryFilterSelected,
}) {
  final formatter = NumberFormat('#,##0', 'en_US');
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: MaterialsDarkTokens.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (ctx) {
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 38,
                  height: 4,
                  decoration: BoxDecoration(
                    color: MaterialsDarkTokens.border,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              const Row(
                children: [
                  Icon(
                    Icons.show_chart_rounded,
                    color: MaterialsDarkTokens.amber,
                    size: 20,
                  ),
                  SizedBox(width: 8),
                  Text(
                    'مؤشر أسعار السوق اليوم',
                    style: TextStyle(
                      color: MaterialsDarkTokens.textPrimary,
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              const Text(
                'متوسط الأسعار الاسترشادية المحدثة يومياً في السوق المحلي',
                style: TextStyle(
                  color: MaterialsDarkTokens.textMuted,
                  fontSize: 12,
                ),
              ),
              const SizedBox(height: 14),
              ...items.map((item) {
                final isUp = item.trend == PriceTrend.up;
                final isDown = item.trend == PriceTrend.down;
                final trendColor = isUp
                    ? MaterialsDarkTokens.trendUp
                    : isDown
                        ? MaterialsDarkTokens.trendDown
                        : MaterialsDarkTokens.textMuted;
                return ListTile(
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 2,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  onTap: () {
                    Navigator.of(ctx).pop();
                    if (item.categorySlug != null &&
                        onCategoryFilterSelected != null) {
                      onCategoryFilterSelected(item.categorySlug!);
                    }
                  },
                  title: Text(
                    item.nameAr,
                    style: const TextStyle(
                      color: MaterialsDarkTokens.textPrimary,
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  subtitle: Text(
                    'لكل ${item.unitAr}',
                    style: const TextStyle(
                      color: MaterialsDarkTokens.textMuted,
                      fontSize: 11.5,
                    ),
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        '${formatter.format(item.price)} ج.م',
                        style: const TextStyle(
                          color: MaterialsDarkTokens.amber,
                          fontSize: 14,
                          fontWeight: FontWeight.w900,
                          fontFeatures: [FontFeature.tabularFigures()],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Icon(
                        isUp
                            ? Icons.arrow_drop_up_rounded
                            : isDown
                                ? Icons.arrow_drop_down_rounded
                                : Icons.remove_rounded,
                        color: trendColor,
                        size: 22,
                      ),
                    ],
                  ),
                );
              }),
            ],
          ),
        ),
      );
    },
  );
}
