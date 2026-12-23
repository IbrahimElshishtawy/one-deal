import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:market_space/core/providers/core_providers.dart';
import 'package:market_space/core/routing/route_names.dart';
import 'package:market_space/core/theme/app_colors.dart';
import 'package:market_space/core/utils/responsive_utils.dart';
import 'package:market_space/features/appliances_decor/presentation/theme/commerce_design_tokens.dart';
import 'package:market_space/features/listings/presentation/widgets/location_selector_sheet.dart';
import 'package:market_space/features/locations/presentation/providers/locations_providers.dart';
import 'package:market_space/features/notifications/presentation/providers/user_notifications_providers.dart';
import 'package:market_space/shared/widgets/app_network_image.dart';

/// Premium Dark Immersive Hero Header for Appliances & Decor.
/// - Uses [SliverAppBar] with [FlexibleSpaceBar] so the hero image collapses
///   smoothly on scroll and the AppBar transitions from transparent to solid dark.
/// - Preserves RTL layout, Status Bar / SafeArea insets, Governorate location
///   selector, Notifications badge, and Drawer menu trigger.
/// - Uses only real project media URLs when provided, with a rich dark editorial
///   fallback gradient when no remote hero image is available.
class AppliancesImmersiveHeroHeader extends ConsumerWidget {
  final String? heroImageUrl;
  final VoidCallback onExploreTap;

  const AppliancesImmersiveHeroHeader({
    super.key,
    this.heroImageUrl,
    required this.onExploreTap,
  });

  static const Color _accentOrange = Color(0xFFF97316);
  static const Color _darkPinnedSurface = Color(0xFF12151B);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final isSmall = context.isSmallPhone;
    final hPad = context.horizontalScreenPadding;
    final topPadding = MediaQuery.paddingOf(context).top;

    final session = ref.watch(sessionProvider);
    final selectedGov = ref.watch(selectedGovernorateProvider);
    final selectedCity = ref.watch(selectedCityProvider);
    final locationDetection = ref.watch(deviceLocationDetectionProvider);
    final unreadCount = session.isAuthenticated
        ? ref.watch(userNotificationsProvider.select((s) => s.unreadCount))
        : 0;

    if (!locationDetection.hasAttempted &&
        !locationDetection.isDetecting &&
        selectedGov == null) {
      final locationNotifier = ref.read(
        deviceLocationDetectionProvider.notifier,
      );
      WidgetsBinding.instance.addPostFrameCallback((_) {
        locationNotifier.detectIfNeeded(languageCode: isArabic ? 'ar' : 'en');
      });
    }

    final locationDisplay = locationDetection.isDetecting
        ? (isArabic ? 'جاري تحديد الموقع...' : 'Detecting...')
        : selectedCity != null
        ? '${isArabic ? selectedGov?.nameAr ?? '' : selectedGov?.nameEn ?? ''} - ${isArabic ? selectedCity.nameAr : selectedCity.nameEn}'
        : selectedGov != null
        ? (isArabic ? selectedGov.nameAr : selectedGov.nameEn)
        : (locationDetection.detectedLabel != null &&
              locationDetection.detectedLabel!.isNotEmpty)
        ? locationDetection.detectedLabel!
        : (isArabic ? 'كل المحافظات' : 'All Governorates');

    final expandedHeight = isSmall ? 248.0 : 272.0;
    const toolbarHeight = 64.0;
    final bgColor = CommerceDesignTokens.backgroundOf(context);

