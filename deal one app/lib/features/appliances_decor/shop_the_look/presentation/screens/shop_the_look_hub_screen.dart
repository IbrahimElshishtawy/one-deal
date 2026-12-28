import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:market_space/core/navigation/drawer/config/categories/appliances_drawer.dart';
import 'package:market_space/core/navigation/presentation/widgets/deal_one_section_bottom_nav.dart';
import 'package:market_space/core/providers/core_providers.dart';
import 'package:market_space/features/appliances_decor/shop_the_look/domain/models/look_design_model.dart';
import 'package:market_space/features/appliances_decor/shop_the_look/presentation/widgets/interactive_look_viewer.dart';

const _roomTemplates = <Map<String, String>>[
  {
    'slug': 'LIVING_ROOM',
    'titleAr': 'تنسيق غرفة معيشة عصرية',
    'titleEn': 'Modern Living Room Setup',
    'descAr': 'تشكيلة متكاملة من الأجهزة والديكور لغرفة معيشة مريحة وعملية',
    'descEn': 'Curated appliances and decor for a modern living room',
  },
  {
    'slug': 'KITCHEN',
    'titleAr': 'تجهيز مطبخ متكامل',
    'titleEn': 'Complete Smart Kitchen',
    'descAr': 'أهم أجهزة المطبخ العصرية بأسعار تنافسية وتوصيل سريع',
    'descEn': 'Essential modern kitchen appliances with fast delivery',
  },
  {
    'slug': 'BEDROOM',
    'titleAr': 'تنسيق غرفة نوم هادئة',
    'titleEn': 'Cozy Bedroom Essentials',
    'descAr': 'أجهزة تكييف وإضاءة وديكور لنوم هادئ ومريح',
    'descEn': 'Cooling, lighting, and decor essentials for your bedroom',
  },
  {
    'slug': 'OFFICE',
    'titleAr': 'ركن مكتب منزلي عملي',
    'titleEn': 'Home Office Corner',
    'descAr': 'تجهيزات مكتبية وإضاءة وأجهزة ذكية لزيادة الإنتاجية',
    'descEn': 'Smart workspace setup for focus and productivity',
  },
  {
    'slug': 'DINING',
    'titleAr': 'تنسيق غرفة سفرة أنيقة',
    'titleEn': 'Elegant Dining Space',
    'descAr': 'قطع ديكور وإضاءة مميزة لغرفة السفرة',
    'descEn': 'Decor and lighting picks for your dining area',
  },
  {
    'slug': 'BATHROOM',
    'titleAr': 'تجهيزات حمام عصري',
    'titleEn': 'Modern Bathroom Setup',
    'descAr': 'سخانات وإكسسوارات حمام عالية الجودة',
    'descEn': 'Quality heaters and modern bathroom accessories',
  },
];

