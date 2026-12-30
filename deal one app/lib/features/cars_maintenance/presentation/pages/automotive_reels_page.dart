import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:market_space/core/providers/core_providers.dart';
import 'package:market_space/core/routing/route_names.dart';
import 'package:market_space/features/cars_maintenance/presentation/theme/automotive_dark_tokens.dart';
import 'package:market_space/shared/widgets/app_network_image.dart';

final automotiveReelsProvider =
    FutureProvider<List<Map<String, dynamic>>>((ref) async {
      final api = ref.watch(apiClientProvider);
      final res = await api.get(
        '/listings',
        queryParameters: const {
          'categorySlug': 'cars-maintenance',
          'limit': 20,
        },
      );
      final raw = res.data;
      if (raw is List) {
        return raw
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
      }
      if (raw is Map) {
        final map = Map<String, dynamic>.from(raw);
        final candidate = map['data'] ?? map['items'];
        if (candidate is List) {
          return candidate
              .whereType<Map>()
              .map((e) => Map<String, dynamic>.from(e))
              .toList();
        }
        if (candidate is Map && candidate['items'] is List) {
          return (candidate['items'] as List)
              .whereType<Map>()
              .map((e) => Map<String, dynamic>.from(e))
              .toList();
        }
      }
      return const [];
    });

/// Automotive-only Reels feed (Tab 2 of Buyer Bottom Navigation).
/// Strictly scoped to `cars-maintenance` — never mixes Reels from other sections.
class AutomotiveReelsPage extends ConsumerStatefulWidget {
  final VoidCallback? onOpenDrawer;

  const AutomotiveReelsPage({super.key, this.onOpenDrawer});

  @override
  ConsumerState<AutomotiveReelsPage> createState() =>
      _AutomotiveReelsPageState();
}

class _AutomotiveReelsPageState extends ConsumerState<AutomotiveReelsPage> {
  final PageController _pageController = PageController();
  final Set<String> _likedIds = <String>{};

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reelsAsync = ref.watch(automotiveReelsProvider);

