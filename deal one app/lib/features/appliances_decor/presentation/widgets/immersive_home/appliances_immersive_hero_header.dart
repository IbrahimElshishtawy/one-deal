import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:market_space/core/providers/core_providers.dart';
import 'package:market_space/core/routing/route_names.dart';
import 'package:market_space/core/theme/app_colors.dart';
import 'package:market_space/core/utils/responsive_utils.dart';
import 'package:market_space/features/appliances_decor/application/providers/electronics_decor_config_provider.dart';
import 'package:market_space/features/appliances_decor/presentation/theme/commerce_design_tokens.dart';
import 'package:market_space/features/listings/presentation/widgets/location_selector_sheet.dart';
import 'package:market_space/features/locations/presentation/providers/locations_providers.dart';
import 'package:market_space/features/notifications/presentation/providers/user_notifications_providers.dart';
import 'package:market_space/shared/widgets/app_network_image.dart';

/// Compact Premium Dark Immersive Hero Header for Appliances & Decor.
/// - Controlled via Backend [HeroBannerConfig] (image, badge, title, subtitle, enabled).
/// - Compact expanded height (184/198dp) with smooth collapse to pinned dark AppBar.
/// - No large general discovery CTA button; instead provides a compact Discovery
///   icon button next to Notifications in the AppBar.
class AppliancesImmersiveHeroHeader extends ConsumerWidget {
  final HeroBannerConfig heroConfig;
  final String? fallbackHeroImageUrl;
  final VoidCallback onExploreTap;

