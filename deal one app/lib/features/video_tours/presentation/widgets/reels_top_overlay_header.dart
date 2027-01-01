import 'dart:ui' show ImageFilter;

import 'package:material_ui/material_ui.dart';
import 'package:market_space/features/video_tours/domain/entities/video_tour_reel.dart';

/// Module 1: Floating Translucent Top Overlay Header for Video Tours Reels.
///
/// Matches the Deal One Dark Mode RTL reference:
/// - Smooth top dark gradient scrim for readability over bright video frames.
/// - Row 1 (RTL): Location pill on the right, Notifications bell + Drawer menu on the left.
/// - Row 2: Feed switcher (`لك` with Amber `#F59E0B` underline, `متابعة`) + Search icon.
/// - Row 3: Horizontal dark-glass quick section filter pills (`عقارات`, `سيارات`, `أجهزة وديكور`, ...).
class ReelsTopOverlayHeader extends StatelessWidget {
  final String locationLabel;
  final ReelFeedTab activeTab;
  final ReelSectionFilter activeSection;
  final VoidCallback onLocationTap;
  final VoidCallback onNotificationsTap;
  final VoidCallback onMenuTap;
  final VoidCallback onSearchTap;
  final ValueChanged<ReelFeedTab> onTabChanged;
  final ValueChanged<ReelSectionFilter> onSectionChanged;
  final bool showSectionFilters;

  const ReelsTopOverlayHeader({
    super.key,
    required this.locationLabel,
    required this.activeTab,
    required this.activeSection,
    required this.onLocationTap,
    required this.onNotificationsTap,
    required this.onMenuTap,
    required this.onSearchTap,
    required this.onTabChanged,
    required this.onSectionChanged,
    this.showSectionFilters = true,
  });

  static const Color _amber = Color(0xFFF59E0B);

