import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:market_space/features/cars_maintenance/presentation/providers/automotive_workspace_providers.dart';
import 'package:market_space/features/cars_maintenance/presentation/theme/automotive_dark_tokens.dart';

/// Production Dynamic Drawer for Cars & Maintenance ("السيارات والصيانة").
///
/// - Renders Buyer Drawer (4 structured groups, no bottom-nav duplication).
/// - Renders Dynamic Seller Drawer (5 groups filtered by backend-verified
///   active business activities & permissions in a unified Seller Workspace).
class CarsProductionDrawer extends ConsumerWidget {
  const CarsProductionDrawer({super.key});

  IconData _resolveIcon(String key) {
    switch (key) {
      case 'favorite':
        return Icons.favorite_outline_rounded;
      case 'compare_arrows':
        return Icons.compare_arrows_rounded;
      case 'history':
        return Icons.history_rounded;
      case 'chat_bubble':
        return Icons.chat_bubble_outline_rounded;
      case 'question_answer':
        return Icons.question_answer_outlined;
      case 'fact_check':
        return Icons.fact_check_outlined;
      case 'event_note':
        return Icons.event_note_outlined;
      case 'folder_shared':
        return Icons.folder_shared_outlined;
      case 'garage':
        return Icons.garage_outlined;
      case 'request_quote':
        return Icons.request_quote_outlined;
      case 'build_circle':
        return Icons.build_circle_outlined;
      case 'verified_user':
        return Icons.verified_user_outlined;
      case 'notifications':
        return Icons.notifications_outlined;
      case 'receipt_long':
        return Icons.receipt_long_outlined;
      case 'support_agent':
        return Icons.support_agent_outlined;
      case 'tune':
        return Icons.tune_rounded;
      case 'storefront':
        return Icons.storefront_outlined;
      case 'location_on':
        return Icons.location_on_outlined;
      case 'groups':
        return Icons.groups_outlined;
      case 'admin_panel_settings':
        return Icons.admin_panel_settings_outlined;
      case 'schedule':
        return Icons.schedule_rounded;
      case 'inventory_2':
        return Icons.inventory_2_outlined;
      case 'local_offer':
        return Icons.local_offer_outlined;
      case 'description':
        return Icons.description_outlined;
      case 'insights':
        return Icons.insights_rounded;
      case 'handyman':
        return Icons.handyman_outlined;
      case 'engineering':
        return Icons.engineering_outlined;
      case 'settings_suggest':
        return Icons.settings_suggest_outlined;
      case 'star_rate':
        return Icons.star_outline_rounded;
      case 'account_balance_wallet':
        return Icons.account_balance_wallet_outlined;
      case 'bar_chart':
        return Icons.bar_chart_rounded;
      case 'folder':
        return Icons.folder_outlined;
      default:
        return Icons.chevron_right_rounded;
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncConfig = ref.watch(carsWorkspaceDrawerProvider);
    final roleMode = ref.watch(carsDrawerRoleModeProvider);

    return Drawer(
      key: const Key('cars_production_drawer'),
      backgroundColor: AutomotiveDarkTokens.surface,
      child: SafeArea(
        child: asyncConfig.when(
          loading: () => const _DrawerSkeleton(),
          error: (err, _) => _buildDrawerContent(
            context,
            ref,
            _safeBuyerFallbackConfig,
            roleMode,
            isFallback: true,
          ),
          data: (config) => _buildDrawerContent(
            context,
            ref,
            config,
            roleMode,
            isFallback: false,
          ),
        ),
      ),
    );
  }

  static const Map<String, dynamic> _safeBuyerFallbackConfig = {
    'isSeller': false,
    'activeActivities': [],
    'sellerDrawer': [],
    'buyerDrawer': [
      {
        'id': 'buyer_account_activity',
        'titleAr': 'حسابي ونشاطي',
        'items': [
          {
            'id': 'cars_b_favorites',
            'labelAr': 'السيارات والخدمات المفضلة',
            'iconKey': 'favorite',
            'route': '/sections/cars/favorites',
          },
          {
            'id': 'cars_b_compare',
            'labelAr': 'مقارنة السيارات',
            'iconKey': 'compare_arrows',
            'route': '/compare?section=cars',
          },
          {
            'id': 'cars_b_search_history',
            'labelAr': 'سجل البحث والمشاهدة',
            'iconKey': 'history',
            'route': '/search?section=cars&tab=history',
          },
          {
            'id': 'cars_b_conversations',
            'labelAr': 'المحادثات',
            'iconKey': 'chat_bubble',
            'route': '/conversations?category=cars',
          },
        ],
      },
      {
        'id': 'buyer_cars',
        'titleAr': 'السيارات',
        'items': [
          {
            'id': 'cars_b_inquiries',
            'labelAr': 'استفسارات السيارات',
            'iconKey': 'question_answer',
            'route': '/transactions?section=cars&type=inquiries',
          },
          {
            'id': 'cars_b_inspections',
            'labelAr': 'تقارير الفحص',
            'iconKey': 'fact_check',
            'route': '/cars/garage?tab=inspections',
          },
          {
            'id': 'cars_b_viewings',
            'labelAr': 'سجل المعاينات',
            'iconKey': 'event_note',
            'route': '/viewings?section=cars',
          },
          {
            'id': 'cars_b_documents',
            'labelAr': 'مستندات السيارات',
            'iconKey': 'folder_shared',
            'route': '/cars/garage?tab=documents',
          },
        ],
      },
      {
        'id': 'buyer_maintenance',
        'titleAr': 'الصيانة',
        'items': [
          {
            'id': 'cars_b_my_garage',
            'labelAr': 'ملف سياراتي (My Garage)',
            'iconKey': 'garage',
            'route': '/cars/garage',
          },
          {
            'id': 'cars_b_quotations',
            'labelAr': 'تقديرات وفواتير الصيانة',
            'iconKey': 'request_quote',
            'route': '/cars/maintenance-requests',
          },
          {
            'id': 'cars_b_work_orders',
            'labelAr': 'موافقات الإصلاح وسجل الصيانة',
            'iconKey': 'build_circle',
            'route': '/cars/work-orders',
          },
          {
            'id': 'cars_b_warranty',
            'labelAr': 'الضمان وسجل الإصلاحات',
            'iconKey': 'verified_user',
            'route': '/cars/garage?tab=warranty',
          },
        ],
      },
      {
        'id': 'buyer_settings',
        'titleAr': 'الإعدادات والخدمات',
        'items': [
          {
            'id': 'cars_b_notifications',
            'labelAr': 'إعدادات التنبيهات',
            'iconKey': 'notifications',
            'route': '/notifications/settings?section=cars',
          },
          {
            'id': 'cars_b_payments',
            'labelAr': 'المدفوعات والفواتير',
            'iconKey': 'receipt_long',
            'route': '/transactions?section=cars&tab=payments',
          },
          {
            'id': 'cars_b_support',
            'labelAr': 'الدعم والمساعدة',
            'iconKey': 'support_agent',
            'route': '/support?section=cars',
          },
          {
            'id': 'cars_b_section_settings',
            'labelAr': 'إعدادات القسم',
            'iconKey': 'tune',
            'route': '/settings?section=cars',
          },
        ],
      },
    ],
  };

  Widget _buildDrawerContent(
    BuildContext context,
    WidgetRef ref,
    Map<String, dynamic> config,
    String roleMode, {
    required bool isFallback,
  }) {
            final isSeller = config['isSeller'] == true;
            final activeMode = (isSeller && roleMode == 'seller') ? 'seller' : 'buyer';
            final rawGroups = (activeMode == 'seller'
                    ? config['sellerDrawer']
                    : config['buyerDrawer']) as List? ??
                const [];
            final activeActivities =
                (config['activeActivities'] as List? ?? const []).cast<Map>();

            return ListView(
              padding: const EdgeInsets.symmetric(vertical: 12),
              children: [
                if (isFallback)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 6),
                    child: InkWell(
                      onTap: () => ref.invalidate(carsWorkspaceDrawerProvider),
                      borderRadius: BorderRadius.circular(8),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          color: AutomotiveDarkTokens.amber.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Row(
                          children: [
                            Icon(Icons.refresh_rounded,
                                size: 15, color: AutomotiveDarkTokens.amber),
                            SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                'عرض القائمة الأساسية — اضغط للتحديث',
                                style: TextStyle(
                                  color: AutomotiveDarkTokens.amber,
                                  fontSize: 11,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.directions_car_filled_rounded,
                        color: AutomotiveDarkTokens.amber,
                      ),
                      const SizedBox(width: 10),
                      const Expanded(
                        child: Text(
                          'السيارات والصيانة',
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
                          icon: Icon(Icons.person_outline, size: 16),
                        ),
                        ButtonSegment(
                          value: 'seller',
                          label: Text('مساحة البائع'),
                          icon: Icon(Icons.storefront_outlined, size: 16),
                        ),
                      ],
                      selected: {activeMode},
                      onSelectionChanged: (sel) {
                        if (sel.isEmpty) return;
                        ref.read(carsDrawerRoleModeProvider.notifier).state = sel.first;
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
                                  style: const TextStyle(fontSize: 11, color: Colors.white),
                                ),
                                backgroundColor: AutomotiveDarkTokens.surfaceElevated,
                                side: const BorderSide(
                                  color: AutomotiveDarkTokens.amber,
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
                        color: AutomotiveDarkTokens.amber,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  for (final item in (group['items'] as List? ?? const []).whereType<Map>())
                    ListTile(
                      key: Key('cars_drawer_${item['id']}'),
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
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                              decoration: BoxDecoration(
                                color: AutomotiveDarkTokens.amber,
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
                        final route = (item['route'] ?? '').toString();
                        if (route.isNotEmpty) {
                          GoRouter.maybeOf(context)?.push(route);
                        }
                      },
                    ),
                ],
              ],
            );
  }
}

class _DrawerSkeleton extends StatelessWidget {
  const _DrawerSkeleton();

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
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
    );
  }
}
