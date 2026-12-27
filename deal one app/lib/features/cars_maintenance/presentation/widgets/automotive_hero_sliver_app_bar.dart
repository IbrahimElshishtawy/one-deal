import 'dart:async';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:material_ui/material_ui.dart';

import 'package:market_space/features/cars_maintenance/domain/entities/automotive_home_entities.dart';
import 'package:market_space/features/cars_maintenance/presentation/theme/automotive_dark_tokens.dart';

/// Module 1: Immersive Full-Bleed Hero SliverAppBar for "السيارات والصيانة".
class AutomotiveHeroSliverAppBar extends StatefulWidget {
  final List<AutomotiveHeroBanner> banners;
  final String locationLabel;
  final int unreadNotificationsCount;
  final VoidCallback onLocationTap;
  final VoidCallback onNotificationsTap;
  final VoidCallback onDrawerTap;
  final ValueChanged<AutomotiveHeroBanner> onBannerCtaTap;

  const AutomotiveHeroSliverAppBar({
    super.key,
    required this.banners,
    required this.locationLabel,
    required this.unreadNotificationsCount,
    required this.onLocationTap,
    required this.onNotificationsTap,
    required this.onDrawerTap,
    required this.onBannerCtaTap,
  });

  @override
  State<AutomotiveHeroSliverAppBar> createState() =>
      _AutomotiveHeroSliverAppBarState();
}

