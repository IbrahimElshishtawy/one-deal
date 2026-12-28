import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:market_space/core/providers/core_providers.dart';
import 'package:market_space/features/appliances_decor/shop_the_look/domain/models/look_design_model.dart';
import 'package:market_space/features/appliances_decor/shop_the_look/presentation/widgets/interactive_look_viewer.dart';

final _shopTheLookListProvider = FutureProvider.autoDispose
    .family<List<Map<String, dynamic>>, String?>((ref, roomType) async {
      final api = ref.watch(apiClientProvider);
      final res = await api.get(
        '/marketplace/electronics-decor/looks',
        queryParameters: {
          if (roomType != null && roomType.isNotEmpty) 'roomSlug': roomType,
          'limit': 20,
        },
      );
      final raw = res.data;
      final unwrapped = raw is Map && raw['data'] != null ? raw['data'] : raw;
      if (unwrapped is List) {
        return unwrapped
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
      }
      if (unwrapped is Map && unwrapped['items'] is List) {
        return (unwrapped['items'] as List)
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
      }
      return const [];
    });

/// Home & Living — "نسّق مساحتك" (Shop the Look) dedicated hub screen.
class ShopTheLookHubScreen extends ConsumerStatefulWidget {
  const ShopTheLookHubScreen({super.key});

  @override
  ConsumerState<ShopTheLookHubScreen> createState() =>
      _ShopTheLookHubScreenState();
}

class _ShopTheLookHubScreenState extends ConsumerState<ShopTheLookHubScreen> {
  static const _bg = Color(0xFF0F1115);
  static const _card = Color(0xFF1A1D21);
  static const _amber = Color(0xFFF59E0B);

  String? _roomType;

  static const _rooms = <(String?, String)>[
    (null, 'الكل'),
    ('LIVING_ROOM', 'غرفة المعيشة'),
    ('BEDROOM', 'غرفة النوم'),
    ('KITCHEN', 'المطبخ'),
    ('OFFICE', 'المكتب'),
    ('DINING', 'السفرة'),
    ('BATHROOM', 'الحمام'),
  ];

  @override
  Widget build(BuildContext context) {
    final asyncLooks = ref.watch(_shopTheLookListProvider(_roomType));

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: _bg,
        appBar: AppBar(
          backgroundColor: _card,
          title: const Text(
            'نسّق مساحتك — Shop the Look',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800),
          ),
        ),
        body: Column(
          children: [
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              child: Row(
                children: _rooms.map((r) {
                  final selected = _roomType == r.$1;
                  return Padding(
                    padding: const EdgeInsetsDirectional.only(end: 8),
                    child: ChoiceChip(
                      label: Text(r.$2),
                      selected: selected,
                      selectedColor: _amber,
                      backgroundColor: _card,
                      labelStyle: TextStyle(
                        color: selected ? Colors.black : Colors.white70,
                        fontWeight: FontWeight.w700,
                      ),
                      onSelected: (_) => setState(() => _roomType = r.$1),
                    ),
                  );
                }).toList(),
              ),
            ),
            Expanded(
              child: asyncLooks.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (_, _) => Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text(
                        'تعذر تحميل تصميمات الغرف حالياً',
                        style: TextStyle(color: Colors.redAccent),
                      ),
                      TextButton(
                        onPressed: () =>
                            ref.invalidate(_shopTheLookListProvider(_roomType)),
                        child: const Text('إعادة المحاولة'),
                      ),
                    ],
                  ),
                ),
                data: (looks) {
                  if (looks.isEmpty) {
                    return const Center(
                      child: Text(
                        'لا توجد تصميمات متاحة لهذه الغرفة حالياً',
                        style: TextStyle(color: Colors.white60),
                      ),
                    );
                  }
                  return ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: looks.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 14),
                    itemBuilder: (context, idx) {
                      final look = LookDesignModel.fromJson(looks[idx]);
                      return InteractiveLookViewer(
                        look: look,
                        onProductTap: (product) {
                          context.push('/listings/${product.id}');
                        },
                        onAddToCart: (product) async {
                          try {
                            await ref.read(apiClientProvider).post(
                              '/cart/items',
                              data: {'listingId': product.id, 'quantity': 1},
                            );
                            if (!context.mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  'تمت إضافة "${product.title}" إلى السلة',
                                ),
                              ),
                            );
                          } catch (_) {
                            if (!context.mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('تعذر إضافة المنتج للسلة حالياً'),
                              ),
                            );
                          }
                        },
                        onAddAllToCart: (products) async {
                          var added = 0;
                          for (final p in products) {
                            try {
                              await ref.read(apiClientProvider).post(
                                '/cart/items',
                                data: {'listingId': p.id, 'quantity': 1},
                              );
                              added++;
                            } catch (_) {}
                          }
                          if (!context.mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('تمت إضافة $added منتجات إلى السلة'),
                            ),
                          );
                        },
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
