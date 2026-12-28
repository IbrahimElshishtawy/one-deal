import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:market_space/core/navigation/drawer/config/categories/appliances_drawer.dart';
import 'package:market_space/core/routing/route_names.dart';
import 'package:market_space/features/appliances_decor/buyer_center/application/providers/saved_designs_provider.dart';
import 'package:market_space/features/appliances_decor/buyer_center/domain/models/saved_design_model.dart';

class AppliancesSavedDesignsScreen extends ConsumerWidget {
  const AppliancesSavedDesignsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final designsAsync = ref.watch(savedDesignsProvider);
    final theme = Theme.of(context);

    return Scaffold(
      drawer: const AppliancesDrawer(),
      appBar: AppBar(
        title: const Text('التصميمات المحفوظة'),
        actions: [
          IconButton(
            tooltip: 'استكشاف التصميمات',
            icon: const Icon(Icons.auto_awesome_outlined),
            onPressed: () => context.push(RouteNames.appliancesShopTheLook),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () => ref.read(savedDesignsProvider.notifier).refresh(),
        child: designsAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (err, _) => Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.error_outline_rounded,
                      size: 48, color: theme.colorScheme.error),
                  const SizedBox(height: 12),
                  const Text('تعذر تحميل التصميمات المحفوظة'),
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    onPressed: () =>
                        ref.read(savedDesignsProvider.notifier).refresh(),
                    icon: const Icon(Icons.refresh_rounded),
                    label: const Text('إعادة المحاولة'),
                  ),
                ],
              ),
            ),
          ),
          data: (designs) {
            if (designs.isEmpty) {
              return ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(24),
                children: [
                  const SizedBox(height: 64),
                  Icon(Icons.bookmarks_outlined,
                      size: 64, color: theme.colorScheme.primary),
                  const SizedBox(height: 16),
                  Text(
                    'لا توجد تصميمات محفوظة بعد',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'احفظ تنسيقات الغرف المفضلة لديك للعودة إلى منتجاتها وإضافتها للسلة في أي وقت.',
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 20),
                  Center(
                    child: FilledButton.icon(
                      onPressed: () =>
                          context.push(RouteNames.appliancesShopTheLook),
                      icon: const Icon(Icons.auto_awesome_rounded),
                      label: const Text('تصفح تنسيقات الغرف'),
                    ),
                  ),
                ],
              );
            }

            return ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: designs.length,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (context, index) => _SavedDesignCard(
                design: designs[index],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _SavedDesignCard extends ConsumerWidget {
  final SavedDesignModel design;

  const _SavedDesignCard({required this.design});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final availableCount = design.items.where((i) => i.isAvailable).length;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (design.imageUrl != null && design.imageUrl!.isNotEmpty)
            AspectRatio(
              aspectRatio: 16 / 9,
              child: Image.network(
                design.imageUrl!,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => Container(
                  color: theme.colorScheme.surfaceContainerHighest,
                  child: const Icon(Icons.image_not_supported_outlined),
                ),
              ),
            ),
          Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        design.title,
                        style: theme.textTheme.titleMedium,
                      ),
                    ),
                    if (design.roomSlug != null)
                      Chip(
                        label: Text(design.roomSlug!),
                        visualDensity: VisualDensity.compact,
                      ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  'المنتجات المرتبطة: ${design.items.length} (متاح: $availableCount)',
                  style: theme.textTheme.bodySmall,
                ),
                if (design.items.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  ...design.items.take(3).map(
                        (item) => Padding(
                          padding: const EdgeInsets.symmetric(vertical: 2),
                          child: Row(
                            children: [
                              Icon(
                                item.isAvailable
                                    ? Icons.check_circle_outline
                                    : Icons.warning_amber_rounded,
                                size: 16,
                                color: item.isAvailable
                                    ? Colors.green
                                    : Colors.orange,
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  item.currentTitle,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              Text(
                                item.isAvailable
                                    ? '${(item.currentPrice ?? item.snapshotPrice ?? 0).toStringAsFixed(0)} ج.م'
                                    : 'غير متاح',
                                style: theme.textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                      ),
                ],
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    FilledButton.icon(
                      onPressed: availableCount == 0
                          ? null
                          : () async {
                              try {
                                final res = await ref
                                    .read(savedDesignsProvider.notifier)
                                    .addToCart(design.id);
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        'تمت إضافة ${res['addedCount'] ?? availableCount} منتج إلى السلة',
                                      ),
                                    ),
                                  );
                                }
                              } catch (_) {
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text('تعذر إضافة المنتجات للسلة'),
                                    ),
                                  );
                                }
                              }
                            },
                      icon: const Icon(Icons.add_shopping_cart_rounded, size: 18),
                      label: const Text('أضف المتاح للسلة'),
                    ),
                    OutlinedButton.icon(
                      onPressed: () => ref
                          .read(savedDesignsProvider.notifier)
                          .duplicateDesign(design.id),
                      icon: const Icon(Icons.copy_rounded, size: 18),
                      label: const Text('نسخ'),
                    ),
                    OutlinedButton.icon(
                      onPressed: () async {
                        final res = await ref
                            .read(savedDesignsProvider.notifier)
                            .toggleShare(design.id, !design.isPublic);
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                res['isPublic'] == true
                                    ? 'تم تفعيل رابط المشاركة'
                                    : 'تم إيقاف المشاركة العامة',
                              ),
                            ),
                          );
                        }
                      },
                      icon: Icon(
                        design.isPublic
                            ? Icons.public_rounded
                            : Icons.share_outlined,
                        size: 18,
                      ),
                      label: Text(design.isPublic ? 'عام' : 'مشاركة'),
                    ),
                    IconButton(
                      tooltip: 'حذف التصميم',
                      icon: const Icon(Icons.delete_outline_rounded),
                      onPressed: () async {
                        final confirmed = await showDialog<bool>(
                          context: context,
                          builder: (ctx) => AlertDialog(
                            title: const Text('حذف التصميم'),
                            content: const Text(
                              'هل أنت متأكد من حذف هذا التصميم المحفوظ؟',
                            ),
                            actions: [
                              TextButton(
                                onPressed: () => Navigator.pop(ctx, false),
                                child: const Text('إلغاء'),
                              ),
                              FilledButton(
                                onPressed: () => Navigator.pop(ctx, true),
                                child: const Text('حذف'),
                              ),
                            ],
                          ),
                        );
                        if (confirmed == true) {
                          await ref
                              .read(savedDesignsProvider.notifier)
                              .deleteDesign(design.id);
                        }
                      },
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
