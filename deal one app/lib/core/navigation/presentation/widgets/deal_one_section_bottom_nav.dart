import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:market_space/core/navigation/config/navigation_item_config.dart';
import 'package:market_space/core/navigation/config/section_navigation_registry.dart';
import 'package:market_space/core/navigation/context/context_navigation_provider.dart';
import 'package:market_space/core/navigation/domain/account_capabilities.dart';
import 'package:market_space/core/navigation/presentation/widgets/deal_one_curved_nav_bar.dart';
import 'package:market_space/core/navigation/presentation/widgets/deal_one_navigation_shell.dart';
import 'package:market_space/core/navigation/providers/bottom_nav_appearance_provider.dart';
import 'package:market_space/core/navigation/providers/bottom_nav_visibility_provider.dart';
import 'package:market_space/core/navigation/providers/section_navigation_provider.dart';
import 'package:market_space/core/routing/route_names.dart';
import 'package:market_space/features/activity_hub/application/providers/activity_hub_provider.dart';
import 'package:market_space/features/activity_hub/application/providers/bookings_provider.dart';
import 'package:market_space/features/activity_hub/domain/entities/activity_hub_tab.dart';
import 'package:market_space/features/activity_hub/domain/entities/booking_entity.dart';
import 'package:market_space/features/search/data/dto/search_dto.dart';
import 'package:market_space/features/search/presentation/providers/search_providers.dart';

/// Unified, Role-Aware Bottom Navigation bar for Deal One's 6 category sections,
/// styled with the shared [DealOneCurvedNavBar] curved-cradle design.
///
/// - Dynamically resolves items from [sectionNavigationConfigProvider] based on
///   active category context + verified Backend [AccountCapabilities].
/// - Prevents Favorites -> Seller Action flicker during initial account load
///   by rendering a calm loading placeholder in the role-sensitive slot.
/// - Displays unread chat count & cart count badges when available.
/// - Preserves RTL/LTR alignment, clamped text scaling, SafeArea, and keyboard auto-hide.
class DealOneSectionBottomNav extends ConsumerWidget {
  final String sectionId;
  final String activeTabId;
  final ValueChanged<NavigationItemConfig>? onItemTap;
  final bool allowInsideShell;
  final bool forceBuyerMode;

  const DealOneSectionBottomNav({
    super.key,
    required this.sectionId,
    this.activeTabId = 'home',
    this.onItemTap,
    this.allowInsideShell = false,
    this.forceBuyerMode = false,
  });

