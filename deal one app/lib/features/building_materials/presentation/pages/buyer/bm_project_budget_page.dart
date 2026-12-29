import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:market_space/features/building_materials/application/providers/bm_buyer_providers.dart';
import 'package:market_space/features/building_materials/domain/entities/bm_buyer_entities.dart';
import 'package:market_space/features/building_materials/presentation/widgets/bm_buyer_page_shell.dart';
import 'package:market_space/features/construction_electrical/presentation/theme/materials_dark_tokens.dart';
import 'package:market_space/features/orders/application/providers/orders_providers.dart';

/// Page 14/23 — Project Budget Page (Allocated vs Spent vs Remaining)
class BuildingMaterialsProjectBudgetPage extends ConsumerStatefulWidget {
  const BuildingMaterialsProjectBudgetPage({super.key});

  @override
  ConsumerState<BuildingMaterialsProjectBudgetPage> createState() =>
      _BuildingMaterialsProjectBudgetPageState();
}

class _BuildingMaterialsProjectBudgetPageState
    extends ConsumerState<BuildingMaterialsProjectBudgetPage> {
  @override
  void initState() {
    super.initState();
    Future.microtask(
      () => ref.read(buyerOrdersNotifierProvider.notifier).load(),
    );
  }

  Future<void> _addBudgetTarget() async {
    final titleCtrl = TextEditingController();
    final amountCtrl = TextEditingController();

    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: MaterialsDarkTokens.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            16,
            16,
            16,
            MediaQuery.viewInsetsOf(ctx).bottom + 20,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'تحديد ميزانية مشروع',
                style: TextStyle(
                  color: MaterialsDarkTokens.textPrimary,
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: titleCtrl,
                style: const TextStyle(color: MaterialsDarkTokens.textPrimary),
                decoration: const InputDecoration(
                  labelText: 'اسم المشروع *',
                  filled: true,
                  fillColor: MaterialsDarkTokens.canvas,
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: amountCtrl,
                keyboardType: TextInputType.number,
                style: const TextStyle(color: MaterialsDarkTokens.textPrimary),
                decoration: const InputDecoration(
                  labelText: 'الميزانية المخصصة (ج.م) *',
                  filled: true,
                  fillColor: MaterialsDarkTokens.canvas,
                ),
              ),
              const SizedBox(height: 14),
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: MaterialsDarkTokens.amber,
                  foregroundColor: Colors.black,
                ),
                onPressed: () {
                  if (titleCtrl.text.trim().isEmpty) return;
                  Navigator.of(ctx).pop(true);
                },
                child: const Text(
                  'حفظ الميزانية',
                  style: TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
            ],
          ),
        ),
      ),
    );

    if (saved == true && mounted) {
      await ref
          .read(bmBudgetTargetsProvider.notifier)
          .upsert(
            BmProjectBudgetTarget(
              projectId: 'proj_${DateTime.now().millisecondsSinceEpoch}',
              projectTitle: titleCtrl.text.trim(),
              allocatedBudget: double.tryParse(amountCtrl.text.trim()) ?? 0,
            ),
          );
    }
  }

  @override
  Widget build(BuildContext context) {
    final budgetsAsync = ref.watch(bmBudgetTargetsProvider);
    final ordersAsync = ref.watch(buyerOrdersNotifierProvider);
    final boqAsync = ref.watch(bmBoqItemsProvider);

    final totalSpent = (ordersAsync.valueOrNull ?? const []).fold<double>(
      0,
      (sum, o) => o.status.toUpperCase().contains('CANCEL')
          ? sum
          : sum + (double.tryParse(o.totalAmount) ?? 0),
    );
    final boqEstimate = (boqAsync.valueOrNull ?? const []).fold<double>(
      0,
      (sum, b) => sum + b.lineTotal,
    );

    return BmBuyerPageScaffold(
      title: 'ميزانية المشروع',
      subtitle: 'متابعة الميزانية المخصصة والمصروفات الفعلية والمتبقي',
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: MaterialsDarkTokens.amber,
        foregroundColor: Colors.black,
        onPressed: _addBudgetTarget,
        icon: const Icon(Icons.add_rounded),
        label: const Text(
          'إضافة ميزانية',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
      body: budgetsAsync.when(
        loading: () => const BmLoadingView(),
        error: (_, _) => BmErrorState(
          message: 'تعذر تحميل بيانات الميزانية.',
          onRetry: () => ref.invalidate(bmBudgetTargetsProvider),
        ),
        data: (targets) {
          final totalAllocated = targets.fold<double>(
            0,
            (sum, t) => sum + t.allocatedBudget,
          );
          final remaining = (totalAllocated - totalSpent).clamp(
            0,
            double.infinity,
          );
          final ratio = totalAllocated > 0
              ? (totalSpent / totalAllocated).clamp(0.0, 1.0)
              : 0.0;

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 96),
            children: [
              Row(
                children: [
                  Expanded(
                    child: BmKpiTile(
                      label: 'المخصص',
                      value: '${totalAllocated.toStringAsFixed(0)} ج.م',
                      icon: Icons.account_balance_outlined,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: BmKpiTile(
                      label: 'المصروف الفعلي',
                      value: '${totalSpent.toStringAsFixed(0)} ج.م',
                      icon: Icons.payments_outlined,
                      accentColor: Colors.orangeAccent,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: BmKpiTile(
                      label: 'المتبقي',
                      value: '${remaining.toStringAsFixed(0)} ج.م',
                      icon: Icons.savings_outlined,
                      accentColor: Colors.greenAccent,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              BmSurfaceCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'نسبة استهلاك الميزانية',
                          style: TextStyle(
                            color: MaterialsDarkTokens.textPrimary,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          '${(ratio * 100).toStringAsFixed(0)}%',
                          style: const TextStyle(
                            color: MaterialsDarkTokens.amber,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    LinearProgressIndicator(
                      value: ratio,
                      minHeight: 8,
                      borderRadius: BorderRadius.circular(8),
                      backgroundColor: MaterialsDarkTokens.canvas,
                      color: ratio > 0.9
                          ? Colors.redAccent
                          : MaterialsDarkTokens.amber,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'تقدير بنود BOQ الحالية: ${boqEstimate.toStringAsFixed(0)} ج.م',
                      style: const TextStyle(
                        color: MaterialsDarkTokens.textSecondary,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              if (targets.isEmpty)
                BmEmptyState(
                  icon: Icons.pie_chart_outline_rounded,
                  title: 'لم يتم تعيين ميزانية مشروع بعد',
                  subtitle:
                      'أضف ميزانية لمشروعك لمتابعة الصرف الفعلي مقارنة بالمخطط.',
                  actionLabel: 'تعيين ميزانية',
                  onAction: _addBudgetTarget,
                )
              else
                for (final t in targets) ...[
                  BmSurfaceCard(
                    child: Row(
                      children: [
                        const Icon(
                          Icons.folder_special_outlined,
                          color: MaterialsDarkTokens.amber,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            t.projectTitle,
                            style: const TextStyle(
                              color: MaterialsDarkTokens.textPrimary,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        Text(
                          '${t.allocatedBudget.toStringAsFixed(0)} ${t.currency}',
                          style: const TextStyle(
                            color: MaterialsDarkTokens.amber,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                ],
            ],
          );
        },
      ),
    );
  }
}
