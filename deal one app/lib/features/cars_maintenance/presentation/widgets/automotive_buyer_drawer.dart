import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:market_space/core/routing/route_names.dart';
import 'package:market_space/features/cars_maintenance/presentation/theme/automotive_dark_tokens.dart';

class _BuyerDrawerItem {
  final String id;
  final String labelAr;
  final IconData icon;
  final String route;

  const _BuyerDrawerItem({
    required this.id,
    required this.labelAr,
    required this.icon,
    required this.route,
  });
}

class _BuyerDrawerGroup {
  final String id;
  final String titleAr;
  final List<_BuyerDrawerItem> items;

  const _BuyerDrawerGroup({
    required this.id,
    required this.titleAr,
    required this.items,
  });
}

/// Strictly Buyer-only Drawer for Automotive (Cars & Maintenance).
///
/// Contains 8 structured groups tailored to the Automotive Buyer experience:
/// 1. حسابي
/// 2. المفضلة
/// 3. اهتمامي بالسيارات
/// 4. الصيانة الخاصة بي
/// 5. مستنداتي
/// 6. محتوى السيارات
/// 7. التواصل
/// 8. الإعدادات
///
/// Rules enforced:
/// - Zero Seller or Service Provider management tools.
/// - Zero Global Home or other-section links.
/// - Every item navigates to an existing, real screen/route.
class AutomotiveBuyerDrawer extends ConsumerWidget {
  const AutomotiveBuyerDrawer({super.key});

  static const List<_BuyerDrawerGroup> _groups = [
    _BuyerDrawerGroup(
      id: 'account',
      titleAr: 'حسابي',
      items: [
        _BuyerDrawerItem(
          id: 'profile',
          labelAr: 'الملف الشخصي',
          icon: Icons.person_outline_rounded,
          route: RouteNames.profile,
        ),
        _BuyerDrawerItem(
          id: 'contact_info',
          labelAr: 'بيانات التواصل',
          icon: Icons.contact_phone_outlined,
          route: RouteNames.editAccount,
        ),
        _BuyerDrawerItem(
          id: 'account_settings',
          labelAr: 'إعدادات الحساب',
          icon: Icons.manage_accounts_outlined,
          route: RouteNames.accountSettings,
        ),
      ],
    ),
    _BuyerDrawerGroup(
      id: 'favorites',
      titleAr: 'المفضلة',
      items: [
        _BuyerDrawerItem(
          id: 'fav_cars',
          labelAr: 'السيارات المفضلة',
          icon: Icons.directions_car_outlined,
          route: '/cars/favorites?tab=cars',
        ),
        _BuyerDrawerItem(
          id: 'fav_maintenance',
          labelAr: 'مراكز الصيانة المفضلة',
          icon: Icons.car_repair_outlined,
          route: '/cars/favorites?tab=maintenance',
        ),
        _BuyerDrawerItem(
          id: 'fav_parts',
          labelAr: 'قطع الغيار والإكسسوارات المفضلة',
          icon: Icons.build_outlined,
          route: '/cars/favorites?tab=parts',
        ),
        _BuyerDrawerItem(
          id: 'fav_reels',
          labelAr: 'فيديوهات Reels المحفوظة',
          icon: Icons.video_library_outlined,
          route: '/cars/favorites?tab=reels',
        ),
      ],
    ),
    _BuyerDrawerGroup(
      id: 'car_interests',
      titleAr: 'اهتمامي بالسيارات',
      items: [
        _BuyerDrawerItem(
          id: 'compare',
          labelAr: 'مقارنة السيارات',
          icon: Icons.compare_arrows_rounded,
          route: RouteNames.carsCompare,
        ),
        _BuyerDrawerItem(
          id: 'inquiries',
          labelAr: 'استفسارات السيارات',
          icon: Icons.question_answer_outlined,
          route: '/cars/inquiries',
        ),
        _BuyerDrawerItem(
          id: 'purchase_requests',
          labelAr: 'طلبات شراء السيارات',
          icon: Icons.shopping_bag_outlined,
          route: RouteNames.carsActivities,
        ),
        _BuyerDrawerItem(
          id: 'viewings',
          labelAr: 'سجل المعاينات',
          icon: Icons.event_note_outlined,
          route: '/cars/appointments',
        ),
      ],
    ),
    _BuyerDrawerGroup(
      id: 'my_maintenance',
      titleAr: 'الصيانة الخاصة بي',
      items: [
        _BuyerDrawerItem(
          id: 'maintenance_bookings',
          labelAr: 'حجوزات الصيانة',
          icon: Icons.calendar_today_outlined,
          route: '/cars/appointments',
        ),
        _BuyerDrawerItem(
          id: 'maintenance_requests',
          labelAr: 'طلبات الصيانة',
          icon: Icons.request_quote_outlined,
          route: '/cars/maintenance-requests',
        ),
        _BuyerDrawerItem(
          id: 'maintenance_history',
          labelAr: 'سجل الصيانة',
          icon: Icons.build_circle_outlined,
          route: '/cars/work-orders',
        ),
        _BuyerDrawerItem(
          id: 'maintenance_inspections',
          labelAr: 'تقارير الفحص',
          icon: Icons.fact_check_outlined,
          route: '/cars/inspections',
        ),
        _BuyerDrawerItem(
          id: 'maintenance_invoices',
          labelAr: 'فواتير الصيانة',
          icon: Icons.receipt_long_outlined,
          route: '/cars/invoices',
        ),
      ],
    ),
    _BuyerDrawerGroup(
      id: 'my_documents',
      titleAr: 'مستنداتي',
      items: [
        _BuyerDrawerItem(
          id: 'car_documents',
          labelAr: 'مستندات السيارات',
          icon: Icons.folder_shared_outlined,
          route: '/cars/documents-vault',
        ),
        _BuyerDrawerItem(
          id: 'doc_inspections',
          labelAr: 'تقارير الفحص',
          icon: Icons.assignment_turned_in_outlined,
          route: '/cars/inspections',
        ),
        _BuyerDrawerItem(
          id: 'purchase_invoices',
          labelAr: 'فواتير الشراء',
          icon: Icons.description_outlined,
          route: '/cars/invoices',
        ),
        _BuyerDrawerItem(
          id: 'warranties',
          labelAr: 'الضمانات',
          icon: Icons.verified_user_outlined,
          route: '/cars/warranties',
        ),
      ],
    ),
    _BuyerDrawerGroup(
      id: 'car_content',
      titleAr: 'محتوى السيارات',
      items: [
        _BuyerDrawerItem(
          id: 'saved_videos',
          labelAr: 'الفيديوهات المحفوظة',
          icon: Icons.bookmark_border_rounded,
          route: '/cars/favorites?tab=reels',
        ),
        _BuyerDrawerItem(
          id: 'watch_history',
          labelAr: 'سجل المشاهدة',
          icon: Icons.history_rounded,
          route: '/cars/history',
        ),
        _BuyerDrawerItem(
          id: 'my_likes',
          labelAr: 'إعجاباتي',
          icon: Icons.favorite_outline_rounded,
          route: '/cars/favorites',
        ),
      ],
    ),
    _BuyerDrawerGroup(
      id: 'communication',
      titleAr: 'التواصل',
      items: [
        _BuyerDrawerItem(
          id: 'all_conversations',
          labelAr: 'جميع المحادثات',
          icon: Icons.chat_bubble_outline_rounded,
          route: '/cars/conversations',
        ),
        _BuyerDrawerItem(
          id: 'comm_inquiries',
          labelAr: 'استفسارات السيارات',
          icon: Icons.forum_outlined,
          route: '/cars/inquiries',
        ),
        _BuyerDrawerItem(
          id: 'maintenance_chats',
          labelAr: 'محادثات الصيانة',
          icon: Icons.support_outlined,
          route: '/cars/conversations?filter=maintenance',
        ),
        _BuyerDrawerItem(
          id: 'notifications',
          labelAr: 'الإشعارات',
          icon: Icons.notifications_outlined,
          route: RouteNames.globalNotifications,
        ),
        _BuyerDrawerItem(
          id: 'support_complaints',
          labelAr: 'الدعم والشكاوى',
          icon: Icons.support_agent_outlined,
          route: RouteNames.helpCenter,
        ),
      ],
    ),
    _BuyerDrawerGroup(
      id: 'settings',
      titleAr: 'الإعدادات',
      items: [
        _BuyerDrawerItem(
          id: 'privacy',
          labelAr: 'الخصوصية',
          icon: Icons.privacy_tip_outlined,
          route: RouteNames.privacy,
        ),
        _BuyerDrawerItem(
          id: 'notification_settings',
          labelAr: 'إعدادات الإشعارات',
          icon: Icons.notifications_active_outlined,
          route: RouteNames.notificationSettings,
        ),
        _BuyerDrawerItem(
          id: 'location_settings',
          labelAr: 'إعدادات الموقع',
          icon: Icons.location_on_outlined,
          route: RouteNames.settings,
        ),
        _BuyerDrawerItem(
          id: 'help_support',
          labelAr: 'المساعدة والدعم الفني',
          icon: Icons.help_outline_rounded,
          route: RouteNames.helpCenter,
        ),
      ],
    ),
  ];