  void _navigateToItem(
    BuildContext context,
    WidgetRef ref,
    NavigationItemConfig item,
  ) {
    if (item.id == activeTabId) return;
    if (onItemTap != null) {
      onItemTap!(item);
      return;
    }

    if (item.id == SectionNavigationRegistry.exploreTabId &&
        item.destination == RouteNames.search) {
      ref.read(searchQueryProvider.notifier).state = '';
      ref.read(searchActiveQueryDtoProvider.notifier).state = SearchQueryDto(
        categorySlug: item.categoryContext ?? sectionId,
      );
      context.go(RouteNames.search);
      return;
    }

    if (item.id == SectionNavigationRegistry.addListingTabId) {
      context.push(item.destination);
      return;
    }

    if (item.id == SectionNavigationRegistry.chatTabId &&
        item.destination == RouteNames.conversations) {
      final ctxSection = item.categoryContext ?? sectionId;
      context.go(
        '${RouteNames.conversations}?section=${Uri.encodeComponent(ctxSection)}',
      );
      return;
    }

    final destUri = Uri.tryParse(item.destination);
    if (destUri != null && destUri.path == RouteNames.activityHub) {
      final targetTab = ActivityHubTab.fromQuery(
        destUri.queryParameters['tab'],
      );
      ref.read(activityHubControllerProvider.notifier).selectTab(targetTab);
      final categoryParam = destUri.queryParameters['category'];
      if (targetTab == ActivityHubTab.bookings &&
          categoryParam != null &&
          categoryParam.isNotEmpty) {
        ref
            .read(bookingsProvider.notifier)
            .setCategoryFilter(BookingCategory.fromBackend(categoryParam));
      }
      context.go(item.destination);
      return;
    }

    // All primary sibling tabs inside a section bottom nav (Home, Map, Explore,
    // Chat, My Listings/Services/Products, Categories, Shell branches) use `go`
    // so switching tabs never stacks duplicate screens or corrupts back history.
    context.go(item.destination);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Avoid rendering a duplicate bottom bar when hosted inside DealOneNavigationShell.
    if (!allowInsideShell &&
        DealOneNavigationShellScope.isInsideShell(context)) {
      return const SizedBox.shrink();
    }

    // Hide cleanly when software keyboard is open.
    if (MediaQuery.viewInsetsOf(context).bottom > 0) {
      return const SizedBox.shrink();
    }

    // Context-Aware Visibility: hide section bottom nav on focused task pages
    // (Product Details, Checkout, Chat thread, Transaction Details, Settings).
    final maybeRouter = GoRouter.maybeOf(context);
    if (maybeRouter != null) {
      final location = maybeRouter.routerDelegate.currentConfiguration.uri
          .toString();
      final contextNav = ref.watch(contextNavigationProvider(location));
      if (!contextNav.showBottomNav) {
        return const SizedBox.shrink();
      }
    }

    final capabilities = ref.watch(accountCapabilitiesProvider);
    final isNavVisible = ref.watch(isBottomNavVisibleProvider);
    final navAppearance = ref.watch(bottomNavAppearanceProvider);
    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final visibilityDuration = disableAnimations
        ? Duration.zero
        : const Duration(milliseconds: 260);
    final effectiveOpacity = isNavVisible ? navAppearance.opacity : 0.0;
    final config = forceBuyerMode
        ? SectionNavigationRegistry.resolveConfig(
            sectionId,
            capabilities,
            forceBuyerMode: true,
          )
        : ref.watch(sectionNavigationConfigProvider(sectionId));
    final items = config.items;
    final activeIndex = items.indexWhere((i) => i.id == activeTabId);
    final isArabic = Directionality.of(context) == TextDirection.rtl;

    final router = GoRouter.maybeOf(context);
    final canPopRoute = router?.canPop() ?? Navigator.of(context).canPop();
    final sectionHomeDestination =
        items
            .where((i) => i.id == SectionNavigationRegistry.homeTabId)
            .firstOrNull
            ?.destination ??
        RouteNames.root;

    final curvedItems = items
        .map((item) {
          final isRoleDependentSlot =
              item.visibilityRule == NavigationVisibilityRule.buyerOnly ||
              item.visibilityRule == NavigationVisibilityRule.sellerOnly;

          // Never flash Favorites then swap to Seller Action while
          // backend account permissions are loading.
          if (isRoleDependentSlot && capabilities.isLoading) {
            return DealOneCurvedNavItem(
              id: item.id,
              label: item.localizedLabel(isArabic),
              icon: item.inactiveIcon,
              activeIcon: item.activeIcon,
              isLoadingPlaceholder: true,
            );
          }

          final badgeKey = item.badgeKey;
          final badgeCount = badgeKey == null || badgeKey.isEmpty
              ? 0
              : ref.watch(navigationBadgeCountProvider(badgeKey));

          return DealOneCurvedNavItem(
            id: item.id,
            label: item.localizedLabel(isArabic),
            icon: item.inactiveIcon,
            activeIcon: item.activeIcon,
            badgeCount: badgeCount,
            itemKey: Key('section_nav_tab_${item.id}'),
            badgeKey: const Key('section_nav_badge'),
          );
        })
        .toList(growable: false);

    return PopScope(
      canPop: canPopRoute,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop || router == null) return;
        if (activeTabId != SectionNavigationRegistry.homeTabId &&
            sectionId != 'deal_one' &&
            sectionHomeDestination != RouteNames.root) {
          router.go(sectionHomeDestination);
        } else {
          router.go(RouteNames.root);
        }
      },
      child: IgnorePointer(
        ignoring: !isNavVisible,
        child: AnimatedSlide(
          key: const Key('section_bottom_nav_animated_slide'),
          offset: isNavVisible ? Offset.zero : const Offset(0, 1.25),
          duration: visibilityDuration,
          curve: Curves.easeOutCubic,
          child: AnimatedOpacity(
            key: const Key('section_bottom_nav_animated_opacity'),
            opacity: effectiveOpacity,
            duration: visibilityDuration,
            curve: Curves.easeOutCubic,
            child: Listener(
              behavior: HitTestBehavior.translucent,
              onPointerDown: (_) {
                if (navAppearance.isTranslucentGlass &&
                    navAppearance.isDimmed) {
                  ref.read(bottomNavAppearanceProvider.notifier).reveal();
                }
              },
              child: DealOneCurvedNavBar(
                barKey: Key('section_bottom_nav_$sectionId'),
                items: curvedItems,
                activeIndex: activeIndex,
                isTranslucentGlass: navAppearance.isTranslucentGlass,
                onItemTap: (index) {
                  if (index < 0 || index >= items.length) return;
                  final item = items[index];
                  final isRoleDependentSlot =
                      item.visibilityRule ==
                          NavigationVisibilityRule.buyerOnly ||
                      item.visibilityRule ==
                          NavigationVisibilityRule.sellerOnly;
                  if (isRoleDependentSlot && capabilities.isLoading) return;
                  if (navAppearance.isTranslucentGlass) {
                    ref.read(bottomNavAppearanceProvider.notifier).reveal();
                  }
                  _navigateToItem(context, ref, item);
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}
