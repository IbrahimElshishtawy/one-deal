import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:market_space/core/design_system/deal_one_design_tokens.dart';
import 'package:market_space/core/navigation/config/deal_one_navigation_routes.dart';
import 'package:market_space/core/navigation/config/deal_one_navigation_tokens.dart';
import 'package:market_space/core/navigation/config/section_navigation_registry.dart';
import 'package:market_space/core/navigation/drawer/deal_one_navigation_drawer.dart';
import 'package:market_space/core/navigation/models/navigation_item.dart';
import 'package:market_space/core/navigation/presentation/widgets/deal_one_bottom_navigation.dart';
import 'package:market_space/core/navigation/presentation/widgets/deal_one_section_bottom_nav.dart';
import 'package:market_space/core/navigation/providers/section_navigation_provider.dart';
import 'package:market_space/core/routing/route_names.dart';
import 'package:market_space/features/activity_hub/application/providers/activity_hub_provider.dart';
import 'package:market_space/features/activity_hub/domain/entities/activity_hub_tab.dart';

/// Incremented when the user taps the already-active bottom navigation tab
/// at its root, allowing scrollable pages (e.g. MainHubPage) to scroll to top.
final activeTabReselectedProvider = StateProvider<int>((ref) => 0);

/// Inherited marker indicating that descendant pages are hosted inside
/// [DealOneNavigationShell] and should not render their own duplicate bottom bar.
class DealOneNavigationShellScope extends InheritedWidget {
  final int activeIndex;

  const DealOneNavigationShellScope({
    super.key,
    required this.activeIndex,
    required super.child,
  });

  static DealOneNavigationShellScope? maybeOf(BuildContext context) {
    return context
        .dependOnInheritedWidgetOfExactType<DealOneNavigationShellScope>();
  }

  /// Checks whether [context] is hosted inside [DealOneNavigationShell]
  /// WITHOUT registering an inherited dependency on [activeIndex], so
  /// descendants do not rebuild on every tab switch.
  static bool isInsideShell(BuildContext context) =>
      context
          .getElementForInheritedWidgetOfExactType<
            DealOneNavigationShellScope
          >() !=
      null;

  /// Pushes a listing detail route onto the currently active shell branch's
  /// navigator so each tab preserves its own independent detail stack.
  static void pushListingDetail(BuildContext context, String listingId) {
    final element = context
        .getElementForInheritedWidgetOfExactType<DealOneNavigationShellScope>();
    final scope = element?.widget as DealOneNavigationShellScope?;
    if (scope != null) {
      final prefix = switch (scope.activeIndex) {
        1 => RouteNames.favorites,
        2 => RouteNames.activityHub,
        3 => RouteNames.profile,
        4 => RouteNames.sellerCenter,
        5 => RouteNames.conversations,
        _ => '',
      };
      context.push('$prefix/listings/$listingId');
      return;
    }
    context.push('/listings/$listingId');
  }

  @override
  bool updateShouldNotify(DealOneNavigationShellScope oldWidget) {
    return activeIndex != oldWidget.activeIndex;
  }
}

/// Smooth, state-preserving animated container for [StatefulShellRoute] branches.
///
/// - Keeps every branch mounted in a [Stack] to preserve scroll positions and
///   widget state across tab switches (zero reconstruction, zero white flash).
/// - Pauses offstage tickers via [TickerMode] and blocks pointer events on
///   inactive branches via [IgnorePointer] so rapid switching stays at 60+ FPS.
/// - Applies a subtle RTL/LTR-aware fade + slide transition, collapsing cleanly
///   to [Duration.zero] when system Reduce Motion is enabled.
class DealOneAnimatedBranchContainer extends StatefulWidget {
  final int currentIndex;
  final List<Widget> children;

  const DealOneAnimatedBranchContainer({
    super.key,
    required this.currentIndex,
    required this.children,
  });

  @override
  State<DealOneAnimatedBranchContainer> createState() =>
      _DealOneAnimatedBranchContainerState();
}

