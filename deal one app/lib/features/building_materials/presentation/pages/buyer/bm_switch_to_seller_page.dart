import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:market_space/core/navigation/providers/section_navigation_provider.dart';
import 'package:market_space/core/routing/route_names.dart';
import 'package:market_space/features/building_materials/presentation/navigation/building_materials_drawer_config.dart';
import 'package:market_space/features/building_materials/presentation/widgets/bm_buyer_page_shell.dart';
import 'package:market_space/features/construction_electrical/presentation/theme/materials_dark_tokens.dart';

/// Page 23/23 — Switch to Seller Mode Page (strictly RBAC-gated)
class BuildingMaterialsSwitchToSellerPage extends ConsumerWidget {
  const BuildingMaterialsSwitchToSellerPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final capabilities = ref.watch(accountCapabilitiesProvider);
    final isApprovedSeller = capabilities.canManageBuildingMaterialsProducts;

    return BmBuyerPageScaffold(
      title: 'التبديل إلى وضع البائع',
      subtitle: 'إدارة الكتالوج والمخزون وعروض الأسعار كمورد معتمد',
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          BmSurfaceCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: MaterialsDarkTokens.amber.withValues(
                          alpha: 0.16,
                        ),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.storefront_rounded,
                        color: MaterialsDarkTokens.amber,
                        size: 28,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            isApprovedSeller
                                ? 'حساب المورد مفعّل وجاهز'
                                : 'انضم كمورد مواد بناء معتمد',
                            style: const TextStyle(
                              color: MaterialsDarkTokens.textPrimary,
                              fontWeight: FontWeight.w800,
                              fontSize: 15.5,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            isApprovedSeller
                                ? 'يمكنك التبديل فوراً إلى لوحة تحكم البائع.'
                                : 'استكمل بيانات شركتك للبدء في استقبال طلبات التسعير.',
                            style: const TextStyle(
                              color: MaterialsDarkTokens.textSecondary,
                              fontSize: 12.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: MaterialsDarkTokens.amber,
                      foregroundColor: Colors.black,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    onPressed: () async {
                      if (isApprovedSeller) {
                        final ok = await showBmConfirmDialog(
                          context,
                          title: 'تأكيد التبديل إلى وضع البائع',
                          message:
                              'سيتم نقلك إلى لوحة تحكم البائع في قسم مواد البناء والكهرباء.',
                          confirmLabel: 'تبديل الآن',
                        );
                        if (ok && context.mounted) {
                          ref
                                  .read(
                                    buildingMaterialsModeOverrideProvider
                                        .notifier,
                                  )
                                  .state =
                              RealEstateUserMode.seller;
                          context.go(
                            RouteNames.buildingMaterialsSellerDashboard,
                          );
                        }
                      } else {
                        context.push(
                          RouteNames.sectionOnboardingFor(
                            BuildingMaterialsDrawerConfig.sectionSlug,
                          ),
                        );
                      }
                    },
                    icon: const Icon(Icons.swap_horiz_rounded),
                    label: Text(
                      isApprovedSeller
                          ? 'التبديل إلى وضع البائع الآن'
                          : 'بدء تسجيل حساب مورد',
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
