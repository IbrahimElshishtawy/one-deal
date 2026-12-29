import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:market_space/core/navigation/providers/section_navigation_provider.dart';
import 'package:market_space/core/providers/core_providers.dart';
import 'package:market_space/core/routing/route_names.dart';
import 'package:market_space/features/accounts/presentation/providers/user_profile_providers.dart';
import 'package:market_space/features/building_materials/application/providers/bm_buyer_providers.dart';
import 'package:market_space/features/building_materials/presentation/widgets/bm_buyer_page_shell.dart';
import 'package:market_space/features/construction_electrical/presentation/theme/materials_dark_tokens.dart';
import 'package:market_space/features/orders/application/providers/orders_providers.dart';

/// Page 1/23 — Buyer Profile Page (Building Materials & Supplies)
class BuildingMaterialsBuyerProfilePage extends ConsumerWidget {
  const BuildingMaterialsBuyerProfilePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(sessionProvider);
    final profileAsync = ref.watch(userProfileProvider);
    final locationsAsync = ref.watch(bmProjectLocationsProvider);
    final savedSuppliersAsync = ref.watch(bmSavedSupplierIdsProvider);
    final ordersAsync = ref.watch(buyerOrdersNotifierProvider);
    final capabilities = ref.watch(accountCapabilitiesProvider);

    return BmBuyerPageScaffold(
      title: 'الملف الشخصي',
      subtitle: 'بيانات حساب المشتري في قسم مواد البناء والكهرباء',
      actions: [
        IconButton(
          tooltip: 'تعديل الملف الرئيسي',
          icon: const Icon(Icons.edit_outlined),
          onPressed: () => context.push(RouteNames.profile),
        ),
      ],
      body: !session.isAuthenticated
          ? BmEmptyState(
              icon: Icons.lock_outline_rounded,
              title: 'يرجى تسجيل الدخول',
              subtitle: 'سجل الدخول لعرض وإدارة بيانات حسابك ومشاريعك.',
              actionLabel: 'تسجيل الدخول',
              onAction: () => context.push(RouteNames.login),
            )
          : profileAsync.when(
              loading: () => const BmLoadingView(),
              error: (err, _) => BmErrorState(
                message: 'تعذر تحميل بيانات الملف الشخصي. تحقق من الاتصال.',
                onRetry: () => ref.invalidate(userProfileProvider),
              ),
              data: (profile) => RefreshIndicator(
                color: MaterialsDarkTokens.amber,
                onRefresh: () async {
                  ref.invalidate(userProfileProvider);
                  ref.invalidate(bmProjectLocationsProvider);
                  ref.invalidate(bmSavedSupplierIdsProvider);
                },
                child: ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    BmSurfaceCard(
                      child: Row(
                        children: [
                          CircleAvatar(
                            radius: 28,
                            backgroundColor: MaterialsDarkTokens.amber
                                .withValues(alpha: 0.18),
                            child: const Icon(
                              Icons.person_rounded,
                              color: MaterialsDarkTokens.amber,
                              size: 28,
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  profile.fullName.isNotEmpty
                                      ? profile.fullName
                                      : 'مستخدم Deal One',
                                  style: const TextStyle(
                                    color: MaterialsDarkTokens.textPrimary,
                                    fontSize: 16,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  (profile.email ?? '').isNotEmpty
                                      ? profile.email!
                                      : profile.phone,
                                  style: const TextStyle(
                                    color: MaterialsDarkTokens.textSecondary,
                                    fontSize: 12.5,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                BmStatusBadge(
                                  label: capabilities
                                          .canManageBuildingMaterialsProducts
                                      ? 'حساب مشتري + مورد معتمد'
                                      : 'حساب مشتري نشط',
                                  color: MaterialsDarkTokens.amber,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: BmKpiTile(
                            label: 'مواقع المشاريع',
                            value:
                                '${locationsAsync.valueOrNull?.length ?? 0}',
                            icon: Icons.location_on_outlined,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: BmKpiTile(
                            label: 'الموردون المحفوظون',
                            value:
                                '${savedSuppliersAsync.valueOrNull?.length ?? 0}',
                            icon: Icons.store_mall_directory_outlined,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: BmKpiTile(
                            label: 'الطلبات',
                            value: '${ordersAsync.valueOrNull?.length ?? 0}',
                            icon: Icons.receipt_long_outlined,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    BmSurfaceCard(
                      child: Column(
                        children: [
                          ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: const Icon(
                              Icons.location_on_outlined,
                              color: MaterialsDarkTokens.amber,
                            ),
                            title: const Text(
                              'إدارة عناوين مواقع المشاريع',
                              style: TextStyle(
                                color: MaterialsDarkTokens.textPrimary,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            trailing: const Icon(
                              Icons.chevron_left_rounded,
                              color: MaterialsDarkTokens.textSecondary,
                            ),
                            onTap: () => context.push(
                              RouteNames.bmBuyerProjectLocations,
                            ),
                          ),
                          const Divider(color: MaterialsDarkTokens.border),
                          ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: const Icon(
                              Icons.tune_rounded,
                              color: MaterialsDarkTokens.amber,
                            ),
                            title: const Text(
                              'إعدادات قسم مواد البناء',
                              style: TextStyle(
                                color: MaterialsDarkTokens.textPrimary,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            trailing: const Icon(
                              Icons.chevron_left_rounded,
                              color: MaterialsDarkTokens.textSecondary,
                            ),
                            onTap: () => context.push(
                              RouteNames.bmBuyerSectionSettings,
                            ),
                          ),
                          const Divider(color: MaterialsDarkTokens.border),
                          ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: const Icon(
                              Icons.notifications_none_rounded,
                              color: MaterialsDarkTokens.amber,
                            ),
                            title: const Text(
                              'تفضيلات الإشعارات',
                              style: TextStyle(
                                color: MaterialsDarkTokens.textPrimary,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            trailing: const Icon(
                              Icons.chevron_left_rounded,
                              color: MaterialsDarkTokens.textSecondary,
                            ),
                            onTap: () => context.push(
                              RouteNames.bmBuyerNotificationSettings,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}
