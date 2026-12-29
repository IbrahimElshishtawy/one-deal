import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:market_space/core/navigation/drawer/config/categories/appliances_drawer.dart';
import 'package:market_space/core/navigation/presentation/widgets/deal_one_section_bottom_nav.dart';
import 'package:market_space/core/routing/route_names.dart';
import 'package:market_space/features/space_planner/data/repositories/space_planner_repository.dart';
import 'package:market_space/features/space_planner/domain/models/space_planner_models.dart';

final spacePlannerProjectsProvider =
    FutureProvider.autoDispose<List<SpaceProjectModel>>((ref) {
  return ref.read(spacePlannerRepositoryProvider).listProjects();
});

class SpacePlannerHomeScreen extends ConsumerWidget {
  const SpacePlannerHomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final projectsAsync = ref.watch(spacePlannerProjectsProvider);
    final theme = Theme.of(context);

    return Scaffold(
      drawer: const AppliancesDrawer(),
      bottomNavigationBar: const DealOneSectionBottomNav(
        sectionId: 'home-appliances',
        activeTabId: 'shop_the_look',
      ),
      appBar: AppBar(
        title: const Text('نسّق مساحتك'),
        actions: [
          IconButton(
            tooltip: 'مساحة جديدة',
            icon: const Icon(Icons.add_home_work_outlined),
            onPressed: () async {
              final createdId =
                  await context.push<String>(RouteNames.spacePlannerCreate);
              ref.invalidate(spacePlannerProjectsProvider);
              if (createdId != null && context.mounted) {
                context.push(RouteNames.spacePlannerProjectFor(createdId));
              }
            },
          ),
          IconButton(
            tooltip: 'التصميمات المحفوظة',
            icon: const Icon(Icons.bookmarks_outlined),
            onPressed: () => context.push(RouteNames.appliancesSavedDesigns),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async => ref.invalidate(spacePlannerProjectsProvider),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
          children: [
            // Section A: Hero
            Card(
              color: theme.colorScheme.primaryContainer.withValues(alpha: 0.35),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'خطط غرفتك وجهّز منزلك بسهولة',
                      style: theme.textTheme.titleLarge,
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'صمّم مساحتك بمخطط ثنائي الأبعاد حقيقي، أضف منتجات من عدة متاجر، واطلب عروض أسعار أو اشترِ مباشرة.',
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        FilledButton.icon(
                          onPressed: () async {
                            final id = await context
                                .push<String>(RouteNames.spacePlannerCreate);
                            ref.invalidate(spacePlannerProjectsProvider);
                            if (id != null && context.mounted) {
                              context.push(RouteNames.spacePlannerProjectFor(id));
                            }
                          },
                          icon: const Icon(Icons.add_rounded, size: 18),
                          label: const Text('إنشاء مساحة جديدة'),
                        ),
                        OutlinedButton.icon(
                          onPressed: () =>
                              context.push(RouteNames.appliancesShopTheLook),
                          icon: const Icon(Icons.auto_awesome_outlined, size: 18),
                          label: const Text('تصفح التصميمات الجاهزة'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),

            // Section B: My Projects
            Text('مشاريعي', style: theme.textTheme.titleMedium),
            const SizedBox(height: 10),
            projectsAsync.when(
              loading: () => const Padding(
                padding: EdgeInsets.all(24),
                child: Center(child: CircularProgressIndicator()),
              ),
              error: (_, _) => Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      const Text('تعذر تحميل مشاريعك'),
                      const SizedBox(height: 8),
                      FilledButton(
                        onPressed: () =>
                            ref.invalidate(spacePlannerProjectsProvider),
                        child: const Text('إعادة المحاولة'),
                      ),
                    ],
                  ),
                ),
              ),
              data: (projects) {
                if (projects.isEmpty) {
                  return const Card(
                    child: Padding(
                      padding: EdgeInsets.all(20),
                      child: Text(
                        'لا توجد مشاريع بعد. اضغط على "إنشاء مساحة جديدة" للبدء من الصفر أو اختر تصميماً جاهزاً.',
                        textAlign: TextAlign.center,
                      ),
                    ),
                  );
                }

                return Column(
                  children: projects.map((p) {
                    return Card(
                      margin: const EdgeInsets.only(bottom: 10),
                      child: ListTile(
                        leading: const Icon(Icons.space_dashboard_outlined),
                        title: Text(p.name),
                        subtitle: Text(
                          '${p.roomType} • ${p.status} • منتجات: ${p.shoppingItemsCount}'
                          '${p.budgetMax != null ? ' • الميزانية: ${p.budgetMax!.toStringAsFixed(0)} ${p.budgetCurrency}' : ''}',
                        ),
                        trailing: const Icon(Icons.chevron_left_rounded),
                        onTap: () => context.push(
                          RouteNames.spacePlannerProjectFor(p.id),
                        ),
                      ),
                    );
                  }).toList(),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