class _DealOneAnimatedBranchContainerState
    extends State<DealOneAnimatedBranchContainer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late Animation<double> _curvedAnimation;
  late int _previousIndex;
  int? _exitingIndex;

  @override
  void initState() {
    super.initState();
    _previousIndex = widget.currentIndex;
    _controller = AnimationController(
      vsync: this,
      duration: DealOneBottomNavTokens.tabContentDuration,
      value: 1.0,
    );
    _curvedAnimation = CurvedAnimation(
      parent: _controller,
      curve: DealOneBottomNavTokens.transitionCurve,
    );
    _controller.addStatusListener((status) {
      if (status == AnimationStatus.completed &&
          mounted &&
          _exitingIndex != null) {
        setState(() => _exitingIndex = null);
      }
    });
  }

  @override
  void didUpdateWidget(covariant DealOneAnimatedBranchContainer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.currentIndex != widget.currentIndex) {
      final disableAnimations =
          MediaQuery.maybeDisableAnimationsOf(context) ?? false;
      _previousIndex = oldWidget.currentIndex;
      if (disableAnimations) {
        _exitingIndex = null;
        _controller.duration = Duration.zero;
        _controller.value = 1.0;
      } else {
        _exitingIndex = oldWidget.currentIndex;
        _controller.duration = DealOneBottomNavTokens.tabContentDuration;
        _controller.forward(from: 0.0);
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final isRtl = Directionality.of(context) == TextDirection.rtl;

    final currentVisual = DealOneNavigationRoutes.buyerActiveIndexForBranch(
      widget.currentIndex,
    );
    final previousVisual = DealOneNavigationRoutes.buyerActiveIndexForBranch(
      _previousIndex,
    );
    final movingForward = currentVisual >= previousVisual;
    // In RTL, increasing visual index moves leftward (-X); in LTR, rightward (+X).
    final slideSign = (movingForward ? 1.0 : -1.0) * (isRtl ? -1.0 : 1.0);

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final t = disableAnimations ? 1.0 : _curvedAnimation.value;
        return Stack(
          fit: StackFit.expand,
          children: List<Widget>.generate(widget.children.length, (index) {
            final isActive = index == widget.currentIndex;
            final isExiting =
                !disableAnimations &&
                index == _exitingIndex &&
                _controller.isAnimating;
            final isOffstage = !isActive && !isExiting;

            final double opacity;
            final Offset slideOffset;
            final double scale;
            if (isActive) {
              opacity = t.clamp(0.0, 1.0);
              slideOffset = Offset(0.04 * (1.0 - t) * slideSign, 0.0);
              scale = 0.985 + (0.015 * t);
            } else if (isExiting) {
              opacity = (1.0 - t).clamp(0.0, 1.0);
              slideOffset = Offset(-0.028 * t * slideSign, 0.0);
              scale = 1.0 - (0.012 * t);
            } else {
              opacity = 0.0;
              slideOffset = Offset.zero;
              scale = 1.0;
            }

            return Offstage(
              offstage: isOffstage,
              child: IgnorePointer(
                ignoring: !isActive,
                child: TickerMode(
                  enabled: isActive,
                  child: Opacity(
                    opacity: opacity,
                    child: FractionalTranslation(
                      translation: slideOffset,
                      child: Transform.scale(
                        scale: scale,
                        child: RepaintBoundary(child: widget.children[index]),
                      ),
                    ),
                  ),
                ),
              ),
            );
          }),
        );
      },
    );
  }
}

/// Root navigation shell hosting the 4 primary tabs of Deal One
/// (Home, Favorites, Orders, Profile) via GoRouter's [StatefulNavigationShell].
///
/// - Preserves per-tab widget state and scroll positions via animated branch stack.
/// - Synchronizes active tab & query parameters with GoRouter location & deep links.
/// - Handles Android back button cleanly (non-home tabs return to Home first).
/// - Hides the floating navigation bar automatically when the soft keyboard opens.
class DealOneNavigationShell extends ConsumerStatefulWidget {
  final StatefulNavigationShell navigationShell;
  final List<GlobalKey<NavigatorState>> branchNavigatorKeys;

  const DealOneNavigationShell({
    super.key,
    required this.navigationShell,
    this.branchNavigatorKeys = const [],
  });

  @override
  ConsumerState<DealOneNavigationShell> createState() =>
      _DealOneNavigationShellState();
}

