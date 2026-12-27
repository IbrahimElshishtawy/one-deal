import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:market_space/core/design_system/deal_one_design_tokens.dart';
import 'package:market_space/core/navigation/domain/account_capabilities.dart';
import 'package:market_space/core/navigation/experience/domain/navigation_experience_models.dart';
import 'package:market_space/core/navigation/experience/engine/navigation_route_validator.dart';
import 'package:market_space/core/navigation/experience/state/navigation_experience_providers.dart';
import 'package:market_space/core/navigation/providers/section_navigation_provider.dart';

/// Unified Drawer powered by [NavigationExperienceEngine]:
/// - Renders Global Drawer when [sectionSlug] is `deal_one`.
/// - Renders Section Drawer (Buyer or Seller) for any of the 6 sections.
/// - Includes Buyer/Seller role switch for approved sellers without duplicating
///   global drawer items inside section drawers.
class NavigationExperienceDrawer extends ConsumerWidget {
  final String sectionSlug;
  final ValueChanged<String>? onRouteSelected;

  const NavigationExperienceDrawer({
    super.key,
    required this.sectionSlug,
    this.onRouteSelected,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final section = MarketplaceSection.fromSlug(sectionSlug);
    final isGlobal = section == MarketplaceSection.global;
    final capabilities = ref.watch(accountCapabilitiesProvider);
    final slice = isGlobal
        ? ref.watch(resolvedGlobalDrawerProvider)
        : ref.watch(resolvedSectionDrawerProvider(section.slug));
    final activeRole = ref.watch(sectionRoleModeProvider(section.slug)) ??
        (capabilities.hasCapability(NavigationCapability.verifiedSeller)
            ? AppUserRole.seller
            : AppUserRole.buyer);

    return Drawer(
      key: Key('nav_experience_drawer_${section.slug}'),
      backgroundColor: DealOneTokens.pageBgOf(context),
      child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.symmetric(vertical: 12),
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                children: [
                  Icon(
                    isGlobal ? Icons.hub_rounded : Icons.category_rounded,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      isArabic ? section.labelAr : section.labelEn,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                ],
              ),
            ),
            if (!isGlobal &&
                capabilities.hasCapability(NavigationCapability.verifiedSeller))
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                child: SegmentedButton<AppUserRole>(
                  segments: [
                    ButtonSegment(
                      value: AppUserRole.buyer,
                      label: Text(isArabic ? 'مشتري' : 'Buyer'),
                      icon: const Icon(Icons.shopping_bag_outlined, size: 16),
                    ),
                    ButtonSegment(
                      value: AppUserRole.seller,
                      label: Text(isArabic ? 'بائع' : 'Seller'),
                      icon: const Icon(Icons.storefront_outlined, size: 16),
                    ),
                  ],
                  selected: {activeRole},
                  onSelectionChanged: (selection) {
                    if (selection.isEmpty) return;
                    ref
                        .read(sectionRoleModeProvider(section.slug).notifier)
                        .state = selection.first;
                  },
                ),
              ),
            const Divider(),
            for (final item in slice.items)
              ListTile(
                key: Key('drawer_item_${item.id}'),
                leading: Icon(NavigationRouteValidator.resolveIcon(item.iconKey).inactive),
                title: Text(isArabic ? item.labelAr : item.labelEn),
                onTap: () {
                  Navigator.of(context).maybePop();
                  ref.read(sectionLastRouteProvider(section.slug).notifier).state =
                      item.route;
                  if (onRouteSelected != null) {
                    onRouteSelected!(item.route);
                  } else {
                    GoRouter.maybeOf(context)?.push(item.route);
                  }
                },
              ),
          ],
        ),
      ),
    );
  }
}
