import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:market_space/features/space_planner/data/repositories/space_planner_repository.dart';
import 'package:market_space/features/space_planner/domain/models/space_planner_models.dart';
import 'package:market_space/features/space_planner/presentation/widgets/room_2d_planner_canvas.dart';

final _spaceProjectDetailProvider =
    FutureProvider.autoDispose.family<SpaceProjectModel, String>((ref, id) {
  return ref.read(spacePlannerRepositoryProvider).getProject(id);
});

final _spaceShoppingListProvider =
    FutureProvider.autoDispose.family<Map<String, dynamic>, String>((ref, id) {
  return ref.read(spacePlannerRepositoryProvider).getShoppingList(id);
});

final _spaceActivityProvider = FutureProvider.autoDispose
    .family<List<Map<String, dynamic>>, String>((ref, id) {
  return ref.read(spacePlannerRepositoryProvider).getProjectActivity(id);
});

class SpaceProjectDetailsScreen extends ConsumerWidget {
  final String projectId;

  const SpaceProjectDetailsScreen({super.key, required this.projectId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final projectAsync = ref.watch(_spaceProjectDetailProvider(projectId));

    return projectAsync.when(
      loading: () => const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      ),
      error: (_, _) => Scaffold(
        appBar: AppBar(title: const Text('المشروع')),
        body: Center(
          child: FilledButton(
            onPressed: () =>
                ref.invalidate(_spaceProjectDetailProvider(projectId)),
            child: const Text('إعادة المحاولة'),
          ),
        ),
      ),
      data: (project) => DefaultTabController(
        length: 3,
        child: Scaffold(
          appBar: AppBar(
            title: Text(project.name),
            bottom: const TabBar(
              tabs: [
                Tab(icon: Icon(Icons.grid_on_rounded), text: 'المخطط 2D'),
                Tab(icon: Icon(Icons.shopping_bag_outlined), text: 'المشتريات والعروض'),
                Tab(icon: Icon(Icons.timeline_rounded), text: 'النشاط'),
              ],
            ),
          ),
          body: TabBarView(
            physics: const NeverScrollableScrollPhysics(),
            children: [
              // Tab 1: 2D Room Planner
              if (project.rooms.isNotEmpty)
                Room2dPlannerCanvas(
                  room: project.rooms.first,
                  onFindMatchingProducts: (query) =>
                      _ProjectShoppingTab.openProductPickerSheet(
                    context,
                    ref,
                    projectId,
                    initialQuery: query,
                  ),
                  onSaveLayout: (version, elements) {
                    return ref
                        .read(spacePlannerRepositoryProvider)
                        .saveRoomLayout(
                          roomId: project.rooms.first.id,
                          expectedVersion: version,
                          elements: elements,
                        );
                  },
                )
              else
                const Center(child: Text('لا توجد غرفة مرتبطة بهذا المشروع')),

              // Tab 2: Multi-Store Shopping List & Quotations
              _ProjectShoppingTab(projectId: projectId),

              // Tab 3: Activity Timeline
              _ProjectActivityTab(projectId: projectId),
            ],
          ),
        ),
      ),
    );
  }
}

class _ProjectShoppingTab extends ConsumerWidget {
  final String projectId;