class _AutomotiveHeroSliverAppBarState
    extends State<AutomotiveHeroSliverAppBar> {
  late final PageController _pageController;
  Timer? _autoSlideTimer;
  int _currentPage = 0;

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
    _startAutoSlide();
  }

  void _startAutoSlide() {
    _autoSlideTimer?.cancel();
    if (widget.banners.length <= 1) return;
    _autoSlideTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (!mounted || !_pageController.hasClients) return;
      final next = (_currentPage + 1) % widget.banners.length;
      _pageController.animateToPage(
        next,
        duration: const Duration(milliseconds: 420),
        curve: Curves.easeOutCubic,
      );
    });
  }

  @override
  void didUpdateWidget(covariant AutomotiveHeroSliverAppBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.banners.length != widget.banners.length) {
      if (_currentPage >= widget.banners.length) _currentPage = 0;
      _startAutoSlide();
    }
  }

  @override
  void dispose() {
    _autoSlideTimer?.cancel();
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final topPadding = MediaQuery.paddingOf(context).top;
    final banners = widget.banners;
    final activeBanner = banners.isNotEmpty
        ? banners[_currentPage.clamp(0, banners.length - 1)]
        : null;

    return SliverAppBar(
      pinned: true,
      automaticallyImplyLeading: false,
      backgroundColor: AutomotiveDarkTokens.canvas,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      expandedHeight: 282,
      toolbarHeight: 62,
      titleSpacing: 0,
      title: _AutomotiveHeaderBar(
        locationLabel: widget.locationLabel,
        unreadCount: widget.unreadNotificationsCount,
        onLocationTap: widget.onLocationTap,
        onNotificationsTap: widget.onNotificationsTap,
        onDrawerTap: widget.onDrawerTap,
      ),
      flexibleSpace: FlexibleSpaceBar(
        collapseMode: CollapseMode.parallax,
        background: RepaintBoundary(
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (banners.isNotEmpty)
                PageView.builder(
                  controller: _pageController,
                  itemCount: banners.length,
                  onPageChanged: (idx) => setState(() => _currentPage = idx),
                  itemBuilder: (context, index) => _HeroCarBackdrop(
                    imageUrl: banners[index].imageUrl,
                  ),
                )
              else
                const _HeroCarBackdrop(imageUrl: null),

              // Smooth dark gradient overlay
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    stops: [0.0, 0.35, 0.72, 1.0],
                    colors: [
                      Color(0xCC0F1115),
                      Color(0x550F1115),
                      Color(0xD90F1115),
                      AutomotiveDarkTokens.canvas,
                    ],
                  ),
                ),
              ),

              // Hero Content Overlay
              if (activeBanner != null)
                PositionedDirectional(
                  start: 16,
                  end: 16,
                  bottom: 14,
                  top: topPadding + 70,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      // Dark-glass pill badge (`تقسيط مرن`)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 11,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xCC1E1A12),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: AutomotiveDarkTokens.amber.withValues(
                              alpha: 0.45,
                            ),
                          ),
                        ),
                        child: Text(
                          activeBanner.badgeText,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AutomotiveDarkTokens.amber,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),

                      // Bold Headline
                      Text(
                        activeBanner.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.w900,
                          height: 1.2,
                        ),
                      ),
                      const SizedBox(height: 4),

                      // Subtitle
                      Text(
                        activeBanner.subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AutomotiveDarkTokens.textSecondary,
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 12),

                      // Amber CTA Button + Pagination Dots
                      Row(
                        children: [
                          Material(
                            color: AutomotiveDarkTokens.amber,
                            borderRadius: BorderRadius.circular(12),
                            child: InkWell(
                              onTap: () => widget.onBannerCtaTap(activeBanner),
                              borderRadius: BorderRadius.circular(12),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 9,
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      activeBanner.ctaLabel,
                                      style: const TextStyle(
                                        color: Color(0xFF111317),
                                        fontSize: 13,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    const Icon(
                                      Icons.arrow_forward_rounded,
                                      size: 16,
                                      color: Color(0xFF111317),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          const Spacer(),
                          if (banners.length > 1)
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: List.generate(banners.length, (i) {
                                final isActive = i == _currentPage;
                                return AnimatedContainer(
                                  duration: const Duration(milliseconds: 220),
                                  margin: const EdgeInsetsDirectional.only(
                                    start: 5,
                                  ),
                                  width: isActive ? 20 : 6,
                                  height: 6,
                                  decoration: BoxDecoration(
                                    color: isActive
                                        ? Colors.white
                                        : Colors.white.withValues(alpha: 0.35),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                );
                              }),
                            ),
                        ],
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

class _AutomotiveHeaderBar extends StatelessWidget {
  final String locationLabel;
  final int unreadCount;
  final VoidCallback onLocationTap;
  final VoidCallback onNotificationsTap;
  final VoidCallback onDrawerTap;

  const _AutomotiveHeaderBar({
    required this.locationLabel,
    required this.unreadCount,
    required this.onLocationTap,
    required this.onNotificationsTap,
    required this.onDrawerTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'السيارات والصيانة',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                    height: 1.15,
                  ),
                ),
                const SizedBox(height: 3),
                InkWell(
                  onTap: onLocationTap,
                  borderRadius: BorderRadius.circular(14),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 2.5,
                    ),
                    decoration: BoxDecoration(
                      color: AutomotiveDarkTokens.glassButtonBg,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: AutomotiveDarkTokens.glassButtonBorder,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.location_on_outlined,
                          size: 13,
                          color: AutomotiveDarkTokens.textSecondary,
                        ),
                        const SizedBox(width: 4),
                        Flexible(
                          child: Text(
                            locationLabel,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: AutomotiveDarkTokens.textSecondary,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        const SizedBox(width: 2),
                        const Icon(
                          Icons.keyboard_arrow_down_rounded,
                          size: 15,
                          color: AutomotiveDarkTokens.textSecondary,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          _GlassActionButton(
            icon: Icons.notifications_none_rounded,
            badgeCount: unreadCount,
            onTap: onNotificationsTap,
            semanticLabel: 'الإشعارات',
          ),
          const SizedBox(width: 8),
          _GlassActionButton(
            icon: Icons.menu_rounded,
            onTap: onDrawerTap,
            semanticLabel: 'القائمة الجانبية',
          ),
        ],
      ),
    );
  }
}

class _GlassActionButton extends StatelessWidget {
  final IconData icon;
  final int badgeCount;
  final VoidCallback onTap;
  final String semanticLabel;

  const _GlassActionButton({
    required this.icon,
    this.badgeCount = 0,
    required this.onTap,
    required this.semanticLabel,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: semanticLabel,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Material(
            color: AutomotiveDarkTokens.glassButtonBg,
            borderRadius: BorderRadius.circular(12),
            child: InkWell(
              onTap: onTap,
              borderRadius: BorderRadius.circular(12),
              child: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: AutomotiveDarkTokens.glassButtonBorder,
                  ),
                ),
                child: Icon(icon, color: Colors.white, size: 21),
              ),
            ),
          ),
          if (badgeCount > 0)
            PositionedDirectional(
              top: -4,
              end: -4,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                constraints: const BoxConstraints(minWidth: 18, minHeight: 18),
                decoration: BoxDecoration(
                  color: AutomotiveDarkTokens.sosAccent,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: AutomotiveDarkTokens.canvas,
                    width: 1.5,
                  ),
                ),
                child: Center(
                  child: Text(
                    badgeCount > 99 ? '99+' : '$badgeCount',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      fontFeatures: [FontFeature.tabularFigures()],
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

class _HeroCarBackdrop extends StatelessWidget {
  final String? imageUrl;

  const _HeroCarBackdrop({required this.imageUrl});

  @override
  Widget build(BuildContext context) {
    if (imageUrl != null && imageUrl!.isNotEmpty) {
      return CachedNetworkImage(
        imageUrl: imageUrl!,
        fit: BoxFit.cover,
        placeholder: (_, _) => const _FallbackCarBackdrop(),
        errorWidget: (_, _, _) => const _FallbackCarBackdrop(),
      );
    }
    return const _FallbackCarBackdrop();
  }
}

class _FallbackCarBackdrop extends StatelessWidget {
  const _FallbackCarBackdrop();

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [
            Color(0xFF232730),
            Color(0xFF151921),
            Color(0xFF0E1015),
          ],
        ),
      ),
      child: Align(
        alignment: AlignmentDirectional.centerEnd,
        child: Padding(
          padding: const EdgeInsetsDirectional.only(end: 20, bottom: 20),
          child: Icon(
            Icons.directions_car_filled_rounded,
            size: 136,
            color: AutomotiveDarkTokens.amber.withValues(alpha: 0.12),
          ),
        ),
      ),
    );
  }
}
