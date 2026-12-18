import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:market_space/core/design_system/deal_one_design_tokens.dart';
import 'package:market_space/core/navigation/presentation/widgets/deal_one_section_bottom_nav.dart';
import 'package:market_space/core/navigation/providers/bottom_nav_visibility_provider.dart';
import 'package:market_space/core/theme/app_colors.dart';
import 'package:market_space/features/real_estate/domain/entities/reel_item_entity.dart';
import 'package:market_space/features/real_estate/domain/models/real_estate_explore_models.dart';
import 'package:market_space/features/real_estate/presentation/pages/real_estate_home_page.dart';
import 'package:market_space/features/real_estate/presentation/pages/real_estate_reels_page.dart';
import 'package:market_space/features/real_estate/presentation/widgets/real_estate_deals_tab.dart';
import 'package:market_space/features/real_estate/presentation/widgets/real_estate_projects_tab.dart';

/// Unified Real Estate Explore Discovery Center featuring 3 persistent
/// segmented tabs:
/// 1. Reels (`جولات فيديو`) — hides floating bottom navigation cleanly.
/// 2. Projects & Developers (`مشاريع ومطورين`) — shows floating bottom nav.
/// 3. Hot Deals (`عروض لقطة`) — shows floating bottom nav.
///
/// Uses [IndexedStack] so switching tabs preserves state without reloading
/// data, and manages floating bottom nav visibility strictly through a scoped
/// token on [bottomNavVisibilityControllerProvider] so exiting Explore always
/// restores the bar reliably.
class RealEstateExplorePage extends ConsumerStatefulWidget {
  final RealEstateExploreTab initialTab;
  final List<ReelItemEntity>? initialReels;

  const RealEstateExplorePage({
    super.key,
    this.initialTab = RealEstateExploreTab.reels,
    this.initialReels,
  });

  @override
  ConsumerState<RealEstateExplorePage> createState() =>
      _RealEstateExplorePageState();
}

class _RealEstateExplorePageState extends ConsumerState<RealEstateExplorePage> {
  static const String _navScopeId = 'real_estate_explore_reels';
  late RealEstateExploreTab _activeTab;
  late final BottomNavVisibilityController _navVisibility;

  @override
  void initState() {
    super.initState();
    _activeTab = widget.initialTab;
    _navVisibility = ref.read(bottomNavVisibilityControllerProvider.notifier);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _syncNavVisibility();
    });
  }

  @override
  void dispose() {
    // Always release the scoped hide lock when leaving Explore.
    Future.microtask(() => _navVisibility.showForScope(_navScopeId));
    super.dispose();
  }

  void _syncNavVisibility() {
    if (_activeTab == RealEstateExploreTab.reels) {
      _navVisibility.hideForScope(_navScopeId);
    } else {
      _navVisibility.showForScope(_navScopeId);
    }
  }

  void _selectTab(RealEstateExploreTab tab) {
    if (_activeTab == tab) return;
    setState(() => _activeTab = tab);
    _syncNavVisibility();
  }

  @override
  Widget build(BuildContext context) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isReelsActive = _activeTab == RealEstateExploreTab.reels;
    final topSafe = MediaQuery.paddingOf(context).top;
    const double segmentedBarHeight = 56.0;
    final tabBodyTopInset = topSafe + segmentedBarHeight + 6;

    return Scaffold(
      key: const Key('real_estate_explore_page'),
      backgroundColor: isReelsActive
          ? DealOneTokens.navyDeep
          : (isDark
                ? AppColors.darkBackground
                : DealOneDesignColors.canvasLight),
      extendBody: true,
      bottomNavigationBar: const DealOneSectionBottomNav(
        sectionId: RealEstateHomePage.sectionSlug,
        activeTabId: 'explore',
      ),
      body: Stack(
        children: [
          // 1. State-preserving 3-tab body
          IndexedStack(
            index: _activeTab.index,
            children: [
              RealEstateReelsFeedView(
                initialItems: widget.initialReels,
                isActive: isReelsActive,
                showCloseButton: false,
                extraTopPadding: segmentedBarHeight + 6,
              ),
              RealEstateProjectsTab(topInset: tabBodyTopInset),
              RealEstateDealsTab(topInset: tabBodyTopInset),
            ],
          ),

          // 2. Fixed Segmented Tabs Header
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 6),
                child: Container(
                  key: const Key('explore_segmented_tabs'),
                  height: 44,
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: isReelsActive
                        ? Colors.black.withValues(alpha: 0.56)
                        : (isDark ? AppColors.darkSurface : Colors.white),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: isReelsActive
                          ? Colors.white.withValues(alpha: 0.22)
                          : (isDark
                                ? AppColors.darkBorder
                                : Colors.black.withValues(alpha: 0.08)),
                    ),
                  ),
                  child: Row(
                    children: [
                      _SegmentedTabPill(
                        key: const Key('explore_tab_reels'),
                        label: isArabic ? 'جولات فيديو' : 'Reels',
                        selected: _activeTab == RealEstateExploreTab.reels,
                        onDarkOverlay: isReelsActive,
                        onTap: () => _selectTab(RealEstateExploreTab.reels),
                      ),
                      const SizedBox(width: 4),
                      _SegmentedTabPill(
                        key: const Key('explore_tab_projects'),
                        label: isArabic ? 'مشاريع ومطورين' : 'Projects',
                        selected: _activeTab == RealEstateExploreTab.projects,
                        onDarkOverlay: isReelsActive,
                        onTap: () => _selectTab(RealEstateExploreTab.projects),
                      ),
                      const SizedBox(width: 4),
                      _SegmentedTabPill(
                        key: const Key('explore_tab_deals'),
                        label: isArabic ? 'عروض لقطة' : 'Hot Deals',
                        selected: _activeTab == RealEstateExploreTab.deals,
                        onDarkOverlay: isReelsActive,
                        onTap: () => _selectTab(RealEstateExploreTab.deals),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SegmentedTabPill extends StatelessWidget {
  final String label;
  final bool selected;
  final bool onDarkOverlay;
  final VoidCallback onTap;

  const _SegmentedTabPill({
    super.key,
    required this.label,
    required this.selected,
    required this.onDarkOverlay,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = selected
        ? (onDarkOverlay
              ? DealOneTokens.amberWarm
              : (isDark ? const Color(0xFF2B4268) : DealOneDesignColors.navy))
        : Colors.transparent;
    final fgColor = selected
        ? Colors.white
        : (onDarkOverlay
              ? Colors.white.withValues(alpha: 0.85)
              : (isDark
                    ? AppColors.darkTextSecondary
                    : DealOneDesignColors.navy));

    return Expanded(
      child: Material(
        color: bgColor,
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(10),
          child: Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                  color: fgColor,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