class _DealOneNavigationShellState
    extends ConsumerState<DealOneNavigationShell> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  ActivityHubTab _lastOrdersTab = ActivityHubTab.cart;
  int? _lastSyncedBranchIndex;
  String? _lastSyncedLocation;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _syncActivityHubTabForBranch(widget.navigationShell.currentIndex);
    });
  }

  @override
  void didUpdateWidget(covariant DealOneNavigationShell oldWidget) {
    super.didUpdateWidget(oldWidget);
    final currentIndex = widget.navigationShell.currentIndex;
    final currentLocation = GoRouterState.of(context).uri.toString();
    if (currentIndex != _lastSyncedBranchIndex ||
        currentLocation != _lastSyncedLocation) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _syncActivityHubTabForBranch(currentIndex);
      });
    }
  }

  void _syncActivityHubTabForBranch(int branchIndex) {
    _lastSyncedBranchIndex = branchIndex;
    final uri = GoRouterState.of(context).uri;
    _lastSyncedLocation = uri.toString();
    final currentTab = ref.read(activityHubControllerProvider).selectedTab;
    if (currentTab != ActivityHubTab.favorites) {
      _lastOrdersTab = currentTab;
    }

    if (branchIndex == DealOneNavTab.orders.index) {
      final tabParam = uri.queryParameters['tab'];
      final targetTab = tabParam != null
          ? ActivityHubTab.fromQuery(tabParam)
          : (currentTab == ActivityHubTab.favorites
                ? _lastOrdersTab
                : currentTab);
      if (currentTab != targetTab) {
        ref.read(activityHubControllerProvider.notifier).selectTab(targetTab);
      }
    }
  }

  void _goToBranchOrResetIfActive(int targetBranch) {
    if (targetBranch == widget.navigationShell.currentIndex) {
      final hasKeys =
          targetBranch >= 0 && targetBranch < widget.branchNavigatorKeys.length;
      final canPopBranch = hasKeys
          ? (widget.branchNavigatorKeys[targetBranch].currentState?.canPop() ??
                false)
          : false;
      if (canPopBranch) {
        widget.navigationShell.goBranch(targetBranch, initialLocation: true);
      } else {
        ref.read(activeTabReselectedProvider.notifier).state++;
      }
      return;
    }
    widget.navigationShell.goBranch(targetBranch, initialLocation: false);
  }

  void _handleTabSelected(int index, {required bool isVerifiedSeller}) {
    if (!isVerifiedSeller) {
      final items = DealOneNavigationRoutes.primaryItems;
      if (index < 0 || index >= items.length) return;
      final selected = items[index];
      if (selected.id == DealOneNavigationRoutes.menuItemId) {
        _scaffoldKey.currentState?.openDrawer();
        return;
      }
      _goToBranchOrResetIfActive(selected.tab.index);
      return;
    }

    final items = DealOneNavigationRoutes.sellerPrimaryItems;
    if (index < 0 || index >= items.length) return;
    final selected = items[index];

    if (selected.id == DealOneNavTab.home.id) {
      _goToBranchOrResetIfActive(DealOneNavTab.home.index);
      return;
    }

    if (selected.id == DealOneNavTab.profile.id) {
      _goToBranchOrResetIfActive(DealOneNavTab.profile.index);
      return;
    }

    if (selected.id == 'listings') {
      _goToBranchOrResetIfActive(4);
      return;
    }

    if (selected.id == 'chat') {
      _goToBranchOrResetIfActive(5);
      return;
    }

    final currentPath = GoRouter.maybeOf(context)
        ?.routerDelegate
        .currentConfiguration
        .uri
        .path;

    if (selected.id == 'bookings') {
      final capabilities = ref.read(accountCapabilitiesProvider);
      final targetSlug = capabilities.preferredServiceBookingsSectionSlug;
      final targetRoute =
          '${RouteNames.sellerManagementFor(targetSlug, 'services')}?tab=incoming';
      final currentUri = GoRouter.maybeOf(context)
          ?.routerDelegate
          .currentConfiguration
          .uri
          .toString();
      if (currentUri == targetRoute) return;
      context.push(targetRoute);
      return;
    }

    if (selected.id == 'add') {
      if (currentPath == RouteNames.createListing) return;
      final capabilities = ref.read(accountCapabilitiesProvider);
      context.push(
        RouteNames.createListingFor(capabilities.preferredSellerSectionSlug),
      );
      return;
    }

    if (currentPath == selected.route) return;
    context.push(selected.route);
  }

  int _resolveSellerActiveIndex(BuildContext context, int shellBranchIndex) {
    if (shellBranchIndex == 4) return 0;
    if (shellBranchIndex == 5) return 3;
    if (shellBranchIndex == DealOneNavTab.profile.index) {
      return DealOneNavigationRoutes.sellerPrimaryItems.length - 1;
    }
    if (shellBranchIndex == DealOneNavTab.home.index) return 2;
    final location = GoRouter.maybeOf(context)
        ?.routerDelegate
        .currentConfiguration
        .uri
        .toString();
    if (location != null && location.isNotEmpty) {
      return DealOneNavigationRoutes.sellerActiveIndexForLocation(location);
    }
    return 2;
  }

  @override
  Widget build(BuildContext context) {
    final activeIndex = widget.navigationShell.currentIndex;
    final isKeyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 0;
    final capabilities = ref.watch(accountCapabilitiesProvider);
    final isVerifiedSeller = capabilities.hasVerifiedListingManagementRole;
    final navItems = isVerifiedSeller
        ? DealOneNavigationRoutes.sellerPrimaryItems
        : DealOneNavigationRoutes.primaryItems;
    final navActiveIndex = isVerifiedSeller
        ? _resolveSellerActiveIndex(context, activeIndex)
        : DealOneNavigationRoutes.buyerActiveIndexForBranch(activeIndex);
    final unreadChatCount = isVerifiedSeller
        ? ref.watch(unreadChatCountProvider)
        : 0;
    final routerStateUri = GoRouterState.of(context).uri;
    final sectionSlug = routerStateUri.queryParameters['section'];
    final hasSectionContext =
        sectionSlug != null && sectionSlug.trim().isNotEmpty;
    final showBottomBar =
        !isKeyboardOpen &&
        DealOneNavigationRoutes.shouldShowPrimaryBottomBar(
          routerStateUri.toString(),
        );

    return PopScope(
      canPop: activeIndex == DealOneNavTab.home.index && !hasSectionContext,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        final hasKeys =
            activeIndex >= 0 && activeIndex < widget.branchNavigatorKeys.length;
        final branchNav = hasKeys
            ? widget.branchNavigatorKeys[activeIndex].currentState
            : null;
        if (branchNav != null && branchNav.canPop()) {
          branchNav.pop();
          return;
        }
        if (hasSectionContext) {
          final sectionHome = SectionNavigationRegistry.getConfig(
            sectionSlug.trim(),
          ).items
              .where((i) => i.id == SectionNavigationRegistry.homeTabId)
              .firstOrNull
              ?.destination;
          context.go(sectionHome ?? RouteNames.root);
          return;
        }
        if (activeIndex != DealOneNavTab.home.index) {
          widget.navigationShell.goBranch(DealOneNavTab.home.index);
        }
      },
      child: DealOneNavigationShellScope(
        activeIndex: activeIndex,
        child: Scaffold(
          key: _scaffoldKey,
          backgroundColor: DealOneTokens.pageBgOf(context),
          extendBody: showBottomBar,
          drawer: const DealOneNavigationDrawer(activeCategorySlug: 'deal_one'),
          body: widget.navigationShell,
          bottomNavigationBar: !showBottomBar
              ? null
              : hasSectionContext
              ? DealOneSectionBottomNav(
                  sectionId: sectionSlug.trim(),
                  activeTabId: SectionNavigationRegistry.chatTabId,
                  allowInsideShell: true,
                )
              : DealOneBottomNavigation(
                  items: navItems,
                  activeIndex: navActiveIndex,
                  badgeCounts: unreadChatCount > 0
                      ? {'chat': unreadChatCount}
                      : const {},
                  onTabSelected: (index) => _handleTabSelected(
                    index,
                    isVerifiedSeller: isVerifiedSeller,
                  ),
                ),
        ),
      ),
    );
  }
}

