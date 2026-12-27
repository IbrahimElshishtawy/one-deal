import 'dart:async';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:material_ui/material_ui.dart';

import 'package:market_space/features/main_hub/domain/entities/main_home_entities.dart';
import 'package:market_space/features/main_hub/presentation/theme/main_home_dark_tokens.dart';

/// Module 1: Immersive Full-Bleed Hero SliverAppBar for Flagship Main Home ("Deal One").
///
/// Top Bar (RTL):
/// - Start (Right): Bold brand title `Deal One` + clickable location pill (`📍 الغربية ⌄`)
/// - End (Left): Rounded dark-glass Notifications bell icon button with live unread badge
/// (Clean, no user profile avatar).
class MainHomeHeroSliverAppBar extends StatefulWidget {
  final List<MainHomeHeroBanner> banners;
  final String locationLabel;
  final int unreadNotificationsCount;
  final VoidCallback onLocationTap;
  final VoidCallback onNotificationsTap;
  final ValueChanged<MainHomeHeroBanner> onBannerCtaTap;

  const MainHomeHeroSliverAppBar({
    super.key,
    required this.banners,
    required this.locationLabel,
    required this.unreadNotificationsCount,
    required this.onLocationTap,
    required this.onNotificationsTap,
    required this.onBannerCtaTap,
  });

  @override
  State<MainHomeHeroSliverAppBar> createState() =>
      _MainHomeHeroSliverAppBarState();
}

class _MainHomeHeroSliverAppBarState extends State<MainHomeHeroSliverAppBar> {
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
  void didUpdateWidget(covariant MainHomeHeroSliverAppBar oldWidget) {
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
      backgroundColor: MainHomeDarkTokens.canvas,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      expandedHeight: 282,
      toolbarHeight: 62,
      titleSpacing: 0,
      title: _MainHomeHeaderBar(
        locationLabel: widget.locationLabel,
        unreadCount: widget.unreadNotificationsCount,
        onLocationTap: widget.onLocationTap,
        onNotificationsTap: widget.onNotificationsTap,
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
                  itemBuilder: (context, index) => _HeroPhotoBackdrop(
                    imageUrl: banners[index].imageUrl,
                  ),
                )
              else
                const _HeroPhotoBackdrop(imageUrl: null),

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
                      MainHomeDarkTokens.canvas,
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
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 11,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xCC1E1A12),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: MainHomeDarkTokens.amber.withValues(
                              alpha: 0.45,
                            ),
                          ),
                        ),
                        child: Text(
                          activeBanner.badgeText,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: MainHomeDarkTokens.amber,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        activeBanner.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 19.5,
                          fontWeight: FontWeight.w900,
                          height: 1.22,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        activeBanner.subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: MainHomeDarkTokens.textSecondary,
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Material(
                            color: MainHomeDarkTokens.amber,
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

class _MainHomeHeaderBar extends StatelessWidget {
  final String locationLabel;
  final int unreadCount;
  final VoidCallback onLocationTap;
  final VoidCallback onNotificationsTap;

  const _MainHomeHeaderBar({
    required this.locationLabel,
    required this.unreadCount,
    required this.onLocationTap,
    required this.onNotificationsTap,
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
                  'Deal One',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.2,
                    height: 1.1,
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
                      color: MainHomeDarkTokens.glassButtonBg,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: MainHomeDarkTokens.glassButtonBorder,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.location_on_outlined,
                          size: 13,
                          color: MainHomeDarkTokens.textSecondary,
                        ),
                        const SizedBox(width: 4),
                        Flexible(
                          child: Text(
                            locationLabel,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: MainHomeDarkTokens.textSecondary,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        const SizedBox(width: 2),
                        const Icon(
                          Icons.keyboard_arrow_down_rounded,
                          size: 15,
                          color: MainHomeDarkTokens.textSecondary,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Semantics(
            button: true,
            label: 'الإشعارات',
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Material(
                  color: MainHomeDarkTokens.glassButtonBg,
                  borderRadius: BorderRadius.circular(12),
                  child: InkWell(
                    onTap: onNotificationsTap,
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: MainHomeDarkTokens.glassButtonBorder,
                        ),
                      ),
                      child: const Icon(
                        Icons.notifications_none_rounded,
                        color: Colors.white,
                        size: 21,
                      ),
                    ),
                  ),
                ),
                if (unreadCount > 0)
                  PositionedDirectional(
                    top: -4,
                    end: -4,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 5,
                        vertical: 1,
                      ),
                      constraints: const BoxConstraints(
                        minWidth: 18,
                        minHeight: 18,
                      ),
                      decoration: BoxDecoration(
                        color: MainHomeDarkTokens.badgeRed,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: MainHomeDarkTokens.canvas,
                          width: 1.5,
                        ),
                      ),
                      child: Center(
                        child: Text(
                          unreadCount > 99 ? '99+' : '$unreadCount',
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
          ),
        ],
      ),
    );
  }
}

class _HeroPhotoBackdrop extends StatelessWidget {
  final String? imageUrl;

  const _HeroPhotoBackdrop({required this.imageUrl});

  @override
  Widget build(BuildContext context) {
    if (imageUrl != null && imageUrl!.isNotEmpty) {
      return CachedNetworkImage(
        imageUrl: imageUrl!,
        fit: BoxFit.cover,
        placeholder: (_, _) => const _FallbackMainBackdrop(),
        errorWidget: (_, _, _) => const _FallbackMainBackdrop(),
      );
    }
    return const _FallbackMainBackdrop();
  }
}

class _FallbackMainBackdrop extends StatelessWidget {
  const _FallbackMainBackdrop();

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [
            Color(0xFF1F2A3C),
            Color(0xFF161B24),
            Color(0xFF0F1115),
          ],
        ),
      ),
      child: Align(
        alignment: AlignmentDirectional.centerEnd,
        child: Padding(
          padding: const EdgeInsetsDirectional.only(end: 24, bottom: 24),
          child: Icon(
            Icons.apartment_rounded,
            size: 132,
            color: MainHomeDarkTokens.amber.withValues(alpha: 0.12),
          ),
        ),
      ),
    );
  }
}
