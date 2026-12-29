import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:market_space/features/activity_hub/application/providers/rfq_provider.dart';
import 'package:market_space/features/building_materials/presentation/pages/building_materials_rfq_quotations_page.dart';
import 'package:market_space/features/building_materials/presentation/pages/create_building_materials_rfq_page.dart';
import 'package:market_space/features/building_materials/presentation/widgets/bm_buyer_page_shell.dart';
import 'package:market_space/features/construction_electrical/presentation/theme/materials_dark_tokens.dart';

/// Page 16/23 — Milestone Supply Requests Page (Phased project supply requests)
class BuildingMaterialsMilestoneSupplyPage extends ConsumerStatefulWidget {
  const BuildingMaterialsMilestoneSupplyPage({super.key});

  @override
  ConsumerState<BuildingMaterialsMilestoneSupplyPage> createState() =>
      _BuildingMaterialsMilestoneSupplyPageState();
}

class _BuildingMaterialsMilestoneSupplyPageState
    extends ConsumerState<BuildingMaterialsMilestoneSupplyPage> {
  String _selectedPhase = 'الكل';

  static const _phases = [
    'الكل',
    'الأساسات',
    'الهيكل الخرساني',
    'المباني',
    'الكهرباء والسباكة',
    'التشطيبات',
  ];

  @override
  Widget build(BuildContext context) {
    final rfqState = ref.watch(rfqProvider);

    return BmBuyerPageScaffold(
      title: 'طلبات التوريد المرحلية',
      subtitle: 'إدارة دفعات ومراحل التوريد المرتبطة بتقدم أعمال المشروع',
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
            ref.read(rfqProvider.notifier).loadRfqs(refresh: true);
          }
        },
        icon: const Icon(Icons.timeline_rounded),
        label: const Text(
          'طلب مرحلة جديدة',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
      body: Column(
        children: [
          SizedBox(
            height: 48,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              itemCount: _phases.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (_, idx) {
                final phase = _phases[idx];
                final selected = _selectedPhase == phase;
                return ChoiceChip(
                  label: Text(phase),
                  selected: selected,
                  selectedColor: MaterialsDarkTokens.amber,
                  labelStyle: TextStyle(
                    color: selected
                        ? Colors.black
                        : MaterialsDarkTokens.textPrimary,
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                  ),
                  onSelected: (_) => setState(() => _selectedPhase = phase),
                );
              },
            ),
          ),
          Expanded(
            child: rfqState.items.when(
              loading: () => const BmLoadingView(),
              error: (_, _) => BmErrorState(
                message: 'تعذر تحميل طلبات التوريد المرحلية.',
                onRetry: () =>
                    ref.read(rfqProvider.notifier).loadRfqs(refresh: true),
              ),
              data: (rfqs) {
                final filtered = _selectedPhase == 'الكل'
                    ? rfqs
                    : rfqs
                          .where((r) => r.title.contains(_selectedPhase))
                          .toList();

                if (filtered.isEmpty) {
                  return BmEmptyState(
                    icon: Icons.timeline_rounded,
                    title: 'لا توجد طلبات توريد مرحلية',
                    subtitle:
                        'أنشئ طلب توريد لكل مرحلة من مراحل المشروع لجدولة الاستلام.',
                    actionLabel: 'إنشاء طلب مرحلي',
                    onAction: () {
                      Navigator.of(context, rootNavigator: true).push(
                        MaterialPageRoute(
                          builder: (_) =>
                              const CreateBuildingMaterialsRfqPage(),
                        ),
                      );
                    },
                  );
                }

                return ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
                  itemCount: filtered.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (_, idx) {
                    final rfq = filtered[idx];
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
                                    fontSize: 14,
                                  ),
                                ),
                              ),
                              BmStatusBadge(
                                label: rfq.status.name,
                                color: MaterialsDarkTokens.amber,
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'بنود المرحلة: ${rfq.requestedItemsCount} • عروض الموردين: ${rfq.quotationsCount}',
                            style: const TextStyle(
                              color: MaterialsDarkTokens.textSecondary,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
