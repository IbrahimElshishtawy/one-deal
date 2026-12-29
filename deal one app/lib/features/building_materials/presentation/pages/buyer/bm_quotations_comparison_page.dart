import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:market_space/features/activity_hub/application/providers/rfq_provider.dart';
import 'package:market_space/features/building_materials/presentation/pages/building_materials_rfq_quotations_page.dart';
import 'package:market_space/features/building_materials/presentation/widgets/bm_buyer_page_shell.dart';
import 'package:market_space/features/construction_electrical/presentation/theme/materials_dark_tokens.dart';

/// Page 8/23 — Quotations Comparison Page (side-by-side comparison of RFQ offers)
class BuildingMaterialsQuotationsComparisonPage extends ConsumerWidget {
  const BuildingMaterialsQuotationsComparisonPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rfqState = ref.watch(rfqProvider);

    return BmBuyerPageScaffold(
      title: 'مقارنة عروض الأسعار',
      subtitle: 'قارن عروض الموردين حسب السعر والكميات وحالة الطلب',
      body: rfqState.items.when(
        loading: () => const BmLoadingView(),
        error: (_, _) => BmErrorState(
          message: 'تعذر تحميل عروض الأسعار للمقارنة.',
          onRetry: () => ref.read(rfqProvider.notifier).loadRfqs(refresh: true),
        ),
        data: (rfqs) {
          final comparable = rfqs.where((r) => r.quotationsCount > 0).toList();
          if (comparable.isEmpty) {
            return const BmEmptyState(
              icon: Icons.compare_arrows_rounded,
              title: 'لا توجد عروض كافية للمقارنة حالياً',
              subtitle:
                  'عند استلام عروض أسعار من الموردين على طلباتك ستظهر هنا للمقارنة المباشرة.',
            );
          }

          return RefreshIndicator(
            color: MaterialsDarkTokens.amber,
            onRefresh: () =>
                ref.read(rfqProvider.notifier).loadRfqs(refresh: true),
            child: ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: comparable.length,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (_, idx) {
                final rfq = comparable[idx];
                return BmSurfaceCard(
                  onTap: () {
                    Navigator.of(context, rootNavigator: true).push(
                      MaterialPageRoute(
                        builder: (_) => BuildingMaterialsRfqQuotationsPage(
                          rfqId: rfq.id,
                          initialRfq: rfq,
                        ),
                      ),
                    );
                  },
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              rfq.title,
                              style: const TextStyle(
                                color: MaterialsDarkTokens.textPrimary,
                                fontWeight: FontWeight.w800,
                                fontSize: 15,
                              ),
                            ),
                          ),
                          BmStatusBadge(
                            label: '${rfq.quotationsCount} عروض للمقارنة',
                            color: Colors.greenAccent,
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: BmKpiTile(
                              label: 'البنود المطلوبة',
                              value: '${rfq.requestedItemsCount}',
                              icon: Icons.checklist_rounded,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: BmKpiTile(
                              label: 'العروض المستلمة',
                              value: '${rfq.quotationsCount}',
                              icon: Icons.local_offer_outlined,
                              accentColor: Colors.greenAccent,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton.icon(
                          style: FilledButton.styleFrom(
                            backgroundColor: MaterialsDarkTokens.amber,
                            foregroundColor: Colors.black,
                          ),
                          onPressed: () {
                            Navigator.of(context, rootNavigator: true).push(
                              MaterialPageRoute(
                                builder: (_) =>
                                    BuildingMaterialsRfqQuotationsPage(
                                      rfqId: rfq.id,
                                      initialRfq: rfq,
                                    ),
                              ),
                            );
                          },
                          icon: const Icon(Icons.compare_rounded, size: 18),
                          label: const Text(
                            'فتح جدول المقارنة واختيار العرض',
                            style: TextStyle(fontWeight: FontWeight.w800),
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}