/// Reusable floating seller bottom navigation bar for seller tab screens
/// hosted outside [DealOneNavigationShell] (such as Seller Center & Chat).
///
/// Automatically hides when the soft keyboard opens or for non-seller accounts.
class DealOneSellerTabBottomBar extends ConsumerWidget {
  final int activeIndex;

  const DealOneSellerTabBottomBar({super.key, required this.activeIndex});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (DealOneNavigationShellScope.isInsideShell(context)) {
      return const SizedBox.shrink();
    }
    final isKeyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 0;
    if (isKeyboardOpen) {
      return const SizedBox.shrink();
    }
    final capabilities = ref.watch(accountCapabilitiesProvider);
    if (!capabilities.hasVerifiedListingManagementRole) {
      return const SizedBox.shrink();
    }

    final items = DealOneNavigationRoutes.sellerPrimaryItems;
    final location = GoRouter.maybeOf(context)
        ?.routerDelegate
        .currentConfiguration
        .uri
        .toString();
    final derivedIndex = location != null && location.isNotEmpty
        ? DealOneNavigationRoutes.sellerActiveIndexForLocation(location)
        : activeIndex;
    final safeIndex = derivedIndex.clamp(0, items.length - 1);
    final unreadChatCount = ref.watch(unreadChatCountProvider);

    return DealOneBottomNavigation(
      items: items,
      activeIndex: safeIndex,
      badgeCounts: unreadChatCount > 0 ? {'chat': unreadChatCount} : const {},
      onTabSelected: (index) {
        if (index == safeIndex || index < 0 || index >= items.length) {
          return;
        }
        final selected = items[index];
        if (selected.id == DealOneNavTab.home.id ||
            selected.id == DealOneNavTab.profile.id) {
          context.go(selected.route);
        } else if (selected.id == 'bookings') {
          final targetSlug = capabilities.preferredServiceBookingsSectionSlug;
          context.push(
            '${RouteNames.sellerManagementFor(targetSlug, 'services')}?tab=incoming',
          );
        } else if (selected.id == 'add') {
          context.push(
            RouteNames.createListingFor(
              capabilities.preferredSellerSectionSlug,
            ),
          );
        } else {
          context.go(selected.route);
        }
      },
    );
  }
}
