import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:market_space/features/building_materials/application/providers/bm_buyer_providers.dart';
import 'package:market_space/features/building_materials/presentation/widgets/bm_buyer_page_shell.dart';
import 'package:market_space/features/construction_electrical/presentation/theme/materials_dark_tokens.dart';

/// Page 19/23 — Price History Page (wired to live `/market-prices/building-materials/history`)
class BuildingMaterialsPriceHistoryPage extends ConsumerStatefulWidget {
  final String? initialMaterialKey;

  const BuildingMaterialsPriceHistoryPage({super.key, this.initialMaterialKey});

  @override
  ConsumerState<BuildingMaterialsPriceHistoryPage> createState() =>
      _BuildingMaterialsPriceHistoryPageState();
}

class _BuildingMaterialsPriceHistoryPageState
    extends ConsumerState<BuildingMaterialsPriceHistoryPage> {
  String? _selectedKey;

  @override
  void initState() {
    super.initState();
    _selectedKey = widget.initialMaterialKey;
  }

  @override
  Widget build(BuildContext context) {
    final pricesAsync = ref.watch(bmMarketPricesProvider);
    final historyAsync = ref.watch(bmPriceHistoryProvider(_selectedKey));

    return BmBuyerPageScaffold(
      title: 'سجل تغير الأسعار',
      subtitle: 'التاريخ السعري لمواد البناء الأساسية وتحركات السوق',
      body: Column(
        children: [
          if (pricesAsync.valueOrNull != null)
            SizedBox(
              height: 48,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                children: [
                  ChoiceChip(
                    label: const Text('جميع المواد'),
                    selected: _selectedKey == null,
                    selectedColor: MaterialsDarkTokens.amber,
                    labelStyle: TextStyle(
                      color: _selectedKey == null
                          ? Colors.black
                          : MaterialsDarkTokens.textPrimary,
                      fontWeight: FontWeight.w700,
                      fontSize: 12,
                    ),
                    onSelected: (_) => setState(() => _selectedKey = null),
                  ),
                  const SizedBox(width: 8),
                  for (final m in pricesAsync.valueOrNull!) ...[
                    ChoiceChip(
                      label: Text(m.nameAr),
                      selected: _selectedKey == m.key,
                      selectedColor: MaterialsDarkTokens.amber,
                      labelStyle: TextStyle(
                        color: _selectedKey == m.key
                            ? Colors.black
                            : MaterialsDarkTokens.textPrimary,
                        fontWeight: FontWeight.w700,
                        fontSize: 12,
                      ),
                      onSelected: (_) => setState(() => _selectedKey = m.key),
                    ),
                    const SizedBox(width: 8),
                  ],
                ],
              ),
            ),
          Expanded(
            child: historyAsync.when(
              loading: () => const BmLoadingView(),
              error: (_, _) => BmErrorState(
                message: 'تعذر تحميل سجل تغير الأسعار.',
                onRetry: () =>
                    ref.invalidate(bmPriceHistoryProvider(_selectedKey)),
              ),
              data: (snapshots) {
                if (snapshots.isEmpty) {
                  return const BmEmptyState(
                    icon: Icons.history_toggle_off_rounded,
                    title: 'لا توجد لقطات تاريخية مسجلة',
                    subtitle: 'ستظهر التحديثات التاريخية للأسعار هنا تلقائياً.',
                  );
                }

                return RefreshIndicator(
                  color: MaterialsDarkTokens.amber,
                  onRefresh: () async =>
                      ref.invalidate(bmPriceHistoryProvider(_selectedKey)),
                  child: ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: snapshots.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 12),
                    itemBuilder: (_, idx) {
                      final snap = snapshots[idx];
                      final dateLabel = snap.recordedAt.length >= 10
                          ? snap.recordedAt.substring(0, 10)
                          : snap.recordedAt;
                      return BmSurfaceCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                const Icon(
                                  Icons.calendar_today_outlined,
                                  size: 15,
                                  color: MaterialsDarkTokens.amber,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  'تحديث بتاريخ $dateLabel',
                                  style: const TextStyle(
                                    color: MaterialsDarkTokens.amber,
                                    fontWeight: FontWeight.w800,
                                    fontSize: 13,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            for (final item in snap.items) ...[
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 4,
                                ),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        item.nameAr,
                                        style: const TextStyle(
                                          color:
                                              MaterialsDarkTokens.textPrimary,
                                          fontWeight: FontWeight.w700,
                                          fontSize: 13.5,
                                        ),
                                      ),
                                    ),
                                    Text(
                                      '${item.price.toStringAsFixed(0)} ${item.currency}',
                                      style: const TextStyle(
                                        color: MaterialsDarkTokens.textPrimary,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      '${item.changePercent > 0 ? '+' : ''}${item.changePercent.toStringAsFixed(1)}%',
                                      style: TextStyle(
                                        color: item.changePercent > 0
                                            ? Colors.redAccent
                                            : item.changePercent < 0
                                            ? Colors.greenAccent
                                            : MaterialsDarkTokens.textSecondary,
                                        fontWeight: FontWeight.w700,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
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
