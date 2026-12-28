import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:market_space/features/fashion_accessories/presentation/providers/fashion_workspace_providers.dart';
import 'package:market_space/features/fashion_accessories/presentation/theme/fashion_dark_tokens.dart';

/// Fashion Returns & Exchanges ("الإرجاع والاستبدال").
class FashionReturnsPage extends ConsumerWidget {
  const FashionReturnsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncReturns = ref.watch(fashionBuyerReturnsProvider);

    return Scaffold(
      backgroundColor: FashionDarkTokens.canvas,
      appBar: AppBar(
        title: const Text('الإرجاع والاستبدال'),
        backgroundColor: FashionDarkTokens.surface,
      ),
      body: asyncReturns.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => Center(
          child: FilledButton(
            onPressed: () => ref.invalidate(fashionBuyerReturnsProvider),
            child: const Text('إعادة المحاولة'),
          ),
        ),
        data: (returns) {
          if (returns.isEmpty) {
            return const Center(
              child: Text(
                'لا توجد طلبات إرجاع أو استبدال حالياً',
                style: TextStyle(color: Colors.white70),
              ),
            );
          }
          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: returns.length,
            itemBuilder: (_, i) {
              final r = returns[i];
              return Card(
                color: FashionDarkTokens.surface,
                margin: const EdgeInsets.only(bottom: 10),
                child: ListTile(
                  leading: const Icon(
                    Icons.assignment_return_outlined,
                    color: FashionDarkTokens.amber,
                  ),
                  title: Text(
                    'طلب #${r['reference']} (${r['returnType']})',
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(
                    'السبب: ${r['reason']} • الكمية: ${r['quantity']} • الحالة: ${r['status']}',
                    style: const TextStyle(color: Colors.white60, fontSize: 12),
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
