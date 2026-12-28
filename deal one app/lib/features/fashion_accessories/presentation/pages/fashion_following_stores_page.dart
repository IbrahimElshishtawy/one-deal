import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:market_space/features/fashion_accessories/presentation/providers/fashion_workspace_providers.dart';
import 'package:market_space/features/fashion_accessories/presentation/theme/fashion_dark_tokens.dart';

/// Followed Fashion Stores ("المتاجر التي أتابعها").
class FashionFollowingStoresPage extends ConsumerWidget {
  const FashionFollowingStoresPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncStores = ref.watch(fashionFollowedStoresProvider);

    return Scaffold(
      backgroundColor: FashionDarkTokens.canvas,
      appBar: AppBar(
        title: const Text('المتاجر التي أتابعها'),
        backgroundColor: FashionDarkTokens.surface,
      ),
      body: asyncStores.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => Center(
          child: FilledButton(
            onPressed: () => ref.invalidate(fashionFollowedStoresProvider),
            child: const Text('إعادة المحاولة'),
          ),
        ),
        data: (stores) {
          if (stores.isEmpty) {
            return const Center(
              child: Text(
                'لا تتابع أي متاجر أزياء حالياً',
                style: TextStyle(color: Colors.white70),
              ),
            );
          }
          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: stores.length,
            itemBuilder: (_, i) {
              final s = stores[i];
              return Card(
                color: FashionDarkTokens.surface,
                margin: const EdgeInsets.only(bottom: 10),
                child: ListTile(
                  leading: const CircleAvatar(
                    backgroundColor: FashionDarkTokens.surfaceElevated,
                    child: Icon(Icons.storefront_rounded, color: FashionDarkTokens.amber),
                  ),
                  title: Text(
                    'متجر #${s['storeAccountId']}',
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
                  ),
                  trailing: OutlinedButton(
                    onPressed: () async {
                      await ref
                          .read(fashionWorkspaceDataSourceProvider)
                          .unfollowStore('${s['storeAccountId']}');
                      ref.invalidate(fashionFollowedStoresProvider);
                    },
                    child: const Text('إلغاء المتابعة'),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
