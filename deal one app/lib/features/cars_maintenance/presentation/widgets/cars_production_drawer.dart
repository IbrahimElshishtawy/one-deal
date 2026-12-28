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
          error: (err, _) => Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.error_outline, color: Colors.amber, size: 40),
                  const SizedBox(height: 12),
                  const Text(
                    'تعذر تحميل القائمة الديناميكية',
                    style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 12),
                  FilledButton(
                    onPressed: () => ref.invalidate(carsWorkspaceDrawerProvider),
                    child: const Text('إعادة المحاولة'),
                  ),
                ],
              ),
            ),
          ),
          data: (config) {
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
          },
        ),
      ),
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
