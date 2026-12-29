import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:market_space/features/building_materials/application/providers/bm_buyer_providers.dart';
import 'package:market_space/features/building_materials/domain/entities/bm_buyer_entities.dart';
import 'package:market_space/features/building_materials/presentation/pages/create_building_materials_rfq_page.dart';
import 'package:market_space/features/building_materials/presentation/widgets/bm_buyer_page_shell.dart';
import 'package:market_space/features/construction_electrical/presentation/theme/materials_dark_tokens.dart';

/// Page 13/23 — Project BOQ Page (Add/Edit/Delete material line items + live totals)
class BuildingMaterialsProjectBoqPage extends ConsumerStatefulWidget {
  const BuildingMaterialsProjectBoqPage({super.key});

  @override
  ConsumerState<BuildingMaterialsProjectBoqPage> createState() =>
      _BuildingMaterialsProjectBoqPageState();
}

class _BuildingMaterialsProjectBoqPageState
    extends ConsumerState<BuildingMaterialsProjectBoqPage> {
  String _query = '';

  Future<void> _openItemEditor({BmBoqLineItem? existing}) async {
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final catCtrl = TextEditingController(
      text: existing?.category ?? 'حديد وأسمنت',
    );
    final unitCtrl = TextEditingController(text: existing?.unit ?? 'طن');
    final qtyCtrl = TextEditingController(
      text: existing != null ? existing.quantity.toString() : '1',
    );
    final priceCtrl = TextEditingController(
      text: existing != null ? existing.estimatedUnitPrice.toString() : '',
    );
    final notesCtrl = TextEditingController(text: existing?.notes ?? '');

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
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  existing == null ? 'إضافة بند BOQ جديد' : 'تعديل بند BOQ',
                  style: const TextStyle(
                    color: MaterialsDarkTokens.textPrimary,
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 12),
                _field(nameCtrl, 'اسم المادة / البند *'),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(child: _field(catCtrl, 'التصنيف')),
                    const SizedBox(width: 10),
                    Expanded(child: _field(unitCtrl, 'الوحدة (طن/متر/لفة)')),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: _field(
                        qtyCtrl,
                        'الكمية *',
                        keyboardType: TextInputType.number,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _field(
                        priceCtrl,
                        'السعر التقديري للوحدة *',
                        keyboardType: TextInputType.number,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                _field(notesCtrl, 'مواصفات / ملاحظات فنية'),
                const SizedBox(height: 14),
                FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: MaterialsDarkTokens.amber,
                    foregroundColor: Colors.black,
                  ),
                  onPressed: () {
                    if (nameCtrl.text.trim().isEmpty) return;
                    Navigator.of(ctx).pop(true);
                  },
                  child: const Text(
                    'حفظ البند',
                    style: TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    if (saved == true && mounted) {
      final item = BmBoqLineItem(
        id: existing?.id ?? 'boq_${DateTime.now().millisecondsSinceEpoch}',
        name: nameCtrl.text.trim(),
        category: catCtrl.text.trim(),
        unit: unitCtrl.text.trim(),
        quantity: double.tryParse(qtyCtrl.text.trim()) ?? 1,
        estimatedUnitPrice: double.tryParse(priceCtrl.text.trim()) ?? 0,
        notes: notesCtrl.text.trim(),
      );
      await ref.read(bmBoqItemsProvider.notifier).upsert(item);
    }
  }

  Widget _field(
    TextEditingController ctrl,
    String label, {
    TextInputType? keyboardType,
  }) {
    return TextField(
      controller: ctrl,
      keyboardType: keyboardType,
      style: const TextStyle(color: MaterialsDarkTokens.textPrimary),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(
          color: MaterialsDarkTokens.textSecondary,
          fontSize: 12.5,
        ),
        filled: true,
        fillColor: MaterialsDarkTokens.canvas,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final boqAsync = ref.watch(bmBoqItemsProvider);

    return BmBuyerPageScaffold(
      title: 'قوائم احتياجات المشروع (BOQ)',
      subtitle: 'إضافة وتعديل بنود المواد وحساب التكلفة التقديرية للمقايسة',
      actions: [
        IconButton(
          tooltip: 'تحويل إلى طلب تسعير',
          icon: const Icon(Icons.request_quote_outlined),
          onPressed: () {
            Navigator.of(context, rootNavigator: true).push(
              MaterialPageRoute(
                builder: (_) => const CreateBuildingMaterialsRfqPage(),
              ),
            );
          },
        ),
      ],
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: MaterialsDarkTokens.amber,
        foregroundColor: Colors.black,
        onPressed: () => _openItemEditor(),
        icon: const Icon(Icons.add_rounded),
        label: const Text(
          'إضافة بند',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
      body: boqAsync.when(
        loading: () => const BmLoadingView(),
        error: (_, _) => BmErrorState(
          message: 'تعذر تحميل بنود المقايسة (BOQ).',
          onRetry: () => ref.read(bmBoqItemsProvider.notifier).refresh(),
        ),
        data: (items) {
          final grandTotal = items.fold<double>(
            0,
            (sum, item) => sum + item.lineTotal,
          );
          final filtered = _query.isEmpty
              ? items
              : items
                    .where(
                      (i) =>
                          i.name.contains(_query) ||
                          i.category.contains(_query),
                    )
                    .toList();

          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: BmKpiTile(
                            label: 'عدد البنود',
                            value: '${items.length}',
                            icon: Icons.checklist_rounded,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: BmKpiTile(
                            label: 'الإجمالي التقديري',
                            value: '${grandTotal.toStringAsFixed(0)} ج.م',
                            icon: Icons.calculate_outlined,
                            accentColor: Colors.greenAccent,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    BmSearchBar(
                      hintText: 'ابحث باسم المادة أو التصنيف...',
                      onChanged: (v) => setState(() => _query = v.trim()),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: filtered.isEmpty
                    ? BmEmptyState(
                        icon: Icons.checklist_rounded,
                        title: 'لا توجد بنود في قائمة BOQ',
                        subtitle:
                            'أضف بنود مواد البناء والكميات المطلوبة لحساب إجمالي المقايسة تلقائياً.',
                        actionLabel: 'إضافة أول بند',
                        onAction: () => _openItemEditor(),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
                        itemCount: filtered.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 10),
                        itemBuilder: (_, idx) {
                          final item = filtered[idx];
                          return BmSurfaceCard(
                            onTap: () => _openItemEditor(existing: item),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        item.name,
                                        style: const TextStyle(
                                          color:
                                              MaterialsDarkTokens.textPrimary,
                                          fontWeight: FontWeight.w800,
                                          fontSize: 14.5,
                                        ),
                                      ),
                                    ),
                                    BmStatusBadge(
                                      label: item.category,
                                      color: MaterialsDarkTokens.amber,
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  'الكمية: ${item.quantity} ${item.unit} × ${item.estimatedUnitPrice.toStringAsFixed(0)} ج.م',
                                  style: const TextStyle(
                                    color: MaterialsDarkTokens.textSecondary,
                                    fontSize: 12.5,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      'الإجمالي: ${item.lineTotal.toStringAsFixed(0)} ج.م',
                                      style: const TextStyle(
                                        color: Colors.greenAccent,
                                        fontWeight: FontWeight.w800,
                                        fontSize: 13.5,
                                      ),
                                    ),
                                    IconButton(
                                      tooltip: 'حذف البند',
                                      icon: const Icon(
                                        Icons.delete_outline_rounded,
                                        color: Colors.redAccent,
                                        size: 20,
                                      ),
                                      onPressed: () async {
                                        final ok = await showBmConfirmDialog(
                                          context,
                                          title: 'حذف بند BOQ',
                                          message:
                                              'هل أنت متأكد من حذف "${item.name}"؟',
                                          confirmLabel: 'حذف',
                                          isDestructive: true,
                                        );
                                        if (ok) {
                                          await ref
                                              .read(bmBoqItemsProvider.notifier)
                                              .remove(item.id);
                                        }
                                      },
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          );
                        },
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}