final _shopTheLookListProvider = FutureProvider.autoDispose
    .family<List<LookDesignModel>, String?>((ref, roomType) async {
      final api = ref.watch(apiClientProvider);

      // 1. Try curated backend looks first.
      try {
        final res = await api.get(
          '/marketplace/electronics-decor/looks',
          queryParameters: {
            if (roomType != null && roomType.isNotEmpty) 'roomSlug': roomType,
            'limit': 20,
          },
        );
        final raw = res.data;
        final unwrapped =
            raw is Map && raw['data'] != null ? raw['data'] : raw;
        List<Map<String, dynamic>> rawLooks = const [];
        if (unwrapped is List) {
          rawLooks = unwrapped
              .whereType<Map>()
              .map((e) => Map<String, dynamic>.from(e))
              .toList();
        } else if (unwrapped is Map && unwrapped['items'] is List) {
          rawLooks = (unwrapped['items'] as List)
              .whereType<Map>()
              .map((e) => Map<String, dynamic>.from(e))
              .toList();
        }
        if (rawLooks.isNotEmpty) {
          return rawLooks.map(LookDesignModel.fromJson).toList(growable: false);
        }
      } catch (_) {
        // Fall through to dynamic room looks built from real section listings.
      }

      // 2. Build interactive shoppable room looks from real home-appliances listings.
      final listingsRes = await api.get(
        '/listings',
        queryParameters: {'sectionSlug': 'home-appliances', 'limit': 24},
      );
      final raw = listingsRes.data;
      final unwrapped = raw is Map && raw['data'] != null ? raw['data'] : raw;
      final items = (unwrapped is Map && unwrapped['items'] is List
              ? unwrapped['items'] as List
              : (unwrapped is List ? unwrapped : const []))
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList(growable: false);

      if (items.isEmpty) return const [];

      final targetTemplates = (roomType != null && roomType.isNotEmpty)
          ? _roomTemplates.where((t) => t['slug'] == roomType).toList()
          : _roomTemplates.take(3).toList();

      const hotspotCoords = <(double, double)>[
        (28, 36),
        (68, 42),
        (46, 68),
        (74, 72),
      ];

      final builtLooks = <LookDesignModel>[];
      for (var tIdx = 0; tIdx < targetTemplates.length; tIdx++) {
        final tpl = targetTemplates[tIdx];
        final start = (tIdx * 3) % items.length;
        final chunk = <Map<String, dynamic>>[];
        for (var i = 0; i < 4 && i < items.length; i++) {
          chunk.add(items[(start + i) % items.length]);
        }

        String? coverUrl;
        final hotspots = <LookHotspotModel>[];
        for (var i = 0; i < chunk.length; i++) {
          final item = chunk[i];
          final id = item['id']?.toString() ?? '';
          final title = item['title']?.toString() ?? '';
          final price = (item['price'] as num?)?.toDouble() ?? 0;
          final currency = item['currency']?.toString() ?? 'EGP';
          final images = item['images'] as List?;
          final imageUrl = item['thumbnailUrl']?.toString() ??
              item['imageUrl']?.toString() ??
              (images != null && images.isNotEmpty
                  ? (images.first is Map
                      ? (images.first as Map)['url']?.toString()
                      : images.first?.toString())
                  : null);
          coverUrl ??= (imageUrl != null && imageUrl.isNotEmpty)
              ? imageUrl
              : null;

          final coords = hotspotCoords[i % hotspotCoords.length];
          hotspots.add(
            LookHotspotModel(
              id: 'hs_${tpl['slug']}_$i',
              listingId: id,
              xPercent: coords.$1,
              yPercent: coords.$2,
              labelAr: title,
              labelEn: title,
              sortOrder: i,
              product: LookHotspotProductModel(
                id: id,
                title: title,
                price: price,
                currency: currency,
                imageUrl: imageUrl,
                availabilityStatus: 'available',
                availableQuantity: 5,
                isAvailable: true,
              ),
            ),
          );
        }

        builtLooks.add(
          LookDesignModel(
            id: 'auto_look_${tpl['slug']}',
            slug: tpl['slug']!.toLowerCase(),
            titleAr: tpl['titleAr']!,
            titleEn: tpl['titleEn']!,
            descriptionAr: tpl['descAr'],
            descriptionEn: tpl['descEn'],
            roomSlug: tpl['slug'],
            imageUrl: coverUrl ?? '',
            version: 1,
            sortOrder: tIdx,
            availableProductsCount: hotspots.length,
            hotspots: hotspots,
          ),
        );
      }

      return builtLooks;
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
    ('living-room', 'غرفة المعيشة'),
    ('bedroom', 'غرفة النوم'),
    ('kitchen', 'المطبخ'),
    ('office', 'المكتب'),
    ('dining', 'السفرة'),
    ('bathroom', 'الحمام'),
  ];

  @override
  Widget build(BuildContext context) {
    final asyncLooks = ref.watch(_shopTheLookListProvider(_roomType));
    final bottomClearance = MediaQuery.paddingOf(context).bottom + 104;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: _bg,
        extendBody: true,
        drawer: const AppliancesDrawer(),
        bottomNavigationBar: const DealOneSectionBottomNav(
          sectionId: 'home-appliances',
          activeTabId: 'shop_the_look',
        ),
        appBar: AppBar(
          backgroundColor: _card,
          foregroundColor: Colors.white,
          elevation: 0,
          leading: Builder(
            builder: (ctx) => IconButton(
              icon: const Icon(Icons.menu_rounded),
              tooltip: 'القائمة',
              onPressed: () => Scaffold.of(ctx).openDrawer(),
            ),
          ),
          title: const Text(
            'نسّق مساحتك — Shop the Look',
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w800,
              fontSize: 16,
            ),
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
              child: RefreshIndicator(
                color: _amber,
                onRefresh: () async {
                  ref.invalidate(_shopTheLookListProvider(_roomType));
                  await ref
                      .read(_shopTheLookListProvider(_roomType).future)
                      .catchError((_) => const <LookDesignModel>[]);
                },
                child: asyncLooks.when(
                  loading: () =>
                      const Center(child: CircularProgressIndicator()),
                  error: (_, _) => Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text(
                          'تعذر تحميل تصميمات الغرف حالياً',
                          style: TextStyle(color: Colors.redAccent),
                        ),
                        TextButton(
                          onPressed: () => ref.invalidate(
                            _shopTheLookListProvider(_roomType),
                          ),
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
                      padding: EdgeInsets.fromLTRB(16, 4, 16, bottomClearance),
                      itemCount: looks.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 14),
                      itemBuilder: (context, idx) {
                        final look = looks[idx];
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
                                content: Text(
                                  'تمت إضافة $added منتجات إلى السلة',
                                ),
                              ),
                            );
                          },
                        );
                      },
                    );
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
