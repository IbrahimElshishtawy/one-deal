import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:market_space/core/routing/route_names.dart';
import 'package:market_space/features/activity_hub/application/providers/rfq_provider.dart';
import 'package:market_space/features/building_materials/presentation/pages/building_materials_rfq_quotations_page.dart';
import 'package:market_space/features/building_materials/presentation/widgets/bm_buyer_page_shell.dart';
import 'package:market_space/features/construction_electrical/presentation/theme/materials_dark_tokens.dart';

/// Page 7/23 — Received Quotations Page (wired to live `/rfqs` & quotations)
class BuildingMaterialsReceivedQuotationsPage extends ConsumerStatefulWidget {
  const BuildingMaterialsReceivedQuotationsPage({super.key});

  @override
  ConsumerState<BuildingMaterialsReceivedQuotationsPage> createState() =>
      _BuildingMaterialsReceivedQuotationsPageState();
}

class _BuildingMaterialsReceivedQuotationsPageState
    extends ConsumerState<BuildingMaterialsReceivedQuotationsPage> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final rfqState = ref.watch(rfqProvider);

    return BmBuyerPageScaffold(
      title: 'عروض الأسعار المستلمة',
      subtitle: 'استعراض وقبول عروض الموردين على طلبات التسعير الخاصة بك',
      actions: [
        IconButton(
          tooltip: 'مقارنة العروض',
          icon: const Icon(Icons.compare_arrows_rounded),
          onPressed: () =>
              context.push(RouteNames.bmBuyerQuotationsComparison),
        ),
      ],
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: BmSearchBar(
              hintText: 'ابحث بعنوان الطلب أو المشروع...',
              onChanged: (v) => setState(() => _query = v.trim()),
            ),
          ),
          Expanded(
            child: rfqState.items.when(
              loading: () => const BmLoadingView(),
              error: (_, _) => BmErrorState(
                message: 'تعذر تحميل عروض الأسعار المستلمة.',
                onRetry: () =>
                    ref.read(rfqProvider.notifier).loadRfqs(refresh: true),
              ),
              data: (rfqs) {
                final withQuotes = rfqs.where((r) {
                  final matchQ = _query.isEmpty || r.title.contains(_query);
                  return matchQ;
                }).toList();

                if (withQuotes.isEmpty) {
                  return BmEmptyState(
                    icon: Icons.request_quote_outlined,
                    title: 'لا توجد عروض أسعار مستلمة بعد',
                    subtitle:
                        'أنشئ طلب تسعير لمشروعك لتصلك عروض الموردين المعتمدين.',
                    actionLabel: 'الانتقال لطلبات التسعير',
                    onAction: () => context.push(RouteNames.buildingMaterialsRfq),
                  );
                }

                return RefreshIndicator(
                  color: MaterialsDarkTokens.amber,
                  onRefresh: () =>
                      ref.read(rfqProvider.notifier).loadRfqs(refresh: true),
                  child: ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                    itemCount: withQuotes.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (_, idx) {
                      final rfq = withQuotes[idx];
                      return BmSurfaceCard(
                        onTap: () {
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
                                      fontSize: 14.5,
                                    ),
                                  ),
                                ),
                                BmStatusBadge(
                                  label: '${rfq.quotationsCount} عرض',
                                  color: rfq.quotationsCount > 0
                                      ? Colors.greenAccent
                                      : MaterialsDarkTokens.amber,
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'عدد البنود: ${rfq.requestedItemsCount} • الحالة: ${rfq.status.name}',
                              style: const TextStyle(
                                color: MaterialsDarkTokens.textSecondary,
                                fontSize: 12.5,
                              ),
                            ),
                            const SizedBox(height: 8),
                            const Row(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                Text(
                                  'عرض العروض والموافقة',
                                  style: TextStyle(
                                    color: MaterialsDarkTokens.amber,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 12.5,
                                  ),
                                ),
                                SizedBox(width: 4),
                                Icon(
                                  Icons.chevron_left_rounded,
                                  color: MaterialsDarkTokens.amber,
                                  size: 18,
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
