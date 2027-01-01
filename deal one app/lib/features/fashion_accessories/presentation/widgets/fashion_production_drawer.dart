import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:market_space/core/routing/route_names.dart';
import 'package:market_space/features/fashion_accessories/presentation/providers/fashion_workspace_providers.dart';
import 'package:market_space/features/fashion_accessories/presentation/theme/fashion_dark_tokens.dart';

/// Production Dynamic Drawer for Fashion & Accessories ("الأزياء والإكسسوارات").
///
/// - Renders Buyer Drawer (4 structured groups, resilient fallback when offline/guest).
/// - Renders Dynamic Seller Drawer (5 groups filtered by backend-verified
///   Fashion business activities & permissions in Fashion Seller Studio).
class FashionProductionDrawer extends ConsumerWidget {
  const FashionProductionDrawer({super.key});

  IconData _resolveIcon(String key) {
    switch (key) {
      case 'history':
        return Icons.history_rounded;
      case 'favorite_border':
        return Icons.favorite_border_rounded;
      case 'storefront':
        return Icons.storefront_outlined;
      case 'local_offer':
        return Icons.local_offer_outlined;
      case 'straighten':
        return Icons.straighten_rounded;
      case 'style':
        return Icons.style_outlined;
      case 'shopping_bag':
        return Icons.shopping_bag_outlined;
      case 'assignment_return':
        return Icons.assignment_return_outlined;
      case 'local_shipping':
        return Icons.local_shipping_outlined;
      case 'receipt_long':
        return Icons.receipt_long_outlined;
      case 'chat_bubble':
        return Icons.chat_bubble_outline_rounded;
      case 'support_agent':
        return Icons.support_agent_outlined;
      case 'notifications':
        return Icons.notifications_outlined;
      case 'tune':
        return Icons.tune_rounded;
      case 'palette':
        return Icons.palette_outlined;
      case 'collections_bookmark':
        return Icons.collections_bookmark_outlined;
      case 'location_on':
        return Icons.location_on_outlined;
      case 'inventory_2':
        return Icons.inventory_2_outlined;
      case 'unpublished':
        return Icons.unpublished_outlined;
      case 'report_problem':
        return Icons.report_problem_outlined;
      case 'price_change':
        return Icons.price_change_outlined;
      case 'point_of_sale':
        return Icons.point_of_sale_outlined;
      case 'star_rate':
        return Icons.star_outline_rounded;
      case 'campaign':
        return Icons.campaign_outlined;
      case 'checkroom':
        return Icons.checkroom_outlined;
      case 'insights':
        return Icons.insights_rounded;
      case 'groups':
        return Icons.groups_outlined;
      case 'account_balance_wallet':
        return Icons.account_balance_wallet_outlined;
      default:
        return Icons.chevron_left_rounded;
    }
  }