    return Scaffold(
      backgroundColor: AutomotiveDarkTokens.canvas,
      body: SafeArea(
        bottom: false,
        child: reelsAsync.when(
          loading: () => Container(
            color: AutomotiveDarkTokens.canvas,
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.end,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  height: 18,
                  width: 140,
                  decoration: BoxDecoration(
                    color: AutomotiveDarkTokens.surface,
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                const SizedBox(height: 10),
                Container(
                  height: 22,
                  width: 240,
                  decoration: BoxDecoration(
                    color: AutomotiveDarkTokens.surface,
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                const SizedBox(height: 110),
              ],
            ),
          ),
          error: (_, _) => Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.wifi_off_rounded,
                    color: Colors.redAccent,
                    size: 36,
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'تعذر تحميل فيديوهات السيارات.',
                    style: TextStyle(color: AutomotiveDarkTokens.textSecondary),
                  ),
                  const SizedBox(height: 14),
                  FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: AutomotiveDarkTokens.amber,
                      foregroundColor: Colors.black,
                    ),
                    onPressed: () => ref.invalidate(automotiveReelsProvider),
                    icon: const Icon(Icons.refresh_rounded, size: 18),
                    label: const Text(
                      'إعادة المحاولة',
                      style: TextStyle(fontWeight: FontWeight.w800),
                    ),
                  ),
                ],
              ),
            ),
          ),
          data: (items) {
            if (items.isEmpty) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.play_circle_outline_rounded,
                        color: AutomotiveDarkTokens.amber,
                        size: 42,
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'لا توجد فيديوهات سيارات متاحة حالياً',
                        style: TextStyle(
                          color: AutomotiveDarkTokens.textPrimary,
                          fontWeight: FontWeight.w800,
                          fontSize: 15,
                        ),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'ستظهر هنا مقاطع السيارات وقطع الغيار ومراكز الصيانة فور توفرها.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: AutomotiveDarkTokens.textSecondary,
                          fontSize: 12.5,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }

            return Stack(
              children: [
                PageView.builder(
                  controller: _pageController,
                  scrollDirection: Axis.vertical,
                  itemCount: items.length,
                  itemBuilder: (context, index) {
                    final item = items[index];
                    final id = '${item['id'] ?? index}';
                    final title =
                        '${item['titleAr'] ?? item['title'] ?? 'سيارة مميزة'}';
                    final price = '${item['price'] ?? ''}';
                    final currency = '${item['currency'] ?? 'EGP'}';
                    final imageUrl =
                        item['coverImageUrl'] as String? ??
                        item['thumbnailUrl'] as String? ??
                        '';
                    final isLiked = _likedIds.contains(id);

                    return Stack(
                      fit: StackFit.expand,
                      children: [
                        if (imageUrl.isNotEmpty)
                          AppNetworkImage(
                            imageUrl: imageUrl,
                            fit: BoxFit.cover,
                            errorWidget: _placeholderBg(),
                          )
                        else
                          _placeholderBg(),
                        Container(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                Colors.black.withValues(alpha: 0.45),
                                Colors.transparent,
                                Colors.black.withValues(alpha: 0.88),
                              ],
                            ),
                          ),
                        ),
                        // Bottom Listing Card & Actions
                        Positioned(
                          left: 16,
                          right: 16,
                          bottom: 110,
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 4,
                                      ),
                                      decoration: BoxDecoration(
                                        color: AutomotiveDarkTokens.amber
                                            .withValues(alpha: 0.2),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: const Text(
                                        'Automotive Reels',
                                        style: TextStyle(
                                          color: AutomotiveDarkTokens.amber,
                                          fontSize: 11,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      title,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 17,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                    if (price.isNotEmpty) ...[
                                      const SizedBox(height: 4),
                                      Text(
                                        '$price $currency',
                                        style: const TextStyle(
                                          color: AutomotiveDarkTokens.amber,
                                          fontSize: 15,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                    ],
                                    const SizedBox(height: 10),
                                    FilledButton.icon(
                                      style: FilledButton.styleFrom(
                                        backgroundColor:
                                            AutomotiveDarkTokens.amber,
                                        foregroundColor: Colors.black,
                                      ),
                                      onPressed: () => context.push(
                                        RouteNames.listingDetailFor(id),
                                      ),
                                      icon: const Icon(
                                        Icons.directions_car_rounded,
                                        size: 18,
                                      ),
                                      label: const Text(
                                        'عرض تفاصيل الإعلان',
                                        style: TextStyle(
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 12),
                              Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  IconButton(
                                    tooltip: 'المفضلة',
                                    onPressed: () async {
                                      final wasLiked = isLiked;
                                      setState(() {
                                        if (!wasLiked) {
                                          _likedIds.add(id);
                                        } else {
                                          _likedIds.remove(id);
                                        }
                                      });
                                      try {
                                        final api = ref.read(apiClientProvider);
                                        if (!wasLiked) {
                                          await api.post('/favorites', data: {'listingId': id});
                                        } else {
                                          await api.delete('/favorites/$id');
                                        }
                                      } catch (_) {
                                        if (mounted) {
                                          setState(() {
                                            if (!wasLiked) {
                                              _likedIds.remove(id);
                                            } else {
                                              _likedIds.add(id);
                                            }
                                          });
                                        }
                                      }
                                    },
                                    icon: Icon(
                                      isLiked
                                          ? Icons.favorite_rounded
                                          : Icons.favorite_border_rounded,
                                      color: isLiked
                                          ? Colors.redAccent
                                          : Colors.white,
                                      size: 28,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  IconButton(
                                    tooltip: 'مقارنة',
                                    onPressed: () async {
                                      try {
                                        await ref.read(apiClientProvider).post(
                                          '/automotive/activity/comparisons/items',
                                          data: {'listingId': id},
                                        );
                                      } catch (_) {}
                                      if (!context.mounted) return;
                                      context.push(RouteNames.carsCompare);
                                    },
                                    icon: const Icon(
                                      Icons.compare_arrows_rounded,
                                      color: Colors.white,
                                      size: 26,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  IconButton(
                                    tooltip: 'إبلاغ',
                                    onPressed: () async {
                                      try {
                                        await ref.read(apiClientProvider).post(
                                          '/reports',
                                          data: {
                                            'targetType': 'listing',
                                            'targetId': id,
                                            'reason': 'inappropriate_content',
                                          },
                                        );
                                        if (!context.mounted) return;
                                        ScaffoldMessenger.of(context).showSnackBar(
                                          const SnackBar(content: Text('تم إرسال البلاغ للمراجعة')),
                                        );
                                      } catch (_) {
                                        if (!context.mounted) return;
                                        ScaffoldMessenger.of(context).showSnackBar(
                                          const SnackBar(content: Text('تعذر إرسال البلاغ')),
                                        );
                                      }
                                    },
                                    icon: const Icon(
                                      Icons.flag_outlined,
                                      color: Colors.white70,
                                      size: 24,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    );
                  },
                ),
                // Top Overlay Bar
                Positioned(
                  top: 8,
                  left: 12,
                  right: 12,
                  child: Row(
                    children: [
                      if (widget.onOpenDrawer != null)
                        IconButton(
                          tooltip: 'القائمة',
                          onPressed: widget.onOpenDrawer,
                          icon: const Icon(
                            Icons.menu_rounded,
                            color: Colors.white,
                          ),
                        ),
                      const SizedBox(width: 6),
                      const Text(
                        'فيديوهات السيارات (Reels)',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                          fontSize: 16,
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

  Widget _placeholderBg() {
    return Container(
      color: AutomotiveDarkTokens.surface,
      child: const Center(
        child: Icon(
          Icons.directions_car_filled_rounded,
          size: 72,
          color: AutomotiveDarkTokens.amber,
        ),
      ),
    );
  }
}
