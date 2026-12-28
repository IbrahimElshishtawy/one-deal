import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:market_space/core/design_system/deal_one_design_tokens.dart';
import 'package:market_space/core/navigation/providers/section_navigation_provider.dart';
import 'package:market_space/core/providers/core_providers.dart';
import 'package:market_space/core/routing/route_names.dart';
import 'package:market_space/core/theme/app_colors.dart';
import 'package:market_space/core/theme/app_radii.dart';
import 'package:market_space/core/theme/app_spacing.dart';
import 'package:market_space/features/accounts/domain/entities/user_profile_entity.dart';
import 'package:market_space/features/accounts/presentation/providers/user_profile_providers.dart';
import 'package:market_space/features/accounts/presentation/widgets/profile_settings_sheet.dart';
import 'package:market_space/features/building_materials/presentation/navigation/building_materials_drawer_config.dart';
import 'package:market_space/features/listings/presentation/widgets/location_selector_sheet.dart';
import 'package:market_space/shared/widgets/app_network_image.dart';

/// Shared UI shell for [BuildingMaterialsBuyerDrawer] and
/// [BuildingMaterialsSellerDrawer]. Keeps data sources, configs, and RBAC
/// strictly isolated from the Global Home Drawer.
class BuildingMaterialsDrawerScaffold extends ConsumerWidget {
  final Key drawerKey;
  final bool isSellerMode;
  final List<BuildingMaterialsDrawerSection> sections;
  final ValueChanged<String>? onRouteSelected;

  const BuildingMaterialsDrawerScaffold({
    super.key,
    required this.drawerKey,
    required this.isSellerMode,
    required this.sections,
    this.onRouteSelected,
  });

  void _closeDrawer(BuildContext context) {
    final scaffoldState = Scaffold.maybeOf(context);
    if (scaffoldState != null && scaffoldState.isDrawerOpen) {
      Navigator.of(context).pop();
    }
  }

  void _navigate(BuildContext context, String route, {bool replace = false}) {
    _closeDrawer(context);
    if (onRouteSelected != null) {
      onRouteSelected!(route);
      return;
    }
    if (replace || RouteNames.isShellBranchLocation(route)) {
      context.go(route);
    } else {
      context.push(route);
    }
  }