  static bool _isAutomotiveShellTabRoute(String route) {
    final path = Uri.tryParse(route)?.path ?? route;
    return path == RouteNames.cars ||
        path == RouteNames.carsMaintenance ||
        path == RouteNames.carsReels ||
        path == RouteNames.carsActivities ||
        path == RouteNames.carsMap;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Drawer(
        key: const Key('automotive_buyer_drawer'),
        backgroundColor: AutomotiveDarkTokens.surface,
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsets.symmetric(vertical: 12),
            children: [
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                child: Row(
                  children: [
                    Icon(
                      Icons.directions_car_filled_rounded,
                      color: AutomotiveDarkTokens.amber,
                      size: 26,
                    ),
                    SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'قسم السيارات',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          SizedBox(height: 2),
                          Text(
                            'قائمة المشتري',
                            style: TextStyle(
                              color: Colors.white60,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const Divider(color: Colors.white12),
              for (final group in _groups) ...[
                Padding(
                  key: Key('automotive_drawer_group_${group.id}'),
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
                  child: Text(
                    group.titleAr,
                    style: const TextStyle(
                      color: AutomotiveDarkTokens.amber,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                for (final item in group.items)
                  ListTile(
                    key: Key('automotive_drawer_${item.id}'),
                    dense: true,
                    leading: Icon(
                      item.icon,
                      color: Colors.white70,
                      size: 20,
                    ),
                    title: Text(
                      item.labelAr,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 14,
                      ),
                    ),
                    trailing: const Icon(
                      Icons.chevron_left_rounded,
                      color: Colors.white24,
                      size: 18,
                    ),
                    onTap: () {
                      Navigator.of(context).maybePop();
                      final router = GoRouter.maybeOf(context);
                      if (_isAutomotiveShellTabRoute(item.route)) {
                        router?.go(item.route);
                      } else {
                        router?.push(item.route);
                      }
                    },
                  ),
                const Divider(color: Colors.white10, height: 8),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
