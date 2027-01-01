import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:market_space/features/fashion_accessories/presentation/providers/fashion_workspace_providers.dart';
import 'package:market_space/features/fashion_accessories/presentation/theme/fashion_dark_tokens.dart';

/// Fashion Wishlists & Viewing History ("قوائم الرغبات وسجل المشاهدة").
class FashionWishlistsPage extends ConsumerWidget {
  final int initialTab;

  const FashionWishlistsPage({super.key, this.initialTab = 0});

  Future<void> _showCreateWishlistSheet(
    BuildContext context,
    WidgetRef ref,
  ) async {
    final nameCtrl = TextEditingController();
    final occasionCtrl = TextEditingController();

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: FashionDarkTokens.surface,
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(
          16,
          16,
          16,
          MediaQuery.of(ctx).viewInsets.bottom + 20,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'إنشاء قائمة رغبات جديدة',
              style: TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: nameCtrl,
              decoration: const InputDecoration(
                labelText: 'اسم القائمة (مثال: ملابس الصيف)',
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: occasionCtrl,
              decoration: const InputDecoration(
                labelText: 'المناسبة / الفئة (اختياري)',
              ),
            ),
            const SizedBox(height: 14),
            FilledButton(
              onPressed: () async {
                if (nameCtrl.text.trim().isEmpty) return;
                await ref
                    .read(fashionWorkspaceDataSourceProvider)
                    .createWishlist({
                      'name': nameCtrl.text.trim(),
                      if (occasionCtrl.text.trim().isNotEmpty)
                        'occasion': occasionCtrl.text.trim(),
                    });
                ref.invalidate(fashionWishlistsProvider);
                if (ctx.mounted) Navigator.of(ctx).pop();
              },
              child: const Text('إنشاء القائمة'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncWishlists = ref.watch(fashionWishlistsProvider);
    final asyncViewed = ref.watch(fashionViewedHistoryProvider);

    return DefaultTabController(
      length: 2,
      initialIndex: initialTab.clamp(0, 1),
      child: Scaffold(
        backgroundColor: FashionDarkTokens.canvas,
        appBar: AppBar(
          title: const Text('قوائم الرغبات وسجل المشاهدة'),
          backgroundColor: FashionDarkTokens.surface,
          actions: [
            IconButton(
              icon: const Icon(Icons.add_circle_outline_rounded),
              tooltip: 'قائمة جديدة',
              onPressed: () => _showCreateWishlistSheet(context, ref),
            ),
          ],
          bottom: const TabBar(
            tabs: [
              Tab(text: 'قوائم الرغبات'),
              Tab(text: 'سجل المشاهدة'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            asyncWishlists.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (_, _) => Center(
                child: FilledButton(
                  onPressed: () => ref.invalidate(fashionWishlistsProvider),
                  child: const Text('إعادة المحاولة'),
                ),
              ),
              data: (lists) {
                if (lists.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.favorite_border_rounded,
                          size: 54,
                          color: FashionDarkTokens.amber,
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          'لا توجد قوائم رغبات بعد',
                          style: TextStyle(color: Colors.white),
                        ),
                        const SizedBox(height: 12),
                        FilledButton.icon(
                          onPressed: () =>
                              _showCreateWishlistSheet(context, ref),
                          icon: const Icon(Icons.add),
                          label: const Text('إنشاء أول قائمة'),
                        ),
                      ],
                    ),
                  );
                }
                return ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: lists.length,
                  itemBuilder: (_, i) {
                    final wl = lists[i];
                    final items = (wl['items'] as List? ?? const []);
                    return Card(
                      color: FashionDarkTokens.surface,
                      margin: const EdgeInsets.only(bottom: 10),
                      child: ListTile(
                        leading: const Icon(
                          Icons.favorite_rounded,
                          color: FashionDarkTokens.amber,
                        ),
                        title: Text(
                          '${wl['name']}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        subtitle: Text(
                          '${items.length} منتج${wl['occasion'] != null ? ' • ${wl['occasion']}' : ''}',
                          style: const TextStyle(
                            color: Colors.white60,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    );
                  },
                );
              },
            ),
            asyncViewed.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (_, _) => const Center(
                child: Text(
                  'تعذر تحميل سجل المشاهدة',
                  style: TextStyle(color: Colors.white70),
                ),
              ),
              data: (items) {
                if (items.isEmpty) {
                  return const Center(
                    child: Text(
                      'سجل المشاهدة فارغ حالياً',
                      style: TextStyle(color: Colors.white60),
                    ),
                  );
                }
                return Column(
                  children: [
                    Align(
                      alignment: AlignmentDirectional.centerEnd,
                      child: TextButton.icon(
                        onPressed: () async {
                          await ref
                              .read(fashionWorkspaceDataSourceProvider)
                              .clearViewedHistory();
                          ref.invalidate(fashionViewedHistoryProvider);
                        },
                        icon: const Icon(Icons.delete_sweep_outlined, size: 18),
                        label: const Text('مسح السجل'),
                      ),
                    ),
                    Expanded(
                      child: ListView.builder(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        itemCount: items.length,
                        itemBuilder: (_, i) {
                          final item = items[i];
                          return Card(
                            color: FashionDarkTokens.surface,
                            child: ListTile(
                              leading: const Icon(
                                Icons.history,
                                color: FashionDarkTokens.amber,
                              ),
                              title: Text(
                                'منتج #${item['listingId']}',
                                style: const TextStyle(color: Colors.white),
                              ),
                              subtitle: Text(
                                '${item['viewedAt'] ?? ''}',
                                style: const TextStyle(
                                  color: Colors.white54,
                                  fontSize: 11,
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