  void _handleItemTap(
    BuildContext context,
    WidgetRef ref,
    BuildingMaterialsDrawerItem item,
    bool isApprovedSeller,
  ) {
    switch (item.action) {
      case BuildingMaterialsDrawerAction.openLocationSelector:
        final hostContext = Scaffold.maybeOf(context)?.context ?? context;
        _closeDrawer(context);
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (hostContext.mounted) {
            showLocationSelectorSheet(hostContext, ref);
          }
        });
        return;
      case BuildingMaterialsDrawerAction.openSettingsSheet:
        final hostContext = Scaffold.maybeOf(context)?.context ?? context;
        _closeDrawer(context);
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (hostContext.mounted) {
            showProfileSettingsSheet(hostContext);
          }
        });
        return;
      case BuildingMaterialsDrawerAction.switchToSellerMode:
        if (isApprovedSeller) {
          ref.read(buildingMaterialsModeOverrideProvider.notifier).state =
              RealEstateUserMode.seller;
          _navigate(
            context,
            RouteNames.sellerManagementFor(
              BuildingMaterialsDrawerConfig.sectionSlug,
              'products',
            ),
            replace: true,
          );
        } else {
          _navigate(
            context,
            RouteNames.sectionOnboardingFor(
              BuildingMaterialsDrawerConfig.sectionSlug,
            ),
          );
        }
        return;
      case BuildingMaterialsDrawerAction.switchToBuyerMode:
        ref.read(buildingMaterialsModeOverrideProvider.notifier).state =
            RealEstateUserMode.buyer;
        _navigate(context, RouteNames.buildingMaterials, replace: true);
        return;
      case BuildingMaterialsDrawerAction.navigateRoute:
        if (item.route != null && item.route!.isNotEmpty) {
          _navigate(context, item.route!);
        }
        return;
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final isDark = AppColors.isDark(context);
    final capabilities = ref.watch(accountCapabilitiesProvider);
    final session = ref.watch(sessionProvider);
    final isApprovedSeller = capabilities.canManageBuildingMaterialsProducts;

    UserProfileEntity? profile;
    if (session.isAuthenticated) {
      try {
        profile = ref.watch(userProfileProvider).valueOrNull;
      } catch (_) {
        profile = null;
      }
    }
    final cachedName = session.isAuthenticated
        ? ref.watch(activeUserDisplayNameProvider)?.trim()
        : null;
    final userName = !session.isAuthenticated
        ? (isArabic ? 'مرحباً بك في ديل وان' : 'Welcome to Deal One')
        : (profile?.fullName.trim().isNotEmpty == true)
        ? profile!.fullName.trim()
        : (cachedName?.isNotEmpty == true)
        ? cachedName!
        : (isArabic ? 'مستخدم Deal One' : 'Deal One User');
    final avatarUrl =
        profile?.avatarUrl ?? capabilities.effectiveAccount?.logoUrl;
    final accountTypeLabel = isSellerMode
        ? (isArabic ? 'مورد / بائع معتمد' : 'Verified Supplier')
        : (isArabic ? 'حساب مشتري' : 'Buyer Account');

    final currentLocation =
        GoRouter.maybeOf(context)?.state.uri.toString() ?? '';
    final screenWidth = MediaQuery.sizeOf(context).width;
    final drawerWidth = (screenWidth * 0.85).clamp(280.0, 360.0);

    return Drawer(
      key: drawerKey,
      width: drawerWidth,
      backgroundColor: DealOneTokens.pageBgOf(context),
      child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.only(bottom: AppSpacing.xl),
          children: [
            // Header: Avatar, Name, Account Type, Section Name
            Container(
              key: const Key('bm_drawer_header'),
              margin: const EdgeInsets.fromLTRB(
                AppSpacing.md,
                AppSpacing.sm,
                AppSpacing.md,
                AppSpacing.sm,
              ),
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                color: isDark ? AppColors.darkSurface : DealOneTokens.navy,
                borderRadius: AppRadii.lg,
                border: isDark ? Border.all(color: AppColors.darkBorder) : null,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      ClipOval(
                        child: Container(
                          width: 46,
                          height: 46,
                          color: Colors.white.withValues(alpha: 0.14),
                          child: avatarUrl != null && avatarUrl.isNotEmpty
                              ? AppNetworkImage(
                                  imageUrl: avatarUrl,
                                  width: 46,
                                  height: 46,
                                  variantSize: ImageVariantSize.thumbnail,
                                  fit: BoxFit.cover,
                                  errorWidget: const Icon(
                                    Icons.construction_rounded,
                                    color: Colors.white,
                                    size: 24,
                                  ),
                                )
                              : const Icon(
                                  Icons.construction_rounded,
                                  color: Colors.white,
                                  size: 24,
                                ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              userName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              accountTypeLabel,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: DealOneTokens.amberWarm,
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.construction_rounded,
                          size: 14,
                          color: DealOneTokens.amberWarm,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          isArabic
                              ? 'مواد البناء والكهرباء'
                              : 'Building Materials & Electrical',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // Grouped Sections
            for (var sIdx = 0; sIdx < sections.length; sIdx++) ...[
              if (sIdx > 0) const Divider(height: 16, indent: 16, endIndent: 16),
              Padding(
                key: Key('bm_section_${sections[sIdx].id}'),
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                child: Row(
                  children: [
                    Icon(
                      sections[sIdx].icon,
                      size: 16,
                      color: AppColors.textMutedOf(context),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        sections[sIdx].localizedTitle(isArabic),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textMutedOf(context),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              for (final item in sections[sIdx].items)
                _BmDrawerTile(
                  key: Key(item.id),
                  icon: item.icon,
                  label: item.localizedLabel(isArabic),
                  isActive:
                      item.route != null &&
                      item.route!.isNotEmpty &&
                      currentLocation == item.route,
                  onTap: () =>
                      _handleItemTap(context, ref, item, isApprovedSeller),
                ),
            ],
          ],
        ),
      ),
    );
  }
}

class _BmDrawerTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool isActive;
  final VoidCallback onTap;

  const _BmDrawerTile({
    super.key,
    required this.icon,
    required this.label,
    required this.isActive,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = AppColors.isDark(context);
    final fg = isActive
        ? DealOneTokens.amberWarm
        : (isDark ? AppColors.darkTextPrimary : DealOneDesignColors.navy);

    return ListTile(
      dense: true,
      selected: isActive,
      selectedTileColor: DealOneTokens.amberWarm.withValues(alpha: 0.12),
      visualDensity: const VisualDensity(vertical: -1),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16),
      leading: Icon(icon, size: 20, color: fg),
      title: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontSize: 13.5,
          fontWeight: isActive ? FontWeight.w800 : FontWeight.w600,
          color: fg,
        ),
      ),
      onTap: onTap,
    );
  }
}
