import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:market_space/features/fashion_accessories/presentation/providers/fashion_workspace_providers.dart';
import 'package:market_space/features/fashion_accessories/presentation/theme/fashion_dark_tokens.dart';

/// Fashion Offers & Coupons ("العروض والكوبونات").
class FashionCouponsPage extends ConsumerWidget {
  const FashionCouponsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncCoupons = ref.watch(fashionCouponsProvider);

    return Scaffold(
      backgroundColor: FashionDarkTokens.canvas,
      appBar: AppBar(
        title: const Text('العروض والكوبونات'),
        backgroundColor: FashionDarkTokens.surface,
      ),
      body: asyncCoupons.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => Center(
          child: FilledButton(
            onPressed: () => ref.invalidate(fashionCouponsProvider),
            child: const Text('إعادة المحاولة'),
          ),
        ),
        data: (coupons) {
          if (coupons.isEmpty) {
            return const Center(
              child: Text(
                'لا توجد كوبونات متاحة حالياً',
                style: TextStyle(color: Colors.white70),
              ),
            );
          }
          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: coupons.length,
            itemBuilder: (context, i) {
              final c = coupons[i];
              final code = '${c['code'] ?? ''}';
              return Card(
                color: FashionDarkTokens.surface,
                margin: const EdgeInsets.only(bottom: 12),
                child: ListTile(
                  leading: const Icon(Icons.local_offer_rounded, color: FashionDarkTokens.amber),
                  title: Text(
                    '${c['titleAr'] ?? code}',
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                  ),
                  subtitle: Text(
                    'الكود: $code • الخصم: ${c['discountValue']}'
                    '${c['discountType'] == 'PERCENTAGE' ? '%' : ' EGP'}',
                    style: const TextStyle(color: Colors.white70, fontSize: 12),
                  ),
                  trailing: TextButton(
                    onPressed: () {
                      Clipboard.setData(ClipboardData(text: code));
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('تم نسخ الكود: $code')),
                      );
                    },
                    child: const Text('نسخ'),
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
