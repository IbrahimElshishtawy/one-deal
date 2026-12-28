import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:market_space/core/navigation/drawer/config/categories/appliances_drawer.dart';
import 'package:market_space/features/appliances_decor/buyer_center/data/repositories/appliances_buyer_quick_actions_repository.dart';

final _appliancesRecentlyViewedProvider =
    FutureProvider.autoDispose<List<Map<String, dynamic>>>((ref) {
  return ref
      .read(appliancesBuyerQuickActionsRepositoryProvider)
      .listRecentlyViewed();
});

class AppliancesRecentlyViewedScreen extends ConsumerWidget {
  const AppliancesRecentlyViewedScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(_appliancesRecentlyViewedProvider);

    return Scaffold(
      drawer: const AppliancesDrawer(),
      appBar: AppBar(
        title: const Text('شوهد مؤخراً'),
        actions: [
          IconButton(
            tooltip: 'مسح السجل بالكامل',
            icon: const Icon(Icons.delete_sweep_outlined),
            onPressed: () async {
              final ok = await showDialog<bool>(
                context: context,
                builder: (ctx) => AlertDialog(
                  title: const Text('مسح سجل المشاهدة'),
                  content: const Text('هل تريد مسح جميع المنتجات المشاهدة مؤخراً؟'),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(ctx, false),
                      child: const Text('إلغاء'),
                    ),
                    FilledButton(
                      onPressed: () => Navigator.pop(ctx, true),
                      child: const Text('مسح الكل'),
                    ),
                  ],
                ),
              );
              if (ok == true) {
                await ref
                    .read(appliancesBuyerQuickActionsRepositoryProvider)
                    .clearRecentlyViewed();
                ref.invalidate(_appliancesRecentlyViewedProvider);
              }
            },
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async => ref.invalidate(_appliancesRecentlyViewedProvider),
        child: async.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (_, _) => Center(
            child: FilledButton(
              onPressed: () => ref.invalidate(_appliancesRecentlyViewedProvider),
              child: const Text('إعادة المحاولة'),
            ),
          ),
          data: (items) {
            if (items.isEmpty) {
              return ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(24),
                children: const [
                  SizedBox(height: 64),
                  Icon(Icons.history_rounded, size: 56),
                  SizedBox(height: 12),
                  Text('لم تشاهد أي منتجات مؤخراً', textAlign: TextAlign.center),
                ],
              );
            }

            return ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: items.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (context, index) {
                final row = items[index];
                final listing = row['listing'] is Map
                    ? Map<String, dynamic>.from(row['listing'] as Map)
                    : null;
                final isAvailable = row['isAvailable'] == true && listing != null;
                final listingId = (row['listingId'] ?? '').toString();

                return Card(
                  child: ListTile(
                    onTap: isAvailable && listingId.isNotEmpty
                        ? () => context.push('/listings/$listingId')
                        : null,
                    leading: const Icon(Icons.devices_other_rounded),
                    title: Text(
                      isAvailable
                          ? (listing['title'] ?? '').toString()
                          : 'منتج غير متاح حالياً',
                    ),
                    subtitle: Text(
                      isAvailable
                          ? '${listing['price'] ?? 0} ${listing['currency'] ?? 'EGP'}'
                          : 'تم إخفاء أو حذف المنتج',
                    ),
                    trailing: IconButton(
                      tooltip: 'حذف من السجل',
                      icon: const Icon(Icons.close_rounded),
                      onPressed: () async {
                        await ref
                            .read(appliancesBuyerQuickActionsRepositoryProvider)
                            .deleteRecentlyViewedItem(listingId);
                        ref.invalidate(_appliancesRecentlyViewedProvider);
                      },
                    ),
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}