    return SliverAppBar(
      key: const Key('appliances_immersive_hero_sliver'),
      pinned: true,
      stretch: true,
      automaticallyImplyLeading: false,
      elevation: 0,
      scrolledUnderElevation: 0,
      toolbarHeight: toolbarHeight,
      expandedHeight: expandedHeight,
      backgroundColor: _darkPinnedSurface,
      surfaceTintColor: Colors.transparent,
      flexibleSpace: LayoutBuilder(
        builder: (context, constraints) {
          final minExtent = toolbarHeight + topPadding;
          final maxExtent = expandedHeight + topPadding;
          final currentExtent = constraints.biggest.height;
          final range = (maxExtent - minExtent).clamp(1.0, double.infinity);
          final collapseT = (1.0 - ((currentExtent - minExtent) / range)).clamp(
            0.0,
            1.0,
          );
          final heroContentOpacity = (1.0 - (collapseT * 1.65)).clamp(0.0, 1.0);
          final appBarBgOpacity = ((collapseT - 0.55) / 0.45).clamp(0.0, 1.0);

          return Stack(
            fit: StackFit.expand,
            children: [
              // 1. Full-bleed Hero Image or Dark Editorial Backdrop
              _HeroBackdrop(
                imageUrl: heroImageUrl,
                backgroundColor: bgColor,
              ),

              // 2. Gradient Overlay (top scrim -> transparent -> deep dark bottom)
              DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    stops: const [0.0, 0.38, 0.78, 1.0],
                    colors: [
                      Colors.black.withValues(alpha: 0.62),
                      Colors.black.withValues(alpha: 0.24),
                      _darkPinnedSurface.withValues(alpha: 0.86),
                      bgColor,
                    ],
                  ),
                ),
              ),

              // 3. Editorial Hero Content (fades smoothly on scroll)
              if (heroContentOpacity > 0.01)
                PositionedDirectional(
                  start: hPad,
                  end: hPad,
                  bottom: 18,
                  child: IgnorePointer(
                    ignoring: heroContentOpacity < 0.25,
                    child: Opacity(
                      opacity: heroContentOpacity,
                      child: Column(
                        key: const Key('appliances_hero_editorial_content'),
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: _accentOrange.withValues(alpha: 0.18),
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(
                                color: _accentOrange.withValues(alpha: 0.55),
                              ),
                            ),
                            child: Text(
                              isArabic
                                  ? 'تجربة تسوق متكاملة للمنزل'
                                  : 'Curated Home & Decor',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFFFDBA74),
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            isArabic
                                ? 'جدّد بيتك بأحدث الأجهزة والديكور'
                                : 'Elevate Your Home & Living',
                            key: const Key('appliances_hero_headline'),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: isSmall ? 20 : 23,
                              fontWeight: FontWeight.w900,
                              height: 1.2,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(height: 5),
                          Text(
                            isArabic
                                ? 'تشكيلة مختارة من المعارض الموثقة بأفضل العروض اليومية'
                                : 'Handpicked appliances & decor from verified showrooms',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12.5,
                              height: 1.35,
                              color: Colors.white.withValues(alpha: 0.80),
                            ),
                          ),
                          const SizedBox(height: 12),
                          FilledButton.icon(
                            key: const Key('appliances_hero_cta'),
                            onPressed: onExploreTap,
                            style: FilledButton.styleFrom(
                              backgroundColor: _accentOrange,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 10,
                              ),
                              minimumSize: const Size(0, 40),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                              textStyle: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            icon: const Icon(
                              Icons.explore_rounded,
                              size: 18,
                            ),
                            label: Text(
                              isArabic
                                  ? 'استكشف المنتجات'
                                  : 'Explore Products',
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),

              // 4. Pinned Top AppBar (transparent over hero -> solid dark when collapsed)
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: Container(
                  key: const Key('appliances_home_app_bar'),
                  padding: EdgeInsetsDirectional.fromSTEB(
                    hPad,
                    topPadding + 8,
                    hPad,
                    8,
                  ),
                  decoration: BoxDecoration(
                    color: _darkPinnedSurface.withValues(
                      alpha: appBarBgOpacity,
                    ),
                    border: appBarBgOpacity > 0.85
                        ? Border(
                            bottom: BorderSide(
                              color: Colors.white.withValues(alpha: 0.08),
                            ),
                          )
                        : null,
                  ),
                  child: Row(
                    children: [
                      // Start (Right in RTL): Title + Location Selector
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              isArabic
                                  ? 'الأجهزة والديكور'
                                  : 'Appliances & Decor',
                              key: const Key('appliances_app_bar_title'),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: isSmall ? 16.5 : 18.5,
                                fontWeight: FontWeight.w900,
                                color: Colors.white,
                              ),
                            ),
                            const SizedBox(height: 1),
                            InkWell(
                              key: const Key('appliances_location_selector'),
                              onTap: () =>
                                  showLocationSelectorSheet(context, ref),
                              borderRadius: BorderRadius.circular(8),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 2,
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(
                                      Icons.location_on_outlined,
                                      size: 13.5,
                                      color: Color(0xFFF59E0B),
                                    ),
                                    const SizedBox(width: 4),
                                    Flexible(
                                      child: Text(
                                        locationDisplay,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w600,
                                          color: Colors.white.withValues(
                                            alpha: 0.82,
                                          ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 2),
                                    Icon(
                                      Icons.keyboard_arrow_down_rounded,
                                      size: 15,
                                      color: Colors.white.withValues(
                                        alpha: 0.75,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),

                      // End (Left in RTL): Notifications + Drawer
                      _HeroAppBarIconButton(
                        key: const Key('appliances_notifications_button'),
                        icon: unreadCount > 0
                            ? Icons.notifications_active_rounded
                            : Icons.notifications_none_rounded,
                        tooltip: isArabic ? 'الإشعارات' : 'Notifications',
                        badgeCount: unreadCount,
                        size: isSmall ? 38 : 40,
                        onTap: () =>
                            context.push(RouteNames.globalNotifications),
                      ),
                      const SizedBox(width: 8),
                      _HeroAppBarIconButton(
                        key: const Key('appliances_drawer_button'),
                        icon: Icons.menu_rounded,
                        tooltip: isArabic ? 'القائمة' : 'Menu',
                        size: isSmall ? 38 : 40,
                        onTap: () {
                          final scaffold = Scaffold.maybeOf(context);
                          if (scaffold?.hasDrawer == true) {
                            scaffold!.openDrawer();
                          } else if (context.canPop()) {
                            context.pop();
                          } else {
                            context.go(RouteNames.root);
                          }
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _HeroBackdrop extends StatelessWidget {
  final String? imageUrl;
  final Color backgroundColor;

  const _HeroBackdrop({
    required this.imageUrl,
    required this.backgroundColor,
  });

  @override
  Widget build(BuildContext context) {
    final hasImage = imageUrl != null && imageUrl!.trim().isNotEmpty;
    if (hasImage) {
      return AppNetworkImage(
        imageUrl: imageUrl!,
        fit: BoxFit.cover,
        width: double.infinity,
        height: double.infinity,
      );
    }

    // Premium Dark editorial ambient fallback when no remote image is present
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: AlignmentDirectional.topStart,
          end: AlignmentDirectional.bottomEnd,
          colors: [
            const Color(0xFF1E293B),
            const Color(0xFF131A26),
            backgroundColor,
          ],
        ),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          PositionedDirectional(
            top: -40,
            end: -30,
            child: Container(
              width: 180,
              height: 180,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: const Color(0xFFF97316).withValues(alpha: 0.14),
              ),
            ),
          ),
          PositionedDirectional(
            bottom: 20,
            start: -40,
            child: Container(
              width: 160,
              height: 160,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: const Color(0xFF38BDF8).withValues(alpha: 0.08),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _HeroAppBarIconButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;
  final double size;
  final int badgeCount;

  const _HeroAppBarIconButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onTap,
    this.size = 40,
    this.badgeCount = 0,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Material(
            color: Colors.black.withValues(alpha: 0.36),
            borderRadius: BorderRadius.circular(12),
            child: InkWell(
              onTap: onTap,
              borderRadius: BorderRadius.circular(12),
              child: Container(
                width: size,
                height: size,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.16),
                  ),
                ),
                child: Icon(icon, size: 20, color: Colors.white),
              ),
            ),
          ),
          if (badgeCount > 0)
            PositionedDirectional(
              top: -4,
              end: -4,
              child: Container(
                key: const Key('appliances_notifications_badge'),
                padding: const EdgeInsets.symmetric(
                  horizontal: 5,
                  vertical: 1.5,
                ),
                constraints: const BoxConstraints(minWidth: 18, minHeight: 18),
                decoration: BoxDecoration(
                  color: const Color(0xFFDC2626),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: AppColors.darkBackground,
                    width: 1.5,
                  ),
                ),
                child: Center(
                  child: Text(
                    badgeCount > 99 ? '99+' : '$badgeCount',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 9.5,
                      fontWeight: FontWeight.w800,
                      height: 1.1,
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