  const _ProjectShoppingTab({required this.projectId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(_spaceShoppingListProvider(projectId));
    final theme = Theme.of(context);

    return RefreshIndicator(
      onRefresh: () async => ref.invalidate(_spaceShoppingListProvider(projectId)),
      child: async.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => Center(
          child: FilledButton(
            onPressed: () =>
                ref.invalidate(_spaceShoppingListProvider(projectId)),
            child: const Text('إعادة المحاولة'),
          ),
        ),
        data: (data) {
          final budget = data['budget'] is Map
              ? Map<String, dynamic>.from(data['budget'] as Map)
              : const <String, dynamic>{};
          final groups = data['storeGroups'] is List
              ? (data['storeGroups'] as List)
                  .whereType<Map>()
                  .map((e) => Map<String, dynamic>.from(e))
                  .toList()
              : const <Map<String, dynamic>>[];

          final allItemIds = <String>[];
          for (final g in groups) {
            final items = g['items'] is List ? g['items'] as List : const [];
            for (final i in items) {
              if (i is Map && i['id'] != null) allItemIds.add(i['id'].toString());
            }
          }

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('ملخص الميزانية (تقديري)', style: theme.textTheme.titleSmall),
                      const SizedBox(height: 6),
                      Text('إجمالي المختار: ${budget['selectedTotal'] ?? 0} ${budget['currency'] ?? 'EGP'}'),
                      if (budget['max'] != null)
                        Text('المتبقي التقديري: ${budget['estimatedRemaining'] ?? 0} ${budget['currency'] ?? 'EGP'}'),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          FilledButton.tonalIcon(
                            onPressed: () =>
                                _ProjectShoppingTab.openProductPickerSheet(
                              context,
                              ref,
                              projectId,
                            ),
                            icon: const Icon(Icons.add_circle_outline, size: 18),
                            label: const Text('إضافة / اقتراح منتجات'),
                          ),
                          FilledButton.icon(
                            onPressed: allItemIds.isEmpty
                                ? null
                                : () async {
                                    try {
                                      final res = await ref
                                          .read(spacePlannerRepositoryProvider)
                                          .addProjectItemsToCart(projectId);
                                      if (context.mounted) {
                                        ScaffoldMessenger.of(context).showSnackBar(
                                          SnackBar(
                                            content: Text(
                                              'تمت إضافة ${res['addedCount'] ?? 0} منتج إلى السلة',
                                            ),
                                          ),
                                        );
                                      }
                                    } catch (_) {
                                      if (context.mounted) {
                                        ScaffoldMessenger.of(context).showSnackBar(
                                          const SnackBar(
                                            content: Text('تعذر إضافة المنتجات للسلة، حاول مرة أخرى'),
                                          ),
                                        );
                                      }
                                    }
                                  },
                            icon: const Icon(Icons.add_shopping_cart_rounded, size: 18),
                            label: const Text('أضف المتاح للسلة'),
                          ),
                          OutlinedButton.icon(
                            onPressed: allItemIds.isEmpty
                                ? null
                                : () async {
                                    try {
                                      final res = await ref
                                          .read(spacePlannerRepositoryProvider)
                                          .createMultiStoreQuotes(
                                            projectId: projectId,
                                            itemIds: allItemIds,
                                            idempotencyKey:
                                                'q_${DateTime.now().millisecondsSinceEpoch}',
                                          );
                                      ref.invalidate(_spaceShoppingListProvider(projectId));
                                      if (context.mounted) {
                                        ScaffoldMessenger.of(context).showSnackBar(
                                          SnackBar(
                                            content: Text(
                                              'تم إرسال طلبات عروض أسعار إلى ${res['storeRequestsCount'] ?? 0} متجر',
                                            ),
                                          ),
                                        );
                                      }
                                    } catch (_) {
                                      if (context.mounted) {
                                        ScaffoldMessenger.of(context).showSnackBar(
                                          const SnackBar(
                                            content: Text('تعذر إرسال طلب عرض السعر، حاول مرة أخرى'),
                                          ),
                                        );
                                      }
                                    }
                                  },
                            icon: const Icon(Icons.request_quote_outlined, size: 18),
                            label: const Text('اطلب عروض أسعار من المتاجر'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              if (groups.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(24),
                  child: Text(
                    'قائمة مشتريات المشروع فارغة حالياً.',
                    textAlign: TextAlign.center,
                  ),
                )
              else
                ...groups.map((g) {
                  final items = g['items'] is List ? g['items'] as List : const [];
                  return Card(
                    margin: const EdgeInsets.only(bottom: 10),
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${g['storeName'] ?? 'متجر'} (${items.length} منتج)',
                            style: theme.textTheme.titleSmall,
                          ),
                          const Divider(),
                          ...items.whereType<Map>().map((i) {
                            final img = (i['imageUrl'] ?? '').toString();
                            return ListTile(
                              dense: true,
                              contentPadding: EdgeInsets.zero,
                              leading: ClipRRect(
                                borderRadius: BorderRadius.circular(8),
                                child: img.isNotEmpty
                                    ? Image.network(
                                        img,
                                        width: 48,
                                        height: 48,
                                        fit: BoxFit.cover,
                                        errorBuilder: (_, _, _) => const SizedBox(
                                          width: 48,
                                          height: 48,
                                          child: Icon(Icons.inventory_2_outlined),
                                        ),
                                      )
                                    : const SizedBox(
                                        width: 48,
                                        height: 48,
                                        child: Icon(Icons.inventory_2_outlined),
                                      ),
                              ),
                              title: Text((i['currentTitle'] ?? '').toString()),
                              subtitle: Text(
                                'الكمية: ${i['quantity'] ?? 1} • الحالة: ${i['effectiveStatus'] ?? ''}',
                              ),
                              trailing: Text('${i['lineTotal'] ?? 0} ج.م'),
                            );
                          }),
                        ],
                      ),
                    ),
                  );
                }),
            ],
          );
        },
      ),
    );
  }

  static Future<void> openProductPickerSheet(
    BuildContext context,
    WidgetRef ref,
    String projectId, {
    String? initialQuery,
  }) async {
    final searchCtrl = TextEditingController(text: initialQuery ?? '');
    List<Map<String, dynamic>> results = [];
    bool loading = true;

    Future<void> load(StateSetter setState, [String? q]) async {
      setState(() => loading = true);
      try {
        results = await ref
            .read(spacePlannerRepositoryProvider)
            .searchCatalogProducts(query: q);
      } catch (_) {
        results = [];
      } finally {
        setState(() => loading = false);
      }
    }

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) {
        bool initialized = false;
        return StatefulBuilder(
          builder: (ctx, setState) {
            if (!initialized) {
              initialized = true;
              load(setState, initialQuery);
            }
            return SafeArea(
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  16,
                  16,
                  16,
                  16 + MediaQuery.of(ctx).viewInsets.bottom,
                ),
                child: SizedBox(
                  height: MediaQuery.of(ctx).size.height * 0.65,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'اختر منتجات حقيقية لمشروعك',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: searchCtrl,
                        decoration: InputDecoration(
                          hintText: 'ابحث (مثال: كنبة، تكييف، ثلاجة...)',
                          border: const OutlineInputBorder(),
                          suffixIcon: IconButton(
                            icon: const Icon(Icons.search_rounded),
                            onPressed: () => load(setState, searchCtrl.text),
                          ),
                        ),
                        onSubmitted: (v) => load(setState, v),
                      ),
                      const SizedBox(height: 10),
                      Expanded(
                        child: loading
                            ? const Center(child: CircularProgressIndicator())
                            : results.isEmpty
                                ? const Center(child: Text('لا توجد منتجات مطابقة'))
                                : ListView.separated(
                                    itemCount: results.length,
                                    separatorBuilder: (_, _) => const Divider(height: 1),
                                    itemBuilder: (_, idx) {
                                      final p = results[idx];
                                      final media = p['media'] is List && (p['media'] as List).isNotEmpty
                                          ? (p['media'] as List).first
                                          : null;
                                      final img = (p['primaryImage'] ??
                                              p['imageUrl'] ??
                                              (media is Map ? media['publicUrl'] : null) ??
                                              '')
                                          .toString();
                                      return ListTile(
                                        leading: ClipRRect(
                                          borderRadius: BorderRadius.circular(8),
                                          child: img.isNotEmpty
                                              ? Image.network(
                                                  img,
                                                  width: 48,
                                                  height: 48,
                                                  fit: BoxFit.cover,
                                                  errorBuilder: (_, _, _) => const SizedBox(
                                                    width: 48,
                                                    height: 48,
                                                    child: Icon(Icons.image_outlined),
                                                  ),
                                                )
                                              : const SizedBox(
                                                  width: 48,
                                                  height: 48,
                                                  child: Icon(Icons.image_outlined),
                                                ),
                                        ),
                                        title: Text(
                                          (p['title'] ?? '').toString(),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                        subtitle: Text(
                                          '${p['price'] ?? 0} ${p['currency'] ?? 'EGP'}',
                                        ),
                                        trailing: FilledButton(
                                          onPressed: () async {
                                            await ref
                                                .read(spacePlannerRepositoryProvider)
                                                .addShoppingItem(
                                                  projectId: projectId,
                                                  listingId: p['id'].toString(),
                                                );
                                            ref.invalidate(
                                              _spaceShoppingListProvider(projectId),
                                            );
                                            if (ctx.mounted) {
                                              ScaffoldMessenger.of(ctx).showSnackBar(
                                                const SnackBar(
                                                  content: Text('تمت إضافة المنتج للمشروع'),
                                                ),
                                              );
                                            }
                                          },
                                          child: const Text('إضافة'),
                                        ),
                                      );
                                    },
                                  ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }
}

class _ProjectActivityTab extends ConsumerWidget {
  final String projectId;

  const _ProjectActivityTab({required this.projectId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(_spaceActivityProvider(projectId));
    return async.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (_, _) => const Center(child: Text('تعذر تحميل سجل النشاط')),
      data: (events) {
        if (events.isEmpty) {
          return const Center(child: Text('لا توجد أحداث مسجلة بعد'));
        }
        return ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: events.length,
          separatorBuilder: (_, _) => const Divider(height: 1),
          itemBuilder: (context, index) {
            final e = events[index];
            return ListTile(
              leading: const Icon(Icons.history_rounded),
              title: Text((e['summary'] ?? '').toString()),
              subtitle: Text((e['createdAt'] ?? '').toString().split('T').first),
            );
          },
        );
      },
    );
  }
}