  @override
  Widget build(BuildContext context) {
    final topInset = MediaQuery.paddingOf(context).top;

    return Container(
      width: double.infinity,
      padding: EdgeInsets.only(top: topInset + 8, bottom: 12),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.black.withValues(alpha: 0.72),
            Colors.black.withValues(alpha: 0.36),
            Colors.transparent,
          ],
          stops: const [0.0, 0.65, 1.0],
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Row 1 (RTL): Right = Location pill, Left = Bell + Menu
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Row(
              children: [
                Flexible(
                  child: _GlassPillButton(
                    onTap: onLocationTap,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.location_on_rounded,
                          color: _amber,
                          size: 16,
                        ),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            locationLabel,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        const SizedBox(width: 4),
                        const Icon(
                          Icons.keyboard_arrow_down_rounded,
                          color: Colors.white70,
                          size: 18,
                        ),
                      ],
                    ),
                  ),
                ),
                const Spacer(),
                _GlassIconButton(
                  icon: Icons.notifications_none_rounded,
                  tooltip: 'الإشعارات',
                  onTap: onNotificationsTap,
                ),
                const SizedBox(width: 8),
                _GlassIconButton(
                  icon: Icons.menu_rounded,
                  tooltip: 'القائمة',
                  onTap: onMenuTap,
                ),
              ],
            ),
          ),

          const SizedBox(height: 12),

          // Row 2: Feed Switcher ("لك" / "متابعة") + Search icon
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: SizedBox(
              height: 36,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _FeedTabButton(
                        label: ReelFeedTab.forYou.labelAr,
                        isActive: activeTab == ReelFeedTab.forYou,
                        onTap: () => onTabChanged(ReelFeedTab.forYou),
                      ),
                      const SizedBox(width: 24),
                      _FeedTabButton(
                        label: ReelFeedTab.following.labelAr,
                        isActive: activeTab == ReelFeedTab.following,
                        onTap: () => onTabChanged(ReelFeedTab.following),
                      ),
                    ],
                  ),
                  Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: InkWell(
                      onTap: onSearchTap,
                      borderRadius: BorderRadius.circular(20),
                      child: const Padding(
                        padding: EdgeInsets.all(6),
                        child: Icon(
                          Icons.search_rounded,
                          color: Colors.white,
                          size: 24,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          if (showSectionFilters) ...[
            const SizedBox(height: 10),
            SizedBox(
              height: 36,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 14),
                itemCount: ReelSectionFilter.values.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (context, index) {
                  final section = ReelSectionFilter.values[index];
                  final isSelected = section == activeSection;
                  return _SectionFilterPill(
                    section: section,
                    isSelected: isSelected,
                    onTap: () => onSectionChanged(section),
                  );
                },
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _FeedTabButton extends StatelessWidget {
  final String label;
  final bool isActive;
  final VoidCallback onTap;

  const _FeedTabButton({
    required this.label,
    required this.isActive,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: TextStyle(
              color: isActive ? Colors.white : Colors.white70,
              fontSize: 15,
              fontWeight: isActive ? FontWeight.w700 : FontWeight.w500,
              shadows: const [
                Shadow(
                  color: Colors.black54,
                  blurRadius: 6,
                  offset: Offset(0, 1),
                ),
              ],
            ),
          ),
          const SizedBox(height: 4),
          AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            height: 2.5,
            width: isActive ? 34 : 0,
            decoration: BoxDecoration(
              color: const Color(0xFFF59E0B),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionFilterPill extends StatelessWidget {
  final ReelSectionFilter section;
  final bool isSelected;
  final VoidCallback onTap;

  const _SectionFilterPill({
    required this.section,
    required this.isSelected,
    required this.onTap,
  });

  IconData _iconFor(ReelSectionFilter filter) {
    switch (filter) {
      case ReelSectionFilter.realEstate:
        return Icons.home_rounded;
      case ReelSectionFilter.cars:
        return Icons.directions_car_rounded;
      case ReelSectionFilter.appliancesDecor:
        return Icons.weekend_rounded;
      case ReelSectionFilter.buildingMaterials:
        return Icons.foundation_rounded;
      case ReelSectionFilter.services:
        return Icons.engineering_rounded;
      case ReelSectionFilter.fashion:
        return Icons.checkroom_rounded;
      case ReelSectionFilter.all:
        return Icons.grid_view_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    return _GlassPillButton(
      onTap: onTap,
      borderColor: isSelected
          ? const Color(0xFFF59E0B).withValues(alpha: 0.75)
          : Colors.white.withValues(alpha: 0.16),
      backgroundColor: isSelected
          ? const Color(0xFF1A1D21).withValues(alpha: 0.72)
          : Colors.black.withValues(alpha: 0.36),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            _iconFor(section),
            size: 15,
            color: isSelected ? const Color(0xFFF59E0B) : Colors.white70,
          ),
          const SizedBox(width: 6),
          Text(
            section.labelAr,
            style: TextStyle(
              color: isSelected
                  ? Colors.white
                  : Colors.white.withValues(alpha: 0.88),
              fontSize: 12.5,
              fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

class _GlassPillButton extends StatelessWidget {
  final Widget child;
  final VoidCallback onTap;
  final EdgeInsetsGeometry padding;
  final Color? backgroundColor;
  final Color? borderColor;

  const _GlassPillButton({
    required this.child,
    required this.onTap,
    required this.padding,
    this.backgroundColor,
    this.borderColor,
  });

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Material(
          color: backgroundColor ?? Colors.black.withValues(alpha: 0.38),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(20),
            child: Container(
              padding: padding,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: borderColor ?? Colors.white.withValues(alpha: 0.16),
                  width: 1,
                ),
              ),
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}

class _GlassIconButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  const _GlassIconButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Material(
          color: Colors.black.withValues(alpha: 0.38),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(12),
            child: Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.16),
                  width: 1,
                ),
              ),
              child: Tooltip(
                message: tooltip,
                child: Icon(icon, color: Colors.white, size: 20),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
