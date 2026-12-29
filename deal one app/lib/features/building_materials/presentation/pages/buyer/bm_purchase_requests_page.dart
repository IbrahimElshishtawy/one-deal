import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:market_space/core/routing/route_names.dart';
import 'package:market_space/features/building_materials/application/providers/bm_buyer_providers.dart';
import 'package:market_space/features/building_materials/presentation/pages/create_building_materials_rfq_page.dart';
import 'package:market_space/features/building_materials/presentation/widgets/bm_buyer_page_shell.dart';
import 'package:market_space/features/construction_electrical/presentation/theme/materials_dark_tokens.dart';

/// Page 6/23 — Purchase Requests Page (wired to `/purchase-requests/my` + RFQ creation)
class BuildingMaterialsPurchaseRequestsPage extends ConsumerStatefulWidget {
  const BuildingMaterialsPurchaseRequestsPage({super.key});

  @override
  ConsumerState<BuildingMaterialsPurchaseRequestsPage> createState() =>
      _BuildingMaterialsPurchaseRequestsPageState();
}

class _BuildingMaterialsPurchaseRequestsPageState
    extends ConsumerState<BuildingMaterialsPurchaseRequestsPage> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final reqsAsync = ref.watch(bmPurchaseRequestsProvider);

    return BmBuyerPageScaffold(
      title: 'طلبات الشراء',
      subtitle: 'إنشاء ومتابعة طلبات الشراء المباشر والتسعير',
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: MaterialsDarkTokens.amber,
        foregroundColor: Colors.black,
        onPressed: () async {
          final created = await Navigator.of(context, rootNavigator: true)
              .push<bool>(
                MaterialPageRoute<bool>(
                  builder: (_) => const CreateBuildingMaterialsRfqPage(),
                ),
              );
          if (created == true) {
            ref.invalidate(bmPurchaseRequestsProvider);
          }
        },
        icon: const Icon(Icons.add_rounded),
        label: const Text(
          'طلب جديد',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: BmSearchBar(
              hintText: 'ابحث في طلبات الشراء...',
              onChanged: (v) => setState(() => _query = v.trim()),
            ),
          ),
          Expanded(
            child: reqsAsync.when(
              loading: () => const BmLoadingView(),
              error: (_, _) => BmErrorState(
                message: 'تعذر تحميل طلبات الشراء.',
                onRetry: () => ref.invalidate(bmPurchaseRequestsProvider),
              ),
              data: (items) {
                final filtered = _query.isEmpty
                    ? items
                    : items
                          .where(
                            (r) =>
                                r.title.contains(_query) ||
                                r.status.contains(_query),
                          )
                          .toList();
                if (filtered.isEmpty) {
                  return BmEmptyState(
                    icon: Icons.receipt_long_outlined,
                    title: 'لا توجد طلبات شراء حالياً',
                    subtitle:
                        'يمكنك إنشاء طلب تسعير أو طلب شراء جديد ومقارنة عروض الموردين.',
                    actionLabel: 'فتح مركز المعاملات',
                    onAction: () =>
                        context.push(RouteNames.buyerTransactionCenter),
                  );
                }
                return RefreshIndicator(
                  color: MaterialsDarkTokens.amber,
                  onRefresh: () async =>
                      ref.invalidate(bmPurchaseRequestsProvider),
                  child: ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
                    itemCount: filtered.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (_, idx) {
                      final req = filtered[idx];
                      final canCancel =
                          req.status.toUpperCase() == 'PENDING' ||
                          req.status.toUpperCase() == 'OPEN';
                      return BmSurfaceCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    req.title,
                                    style: const TextStyle(
                                      color: MaterialsDarkTokens.textPrimary,
                                      fontWeight: FontWeight.w800,
                                      fontSize: 14,
                                    ),
                                  ),
                                ),
                                BmStatusBadge(
                                  label: req.status,
                                  color: MaterialsDarkTokens.amber,
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'الكمية: ${req.quantity}${req.offeredPrice != null ? ' • السعر المقترح: ${req.offeredPrice!.toStringAsFixed(0)} ${req.currency}' : ''}',
                              style: const TextStyle(
                                color: MaterialsDarkTokens.textSecondary,
                                fontSize: 12.5,
                              ),
                            ),
                            if (canCancel) ...[
                              const SizedBox(height: 8),
                              Align(
                                alignment: Alignment.centerLeft,
                                child: TextButton.icon(
                                  style: TextButton.styleFrom(
                                    foregroundColor: Colors.redAccent,
                                  ),
                                  onPressed: () async {
                                    final ok = await showBmConfirmDialog(
                                      context,
                                      title: 'إلغاء طلب الشراء',
                                      message:
                                          'هل أنت متأكد من إلغاء هذا الطلب؟',
                                      confirmLabel: 'إلغاء الطلب',
                                      isDestructive: true,
                                    );
                                    if (ok) {
                                      await ref
                                          .read(bmBuyerRepositoryProvider)
                                          .cancelPurchaseRequest(req.id);
                                      ref.invalidate(
                                        bmPurchaseRequestsProvider,
                                      );
                                    }
                                  },
                                  icon: const Icon(
                                    Icons.cancel_outlined,
                                    size: 16,
                                  ),
                                  label: const Text('إلغاء الطلب'),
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
