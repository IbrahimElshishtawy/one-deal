import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:market_space/core/providers/core_providers.dart';

final _shopTheLookListProvider = FutureProvider.autoDispose
    .family<List<Map<String, dynamic>>, String?>((ref, roomType) async {
      final api = ref.watch(apiClientProvider);
      final res = await api.get(
        '/public/electronics-decor/shop-the-look',
        queryParameters: {
          if (roomType != null && roomType.isNotEmpty) 'roomType': roomType,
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
  static const _border = Color(0xFF2A2F36);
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
                      final look = looks[idx];
                      final title =
                          look['titleAr']?.toString() ??
                          look['title']?.toString() ??
                          'تصميم منزلي';
                      final hotspots = (look['hotspots'] as List?) ?? const [];
                      return Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: _card,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: _border),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              title,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 15.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              '${hotspots.length} منتج مرتبط داخل التصميم',
                              style: const TextStyle(
                                color: _amber,
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            if (hotspots.isNotEmpty) ...[
                              const SizedBox(height: 10),
                              Wrap(
                                spacing: 8,
                                runSpacing: 6,
                                children: hotspots
                                    .whereType<Map>()
                                    .take(4)
                                    .map((h) {
                                      final listingId =
                                          h['listingId']?.toString() ?? '';
                                      final label =
                                          h['labelAr']?.toString() ??
                                          h['label']?.toString() ??
                                          'منتج';
                                      return ActionChip(
                                        backgroundColor: const Color(0xFF232730),
                                        label: Text(
                                          label,
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 12,
                                          ),
                                        ),
                                        onPressed: listingId.isEmpty
                                            ? null
                                            : () => context.push(
                                                '/listings/$listingId',
                                              ),
                                      );
                                    })
                                    .toList(),
                              ),
                            ],
                          ],
                        ),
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
