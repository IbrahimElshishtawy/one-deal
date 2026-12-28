import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:market_space/core/providers/core_providers.dart';

final _homeLivingCartProvider =
    FutureProvider.autoDispose<Map<String, dynamic>>((ref) async {
      final api = ref.watch(apiClientProvider);
      final res = await api.get('/cart');
      final raw = res.data;
      if (raw is Map && raw['data'] is Map) {
        return Map<String, dynamic>.from(raw['data'] as Map);
      }
      return raw is Map ? Map<String, dynamic>.from(raw) : <String, dynamic>{};
    });

/// Home & Living — Multi-Store Shopping Cart screen wired to `/api/v1/cart`.
class HomeLivingCartScreen extends ConsumerStatefulWidget {
  const HomeLivingCartScreen({super.key});

  @override
  ConsumerState<HomeLivingCartScreen> createState() =>
      _HomeLivingCartScreenState();
}

class _HomeLivingCartScreenState extends ConsumerState<HomeLivingCartScreen> {
  static const _bg = Color(0xFF0F1115);
  static const _card = Color(0xFF1A1D21);
  static const _border = Color(0xFF2A2F36);
  static const _amber = Color(0xFFF59E0B);

  bool _mutating = false;

  Future<void> _removeItem(String itemId) async {
    if (_mutating) return;
    setState(() => _mutating = true);
    try {
      await ref.read(apiClientProvider).delete('/cart/items/$itemId');
      ref.invalidate(_homeLivingCartProvider);
    } finally {
      if (mounted) setState(() => _mutating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final asyncCart = ref.watch(_homeLivingCartProvider);

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: _bg,
        appBar: AppBar(
          backgroundColor: _card,
          title: const Text(
            'السلة متعددة المتاجر',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800),
          ),
        ),
        body: asyncCart.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (_, _) => Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'تعذر تحميل السلة حالياً',
                  style: TextStyle(color: Colors.redAccent),
                ),
                TextButton(
                  onPressed: () => ref.invalidate(_homeLivingCartProvider),
                  child: const Text('إعادة المحاولة'),
                ),
              ],
            ),
          ),
          data: (cart) {
            final items = (cart['items'] as List?)
                    ?.whereType<Map>()
                    .map((e) => Map<String, dynamic>.from(e))
                    .toList() ??
                const [];
            if (items.isEmpty) {
              return const Center(
                child: Text(
                  'سلة التسوق فارغة حالياً',
                  style: TextStyle(color: Colors.white60),
                ),
              );
            }

            // Group items by store (accountId / storeName)
            final grouped = <String, List<Map<String, dynamic>>>{};
            for (final item in items) {
              final store =
                  item['storeName']?.toString() ??
                  item['sellerName']?.toString() ??
                  'متجر';
              grouped.putIfAbsent(store, () => []).add(item);
            }

            return ListView(
              padding: const EdgeInsets.all(16),
              children: [
                for (final entry in grouped.entries)
                  Container(
                    margin: const EdgeInsets.only(bottom: 14),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: _card,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: _border),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(
                              Icons.storefront_rounded,
                              color: _amber,
                              size: 18,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              entry.key,
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                        const Divider(color: Colors.white12, height: 18),
                        for (final item in entry.value)
                          ListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text(
                              item['title']?.toString() ?? 'منتج',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 14,
                              ),
                            ),
                            subtitle: Text(
                              'الكمية: ${item['quantity'] ?? 1} • السعر: ${item['unitPrice'] ?? item['price'] ?? 0} ج.م',
                              style: const TextStyle(
                                color: Colors.white60,
                                fontSize: 12,
                              ),
                            ),
                            trailing: IconButton(
                              icon: const Icon(
                                Icons.delete_outline,
                                color: Colors.redAccent,
                              ),
                              onPressed: _mutating
                                  ? null
                                  : () => _removeItem(
                                      item['id']?.toString() ?? '',
                                    ),
                            ),
                          ),
                      ],
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}