  const AppliancesImmersiveHeroHeader({
    super.key,
    this.heroConfig = const HeroBannerConfig(),
    this.fallbackHeroImageUrl,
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

    const toolbarHeight = 58.0;
    final expandedHeight = heroConfig.enabled
        ? (isSmall ? 182.0 : 196.0)
        : toolbarHeight;
    final bgColor = CommerceDesignTokens.backgroundOf(context);
    final effectiveImageUrl = heroConfig.imageUrl.trim().isNotEmpty
        ? heroConfig.imageUrl.trim()
        : fallbackHeroImageUrl;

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
          final collapseT = heroConfig.enabled
              ? (1.0 - ((currentExtent - minExtent) / range)).clamp(0.0, 1.0)
              : 1.0;
          final heroContentOpacity = heroConfig.enabled
              ? (1.0 - (collapseT * 1.7)).clamp(0.0, 1.0)
              : 0.0;
          final appBarBgOpacity = heroConfig.enabled
              ? ((collapseT - 0.5) / 0.5).clamp(0.0, 1.0)
              : 1.0;

          return Stack(
            fit: StackFit.expand,
            children: [
              // 1. Full-bleed Hero Image or Dark Editorial Backdrop
              if (heroConfig.enabled)
                _HeroBackdrop(
                  imageUrl: effectiveImageUrl,
                  backgroundColor: bgColor,
                ),

              // 2. Gradient Overlay
              if (heroConfig.enabled)
                DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      stops: const [0.0, 0.42, 0.80, 1.0],
                      colors: [
                        Colors.black.withValues(alpha: 0.62),
                        Colors.black.withValues(alpha: 0.25),
                        _darkPinnedSurface.withValues(alpha: 0.88),
                        bgColor,
                      ],
                    ),
                  ),
                ),

              // 3. Compact Editorial Hero Content (NO large general discovery CTA)
              if (heroContentOpacity > 0.01)
                PositionedDirectional(
                  start: hPad,
                  end: hPad,
                  bottom: 12,
                  child: IgnorePointer(
                    ignoring: heroContentOpacity < 0.25,
                    child: Opacity(
                      opacity: heroContentOpacity,
                      child: Column(
                        key: const Key('appliances_hero_editorial_content'),
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if ((isArabic
                                  ? heroConfig.badgeAr
                                  : heroConfig.badgeEn)
                              .trim()
                              .isNotEmpty)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: _accentOrange.withValues(alpha: 0.18),
                                borderRadius: BorderRadius.circular(999),
                                border: Border.all(
                                  color: _accentOrange.withValues(alpha: 0.50),
                                ),
                              ),
                              child: Text(
                                isArabic
                                    ? heroConfig.badgeAr
                                    : heroConfig.badgeEn,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFFFDBA74),
                                ),
                              ),
                            ),
                          const SizedBox(height: 6),
                          Text(
                            isArabic
                                ? heroConfig.titleAr
                                : heroConfig.titleEn,
                            key: const Key('appliances_hero_headline'),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: isSmall ? 17.5 : 19.5,
                              fontWeight: FontWeight.w900,
                              height: 1.2,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            isArabic
                                ? heroConfig.subtitleAr
                                : heroConfig.subtitleEn,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 11.5,
                              height: 1.3,
                              color: Colors.white.withValues(alpha: 0.80),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),

              // 4. Pinned Top AppBar (Title+Location | Compact Discovery + Notifications + Drawer)
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: Container(
                  key: const Key('appliances_home_app_bar'),
                  padding: EdgeInsetsDirectional.fromSTEB(
                    hPad,
                    topPadding + 6,
                    hPad,
                    6,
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
                      // Start (Right in RTL): Title + Compact Location Selector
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
                                fontSize: isSmall ? 15.5 : 17,
                                fontWeight: FontWeight.w900,
                                color: Colors.white,
                              ),
                            ),
                            InkWell(
                              key: const Key('appliances_location_selector'),
                              onTap: () =>
                                  showLocationSelectorSheet(context, ref),
                              borderRadius: BorderRadius.circular(8),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 1.5,
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(
                                      Icons.location_on_outlined,
                                      size: 13,
                                      color: Color(0xFFF59E0B),
                                    ),
                                    const SizedBox(width: 3),
                                    Flexible(
                                      child: Text(
                                        locationDisplay,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 11,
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
                                      size: 14,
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
                      const SizedBox(width: 6),

                      // End (Left in RTL): Compact Discovery + Notifications + Drawer
                      _HeroAppBarIconButton(
                        key: const Key('appliances_discovery_button'),
                        icon: Icons.explore_outlined,
                        tooltip: isArabic ? 'اكتشف المنتجات' : 'Discover',
                        size: 36,
                        onTap: onExploreTap,
                      ),
                      const SizedBox(width: 6),
                      _HeroAppBarIconButton(
                        key: const Key('appliances_notifications_button'),
                        icon: unreadCount > 0
                            ? Icons.notifications_active_rounded
                            : Icons.notifications_none_rounded,
                        tooltip: isArabic ? 'الإشعارات' : 'Notifications',
                        badgeCount: unreadCount,
                        size: 36,
                        onTap: () =>
                            context.push(RouteNames.globalNotifications),
                      ),
                      const SizedBox(width: 6),
                      _HeroAppBarIconButton(
                        key: const Key('appliances_drawer_button'),
                        icon: Icons.menu_rounded,
                        tooltip: isArabic ? 'القائمة' : 'Menu',
                        size: 36,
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
            top: -36,
            end: -24,
            child: Container(
              width: 148,
              height: 148,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: const Color(0xFFF97316).withValues(alpha: 0.14),
              ),
            ),
          ),
          PositionedDirectional(
            bottom: 14,
            start: -32,
            child: Container(
              width: 132,
              height: 132,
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
    this.size = 36,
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
            borderRadius: BorderRadius.circular(10),
            child: InkWell(
              onTap: onTap,
              borderRadius: BorderRadius.circular(10),
              child: Container(
                width: size,
                height: size,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.16),
                  ),
                ),
                child: Icon(icon, size: 18.5, color: Colors.white),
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
                  horizontal: 4.5,
                  vertical: 1,
                ),
                constraints: const BoxConstraints(minWidth: 16, minHeight: 16),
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
                      fontSize: 9,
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
