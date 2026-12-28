import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:market_space/core/navigation/config/section_navigation_registry.dart';
import 'package:market_space/core/navigation/drawer/config/categories/appliances_drawer.dart';
import 'package:market_space/core/navigation/presentation/widgets/deal_one_section_bottom_nav.dart';
import 'package:market_space/core/providers/core_providers.dart';
import 'package:market_space/core/routing/route_names.dart';

final _homeLivingCartProvider =
    FutureProvider.autoDispose<Map<String, dynamic>>((ref) async {
      final api = ref.watch(apiClientProvider);
      final res = await api.get(
        '/cart',
        queryParameters: {'sectionSlug': 'home-appliances'},
      );
      final raw = res.data;
      if (raw is Map && raw['data'] is Map) {
        return Map<String, dynamic>.from(raw['data'] as Map);
      }
      return raw is Map ? Map<String, dynamic>.from(raw) : <String, dynamic>{};
    });

/// Home & Living — Dedicated Appliances & Decor Shopping Cart screen.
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
    if (_mutating || itemId.isEmpty) return;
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
    final bottomClearance = MediaQuery.paddingOf(context).bottom + 104;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: _bg,
        extendBody: true,
        drawer: const AppliancesDrawer(),
        bottomNavigationBar: const DealOneSectionBottomNav(
          sectionId: 'home-appliances',
          activeTabId: SectionNavigationRegistry.cartTabId,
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
            'سلة الأجهزة والديكور',
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w800,
              fontSize: 16,
            ),
          ),
        ),
        body: RefreshIndicator(
          color: _amber,
          onRefresh: () async {
            ref.invalidate(_homeLivingCartProvider);
            await ref
                .read(_homeLivingCartProvider.future)
                .catchError((_) => <String, dynamic>{});
          },
          child: asyncCart.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (_, _) => Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'تعذر تحميل سلة الأجهزة والديكور حالياً',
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
              final allItems = (cart['items'] as List?)
                      ?.whereType<Map>()
                      .map((e) => Map<String, dynamic>.from(e))
                      .toList() ??
                  const [];

              // Keep items belonging to home-appliances (or unscoped items returned by section query)
              final items = allItems.where((item) {
                final slug = item['sectionSlug']?.toString() ??
                    (item['listing'] is Map
                        ? (item['listing'] as Map)['sectionSlug']?.toString()
                        : null);
                return slug == null ||
                    slug.isEmpty ||
                    slug == 'home-appliances';
              }).toList(growable: false);

              if (items.isEmpty) {
                return ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: EdgeInsets.fromLTRB(24, 120, 24, bottomClearance),
                  children: [
                    const Icon(
                      Icons.shopping_cart_outlined,
                      size: 56,
                      color: Colors.white30,
                    ),
                    const SizedBox(height: 14),
                    const Text(
                      'سلة الأجهزة والديكور فارغة حالياً',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'أضف منتجات من قسم الأجهزة والديكور أو من صفحة نسّق مساحتك',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.white60, fontSize: 12.5),
                    ),
                    const SizedBox(height: 20),
                    Center(
                      child: FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: _amber,
                          foregroundColor: Colors.black,
                        ),
                        onPressed: () => context.go(RouteNames.homeAppliances),
                        icon: const Icon(Icons.explore_rounded, size: 18),
                        label: const Text(
                          'تصفح الأجهزة والديكور',
                          style: TextStyle(fontWeight: FontWeight.w800),
                        ),
                      ),
                    ),
                  ],
                );
              }

              // Group items by store (accountId / storeName)
              final grouped = <String, List<Map<String, dynamic>>>{};
              for (final item in items) {
                final store = item['storeName']?.toString() ??
                    item['sellerName']?.toString() ??
                    'متجر الأجهزة والديكور';
                grouped.putIfAbsent(store, () => []).add(item);
              }

              return ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: EdgeInsets.fromLTRB(16, 16, 16, bottomClearance),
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
                              Expanded(
                                child: Text(
                                  entry.key,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w800,
                                  ),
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
                                  fontWeight: FontWeight.w600,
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
      ),
    );
  }
}
