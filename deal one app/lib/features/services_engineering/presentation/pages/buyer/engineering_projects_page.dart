import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:market_space/core/navigation/drawer/config/categories/services_drawer.dart';
import 'package:market_space/features/services_engineering/application/providers/engineering_buyer_providers.dart';
import 'package:market_space/features/services_engineering/presentation/pages/buyer/engineering_project_detail_page.dart';
import 'package:market_space/features/services_engineering/presentation/theme/services_dark_tokens.dart';

/// Engineering Projects Center (Phase 4).
///
/// Backed by `/api/v1/engineering-services/projects` (independent from Real
/// Estate `Project` and Appliances `SpaceProject`).
class EngineeringProjectsPage extends ConsumerStatefulWidget {
  const EngineeringProjectsPage({super.key});

  @override
  ConsumerState<EngineeringProjectsPage> createState() =>
      _EngineeringProjectsPageState();
}

class _EngineeringProjectsPageState
    extends ConsumerState<EngineeringProjectsPage> {
  static const _projectTypes = <(String, String, String)>[
    ('architectural_design', 'تصميم معماري', 'Architectural Design'),
    ('structural_design', 'تصميم إنشائي', 'Structural Design'),
    ('mep_design', 'كهرباء وميكانيكا (MEP)', 'MEP Design'),
    ('finishing', 'تشطيب', 'Finishing'),
    ('supervision', 'إشراف هندسي', 'Engineering Supervision'),
    ('execution', 'تنفيذ', 'Execution'),
    ('renovation', 'ترميم', 'Renovation'),
    ('consultation', 'استشارات هندسية', 'Engineering Consultation'),
  ];

  Future<void> _openCreateProjectSheet(bool isArabic) async {
    final nameCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    final addressCtrl = TextEditingController();
    final budgetCtrl = TextEditingController();
    var selectedType = _projectTypes.first.$1;
    var isSaving = false;

    final created = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: ServicesDarkTokens.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetCtx) => StatefulBuilder(
        builder: (ctx, setSheetState) => Padding(
          padding: EdgeInsets.fromLTRB(
            16,
            16,
            16,
            MediaQuery.viewInsetsOf(ctx).bottom + 20,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isArabic ? 'إنشاء مشروع هندسي جديد' : 'New Engineering Project',
                  style: const TextStyle(
                    color: ServicesDarkTokens.textPrimary,
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  key: const Key('eng_project_name_field'),
                  controller: nameCtrl,
                  decoration: InputDecoration(
                    labelText: isArabic ? 'اسم المشروع' : 'Project Name',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: selectedType,
                  dropdownColor: ServicesDarkTokens.surfaceElevated,
                  decoration: InputDecoration(
                    labelText: isArabic ? 'نوع المشروع' : 'Project Type',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  items: _projectTypes
                      .map(
                        (t) => DropdownMenuItem(
                          value: t.$1,
                          child: Text(isArabic ? t.$2 : t.$3),
                        ),
                      )
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setSheetState(() => selectedType = v);
                  },
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: addressCtrl,
                  decoration: InputDecoration(
                    labelText: isArabic ? 'الموقع (اختياري)' : 'Location',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: budgetCtrl,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: isArabic
                        ? 'الميزانية التقديرية (ج.م)'
                        : 'Estimated Budget (EGP)',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: descCtrl,
                  maxLines: 3,
                  decoration: InputDecoration(
                    labelText: isArabic ? 'وصف المشروع' : 'Description',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    key: const Key('eng_project_save_btn'),
                    onPressed: isSaving
                        ? null
                        : () async {
                            if (nameCtrl.text.trim().isEmpty) return;
                            setSheetState(() => isSaving = true);
                            try {
                              await ref
                                  .read(engineeringBuyerRepositoryProvider)
                                  .createProject(
                                    name: nameCtrl.text,
                                    projectTypeKey: selectedType,
                                    description: descCtrl.text,
                                    address: addressCtrl.text,
                                    estimatedBudget: double.tryParse(
                                      budgetCtrl.text.trim(),
                                    ),
                                  );
                              if (ctx.mounted) Navigator.of(ctx).pop(true);
                            } catch (_) {
                              setSheetState(() => isSaving = false);
                            }
                          },
                    style: FilledButton.styleFrom(
                      backgroundColor: ServicesDarkTokens.amber,
                      foregroundColor: Colors.black,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                    child: Text(
                      isSaving
                          ? (isArabic ? 'جاري الحفظ...' : 'Saving...')
                          : (isArabic ? 'إنشاء المشروع' : 'Create Project'),
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    if (created == true) {
      ref.invalidate(engineeringProjectsProvider);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final projectsAsync = ref.watch(engineeringProjectsProvider);

    return Scaffold(
      key: const Key('engineering_projects_page'),
      backgroundColor: ServicesDarkTokens.canvas,
      drawer: const ServicesDrawer(),
      appBar: AppBar(
        backgroundColor: ServicesDarkTokens.surface,
        foregroundColor: ServicesDarkTokens.textPrimary,
        elevation: 0,
        title: Text(
          isArabic ? 'مشاريعي الهندسية' : 'My Engineering Projects',
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        key: const Key('eng_add_project_fab'),
        backgroundColor: ServicesDarkTokens.amber,
        foregroundColor: Colors.black,
        onPressed: () => _openCreateProjectSheet(isArabic),
        icon: const Icon(Icons.add_rounded),
        label: Text(
          isArabic ? 'مشروع جديد' : 'New Project',
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
      body: SafeArea(
        child: projectsAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (_, _) => Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  isArabic
                      ? 'تعذر تحميل المشاريع الهندسية'
                      : 'Failed to load engineering projects',
                  style: const TextStyle(
                    color: ServicesDarkTokens.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 10),
                ElevatedButton(
                  key: const Key('eng_projects_retry_btn'),
                  onPressed: () => ref.invalidate(engineeringProjectsProvider),
                  child: Text(isArabic ? 'إعادة المحاولة' : 'Retry'),
                ),
              ],
            ),
          ),
          data: (projects) {
            if (projects.isEmpty) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.architecture_rounded,
                        size: 48,
                        color: ServicesDarkTokens.textSecondary,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        isArabic
                            ? 'لا توجد مشاريع هندسية بعد'
                            : 'No engineering projects yet',
                        style: const TextStyle(
                          color: ServicesDarkTokens.textPrimary,
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }

            return RefreshIndicator(
              color: ServicesDarkTokens.amber,
              onRefresh: () async =>
                  ref.invalidate(engineeringProjectsProvider),
              child: ListView.separated(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
                itemCount: projects.length,
                separatorBuilder: (_, _) => const SizedBox(height: 12),
                itemBuilder: (context, idx) {
                  final p = projects[idx];
                  return InkWell(
                    key: Key('eng_project_card_${p.id}'),
                    borderRadius: BorderRadius.circular(14),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) =>
                            EngineeringProjectDetailPage(projectId: p.id),
                      ),
                    ),
                    child: Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: ServicesDarkTokens.surface,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: ServicesDarkTokens.border),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  p.name,
                                  style: const TextStyle(
                                    color: ServicesDarkTokens.textPrimary,
                                    fontSize: 15,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: ServicesDarkTokens.amber
                                      .withValues(alpha: 0.16),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  p.status,
                                  style: const TextStyle(
                                    color: ServicesDarkTokens.amber,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Wrap(
                            spacing: 12,
                            children: [
                              if (p.estimatedBudget != null)
                                Text(
                                  '${p.estimatedBudget!.toStringAsFixed(0)} ${p.currency}',
                                  style: const TextStyle(
                                    color: ServicesDarkTokens.amber,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 12.5,
                                  ),
                                ),
                              Text(
                                isArabic
                                    ? '${p.milestonesCount} مراحل • ${p.membersCount} أعضاء'
                                    : '${p.milestonesCount} milestones • ${p.membersCount} members',
                                style: const TextStyle(
                                  color: ServicesDarkTokens.textSecondary,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            );
          },
        ),
      ),
    );
  }
}
