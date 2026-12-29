import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:market_space/core/routing/route_names.dart';
import 'package:market_space/features/building_materials/application/providers/bm_buyer_providers.dart';
import 'package:market_space/features/building_materials/presentation/widgets/bm_buyer_page_shell.dart';
import 'package:market_space/features/construction_electrical/presentation/theme/materials_dark_tokens.dart';

/// Page 17/23 — Building Materials Price Index Page (live `/market-prices/building-materials`)
class BuildingMaterialsPriceIndexPage extends ConsumerStatefulWidget {
  const BuildingMaterialsPriceIndexPage({super.key});

  @override
  ConsumerState<BuildingMaterialsPriceIndexPage> createState() =>
      _BuildingMaterialsPriceIndexPageState();
}

class _BuildingMaterialsPriceIndexPageState
    extends ConsumerState<BuildingMaterialsPriceIndexPage> {
  String _query = '';
  String _trendFilter = 'ALL';

  @override
  Widget build(BuildContext context) {
    final pricesAsync = ref.watch(bmMarketPricesProvider);

    return BmBuyerPageScaffold(
      title: 'مؤشر أسعار مواد البناء',
      subtitle: 'الأسعار الاسترشادية اليومية واتجاهات السوق المحدثة',
      actions: [
        IconButton(
          tooltip: 'سجل تغير الأسعار',
          icon: const Icon(Icons.history_toggle_off_rounded),
          onPressed: () => context.push(RouteNames.bmBuyerPriceHistory),
        ),
      ],
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
            child: BmSearchBar(
              hintText: 'ابحث باسم المادة (حديد، أسمنت، كابلات...)',
              onChanged: (v) => setState(() => _query = v.trim()),
            ),
          ),
          SizedBox(
            height: 46,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              children: [
                for (final (code, label) in const [
                  ('ALL', 'الكل'),
                  ('up', 'مرتفع'),
                  ('down', 'منخفض'),
                  ('stable', 'مستقر'),
                ]) ...[
                  ChoiceChip(
                    label: Text(label),
                    selected: _trendFilter == code,
                    selectedColor: MaterialsDarkTokens.amber,
                    labelStyle: TextStyle(
                      color: _trendFilter == code
                          ? Colors.black
                          : MaterialsDarkTokens.textPrimary,
                      fontWeight: FontWeight.w700,
                      fontSize: 12,
                    ),
                    onSelected: (_) => setState(() => _trendFilter = code),
                  ),
                  const SizedBox(width: 8),
                ],
              ],
            ),
          ),
          Expanded(
            child: pricesAsync.when(
              loading: () => const BmLoadingView(),
              error: (_, _) => BmErrorState(
                message: 'تعذر تحميل مؤشر أسعار مواد البناء.',
                onRetry: () => ref.invalidate(bmMarketPricesProvider),
              ),
              data: (items) {
                final filtered = items.where((item) {
                  final matchTrend =
                      _trendFilter == 'ALL' || item.trend == _trendFilter;
                  final matchQ =
                      _query.isEmpty ||
                      item.nameAr.contains(_query) ||
                      item.nameEn.toLowerCase().contains(_query.toLowerCase());
                  return matchTrend && matchQ;
                }).toList();

                if (filtered.isEmpty) {
                  return const BmEmptyState(
                    icon: Icons.show_chart_rounded,
                    title: 'لا توجد بيانات أسعار مطابقة',
                    subtitle: 'جرب تغيير الفلتر أو كلمة البحث.',
                  );
                }

                return RefreshIndicator(
                  color: MaterialsDarkTokens.amber,
                  onRefresh: () async => ref.invalidate(bmMarketPricesProvider),
                  child: ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                    itemCount: filtered.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (_, idx) {
                      final entry = filtered[idx];
                      final isUp = entry.trend == 'up';
                      final isDown = entry.trend == 'down';
                      final trendColor = isUp
                          ? Colors.redAccent
                          : isDown
                          ? Colors.greenAccent
                          : MaterialsDarkTokens.textSecondary;
                      final trendIcon = isUp
                          ? Icons.trending_up_rounded
                          : isDown
                          ? Icons.trending_down_rounded
                          : Icons.trending_flat_rounded;

                      return BmSurfaceCard(
                        onTap: () => context.push(
                          '${RouteNames.bmBuyerPriceHistory}?key=${entry.key}',
                        ),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: trendColor.withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Icon(trendIcon, color: trendColor),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    entry.nameAr,
                                    style: const TextStyle(
                                      color: MaterialsDarkTokens.textPrimary,
                                      fontWeight: FontWeight.w800,
                                      fontSize: 14.5,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    entry.unitAr,
                                    style: const TextStyle(
                                      color: MaterialsDarkTokens.textSecondary,
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text(
                                  '${entry.price.toStringAsFixed(0)} ${entry.currency}',
                                  style: const TextStyle(
                                    color: MaterialsDarkTokens.amber,
                                    fontWeight: FontWeight.w800,
                                    fontSize: 15,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  '${entry.changePercent > 0 ? '+' : ''}${entry.changePercent.toStringAsFixed(1)}%',
                                  style: TextStyle(
                                    color: trendColor,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