  static const Map<String, dynamic> _safeBuyerFallback = {
    'isSeller': false,
    'activeActivities': [],
    'sellerDrawer': [],
    'buyerDrawer': [
      {
        'id': 'fashion_b_discovery',
        'titleAr': 'اكتشف وتسوق',
        'items': [
          {
            'id': 'fash_b_stores',
            'labelAr': 'المتاجر والعلامات التجارية',
            'iconKey': 'storefront',
            'route': '/stores/fashion',
          },
          {
            'id': 'fash_b_favorites',
            'labelAr': 'المفضلة',
            'iconKey': 'favorite_border',
            'route': RouteNames.fashionFavorites,
          },
          {
            'id': 'fash_b_viewed',
            'labelAr': 'شوهدت مؤخراً',
            'iconKey': 'history',
            'route': '/fashion/wishlists?tab=viewed',
          },
          {
            'id': 'fash_b_coupons',
            'labelAr': 'العروض والكوبونات',
            'iconKey': 'local_offer',
            'route': '/fashion/coupons',
          },
          {
            'id': 'fash_b_following',
            'labelAr': 'المتاجر التي أتابعها',
            'iconKey': 'storefront',
            'route': '/fashion/following',
          },
        ],
      },
      {
        'id': 'fashion_b_experience',
        'titleAr': 'إدارة تجربة التسوق',
        'items': [
          {
            'id': 'fash_b_my_sizes',
            'labelAr': 'مقاساتي الشخصية',
            'iconKey': 'straighten',
            'route': '/fashion/sizes',
          },
          {
            'id': 'fash_b_preferences',
            'labelAr': 'تفضيلات الأزياء',
            'iconKey': 'style',
            'route': '/fashion/sizes?tab=preferences',
          },
          {
            'id': 'fash_b_orders',
            'labelAr': 'سجل الطلبات',
            'iconKey': 'shopping_bag',
            'route': RouteNames.fashionOrders,
          },
          {
            'id': 'fash_b_returns',
            'labelAr': 'الإرجاع والاستبدال',
            'iconKey': 'assignment_return',
            'route': '/fashion/returns',
          },
          {
            'id': 'fash_b_transactions',
            'labelAr': 'مركز المعاملات',
            'iconKey': 'receipt_long',
            'route': '/transactions/buyer?section=fashion',
          },
        ],
      },
      {
        'id': 'fashion_b_support',
        'titleAr': 'المساعدة',
        'items': [
          {
            'id': 'fash_b_chat',
            'labelAr': 'المحادثات',
            'iconKey': 'chat_bubble',
            'route': '/conversations?section=fashion',
          },
          {
            'id': 'fash_b_support',
            'labelAr': 'خدمة العملاء',
            'iconKey': 'support_agent',
            'route': '/support?section=fashion',
          },
          {
            'id': 'fash_b_settings',
            'labelAr': 'الإعدادات',
            'iconKey': 'tune',
            'route': RouteNames.settings,
          },
        ],
      },
    ],
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncConfig = ref.watch(fashionWorkspaceDrawerProvider);
    final roleMode = ref.watch(fashionDrawerRoleModeProvider);

    return Drawer(
      key: const Key('fashion_production_drawer'),
      backgroundColor: FashionDarkTokens.surface,
      child: SafeArea(
        child: asyncConfig.when(
          loading: () => ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: 8,
            itemBuilder: (_, _) => Container(
              height: 40,
              margin: const EdgeInsets.only(bottom: 12),
              decoration: BoxDecoration(
                color: Colors.white10,
                borderRadius: BorderRadius.circular(10),
              ),
            ),
          ),
          error: (_, _) => _buildContent(
            context,
            ref,
            _safeBuyerFallback,
            roleMode,
            isFallback: true,
          ),
          data: (config) =>
              _buildContent(context, ref, config, roleMode, isFallback: false),
        ),
      ),
    );
  }

  Widget _buildContent(
    BuildContext context,
    WidgetRef ref,
    Map<String, dynamic> config,
    String roleMode, {
    required bool isFallback,
  }) {
    final isSeller = config['isSeller'] == true;
    final activeMode = (isSeller && roleMode == 'seller') ? 'seller' : 'buyer';
    final rawGroups =
        (activeMode == 'seller'
                ? config['sellerDrawer']
                : config['buyerDrawer'])
            as List? ??
        const [];
    final activeActivities = (config['activeActivities'] as List? ?? const [])
        .cast<Map>();

    return ListView(
      padding: const EdgeInsets.symmetric(vertical: 12),
      children: [
        if (isFallback)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 6),
            child: InkWell(
              onTap: () => ref.invalidate(fashionWorkspaceDrawerProvider),
              borderRadius: BorderRadius.circular(8),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: FashionDarkTokens.amber.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Row(
                  children: [
                    Icon(
                      Icons.refresh_rounded,
                      size: 15,
                      color: FashionDarkTokens.amber,
                    ),
                    SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        'عرض القائمة الأساسية — اضغط للتحديث',
                        style: TextStyle(
                          color: FashionDarkTokens.amber,
                          fontSize: 11,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Row(
            children: [
              Icon(Icons.checkroom_rounded, color: FashionDarkTokens.amber),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  'الأزياء والإكسسوارات',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
        ),
        if (isSeller) ...[
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            child: SegmentedButton<String>(
              segments: const [
                ButtonSegment(
                  value: 'buyer',
                  label: Text('المشتري'),
                  icon: Icon(Icons.shopping_bag_outlined, size: 16),
                ),
                ButtonSegment(
                  value: 'seller',
                  label: Text('استوديو البائع'),
                  icon: Icon(Icons.storefront_outlined, size: 16),
                ),
              ],
              selected: {activeMode},
              onSelectionChanged: (sel) {
                if (sel.isEmpty) return;
                ref.read(fashionDrawerRoleModeProvider.notifier).state =
                    sel.first;
              },
            ),
          ),
          if (activeMode == 'seller' && activeActivities.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
              child: Wrap(
                spacing: 6,
                runSpacing: 6,
                children: activeActivities
                    .map(
                      (a) => Chip(
                        label: Text(
                          (a['nameAr'] ?? a['slug'] ?? '').toString(),
                          style: const TextStyle(
                            fontSize: 11,
                            color: Colors.white,
                          ),
                        ),
                        backgroundColor: FashionDarkTokens.surfaceElevated,
                        side: const BorderSide(
                          color: FashionDarkTokens.amber,
                          width: 0.6,
                        ),
                        visualDensity: VisualDensity.compact,
                      ),
                    )
                    .toList(),
              ),
            ),
        ],
        const Divider(color: Colors.white12),
        for (final group in rawGroups.whereType<Map>()) ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: Text(
              (group['titleAr'] ?? '').toString(),
              style: const TextStyle(
                color: FashionDarkTokens.amber,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          for (final item
              in (group['items'] as List? ?? const []).whereType<Map>())
            ListTile(
              key: Key('fashion_drawer_${item['id']}'),
              dense: true,
              leading: Icon(
                _resolveIcon((item['iconKey'] ?? '').toString()),
                color: Colors.white70,
                size: 20,
              ),
              title: Text(
                (item['labelAr'] ?? '').toString(),
                style: const TextStyle(color: Colors.white, fontSize: 14),
              ),
              trailing: ((item['badgeCount'] as num?) ?? 0) > 0
                  ? Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: FashionDarkTokens.amber,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        '${item['badgeCount']}',
                        style: const TextStyle(
                          color: Colors.black,
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    )
                  : null,
              onTap: () {
                Navigator.of(context).maybePop();
                final rawRoute = (item['route'] ?? '').toString();
                final route = activeMode == 'buyer'
                    ? _resolveBuyerRoute(rawRoute)
                    : rawRoute;
                if (route.isNotEmpty) {
                  GoRouter.maybeOf(context)?.push(route);
                }
              },
            ),
        ],
      ],
    );
  }

  String _resolveBuyerRoute(String rawRoute) {
    final uri = Uri.tryParse(rawRoute);
    if (uri == null) return rawRoute;
    if (uri.path == RouteNames.scopedFavoritesFor('fashion')) {
      return RouteNames.fashionFavorites;
    }
    if (uri.path == RouteNames.myOrders &&
        (uri.queryParameters['categorySlug'] ??
                uri.queryParameters['category']) ==
            'fashion') {
      return RouteNames.fashionOrders;
    }
    return rawRoute;
  }
}
