import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:market_space/core/design_system/deal_one_design_tokens.dart';
import 'package:market_space/core/providers/core_providers.dart';
import 'package:market_space/core/routing/route_names.dart';
import 'package:market_space/core/theme/app_colors.dart';
import 'package:market_space/core/utils/responsive_utils.dart';
import 'package:market_space/features/listings/presentation/widgets/location_selector_sheet.dart';
import 'package:market_space/features/locations/presentation/providers/locations_providers.dart';
import 'package:market_space/features/notifications/presentation/providers/user_notifications_providers.dart';

/// Clean, compact buyer header dedicated to the Real Estate & Land section.
/// Displays section title, current governorate/location selector, notifications
/// bell with unread badge, and drawer button without crowding or text clipping.
class RealEstateHeader extends ConsumerWidget {
  const RealEstateHeader({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isSmall = context.isSmallPhone;
    final hPad = context.horizontalScreenPadding;

    final session = ref.watch(sessionProvider);
    final selectedGov = ref.watch(selectedGovernorateProvider);
    final selectedCity = ref.watch(selectedCityProvider);
    final locationDetection = ref.watch(deviceLocationDetectionProvider);
    final unreadNotificationsCount = session.isAuthenticated
        ? ref.watch(userNotificationsProvider.select((s) => s.unreadCount))
        : 0;

    if (!locationDetection.hasAttempted &&
        !locationDetection.isDetecting &&
        selectedGov == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        ref
            .read(deviceLocationDetectionProvider.notifier)
            .detectIfNeeded(languageCode: isArabic ? 'ar' : 'en');
      });
    }

    final locationDisplay = locationDetection.isDetecting
        ? (isArabic ? 'جاري التحديد...' : 'Detecting...')
        : selectedCity != null
        ? (isArabic ? selectedCity.nameAr : selectedCity.nameEn)
        : selectedGov != null
        ? (isArabic ? selectedGov.nameAr : selectedGov.nameEn)
        : (locationDetection.detectedLabel != null &&
              locationDetection.detectedLabel!.isNotEmpty)
        ? locationDetection.detectedLabel!
        : (isArabic ? 'كل المحافظات' : 'All Areas');

    final buttonSize = isSmall ? 38.0 : 40.0;

    return Padding(
      padding: EdgeInsetsDirectional.fromSTEB(hPad, 8, hPad, 6),
      child: Row(
        children: [
          // Section title + compact location selector
          Expanded(
            child: Row(
              children: [
                Flexible(
                  flex: 3,
                  child: Text(
                    isArabic ? 'عقارات وأراضي' : 'Real Estate',
                    key: const Key('real_estate_header_title'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: isSmall ? 17 : 19,
                      fontWeight: FontWeight.w900,
                      letterSpacing: -0.2,
                      color: isDark
                          ? AppColors.darkTextPrimary
                          : DealOneDesignColors.navy,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Flexible(
                  flex: 2,
                  child: Material(
                    color: isDark
                        ? AppColors.darkSurfaceElevated
                        : DealOneTokens.softTileBg,
                    borderRadius: BorderRadius.circular(20),
                    child: InkWell(
                      key: const Key('real_estate_location_selector'),
                      onTap: () => showLocationSelectorSheet(context, ref),
                      borderRadius: BorderRadius.circular(20),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: isDark
                                ? AppColors.darkBorder
                                : Colors.black.withValues(alpha: 0.06),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (locationDetection.isDetecting)
                              SizedBox(
                                width: 12,
                                height: 12,
                                child: CircularProgressIndicator(
                                  strokeWidth: 1.6,
                                  valueColor: AlwaysStoppedAnimation<Color>(
                                    isDark
                                        ? DealOneTokens.amberWarm
                                        : DealOneDesignColors.navy,
                                  ),
                                ),
                              )
                            else
                              Icon(
                                Icons.location_on_rounded,
                                size: 14,
                                color: isDark
                                    ? DealOneTokens.amberWarm
                                    : DealOneDesignColors.navy,
                              ),
                            const SizedBox(width: 4),
                            Flexible(
                              child: Text(
                                locationDisplay,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: isDark
                                      ? AppColors.darkTextPrimary
                                      : DealOneDesignColors.navy,
                                ),
                              ),
                            ),
                            const SizedBox(width: 2),
                            Icon(
                              Icons.keyboard_arrow_down_rounded,
                              size: 15,
                              color: AppColors.textMutedOf(context),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(width: 8),

          // Explore Discovery Center shortcut (Reels / Projects / Hot Deals)
          _HeaderIconButton(
            key: const Key('real_estate_explore_button'),
            icon: Icons.explore_outlined,
            tooltip: isArabic ? 'استكشف العقارات' : 'Explore Real Estate',
            size: buttonSize,
            onTap: () => context.push(RouteNames.realEstateExplore),
          ),

          const SizedBox(width: 6),

          // Notifications button
          _HeaderIconButton(
            key: const Key('header_notifications_button'),
            icon: unreadNotificationsCount > 0
                ? Icons.notifications_active_rounded
                : Icons.notifications_none_rounded,
            tooltip: isArabic ? 'الإشعارات' : 'Notifications',
            size: buttonSize,
            badgeCount: unreadNotificationsCount,
            onTap: () => context.push(RouteNames.globalNotifications),
          ),

          const SizedBox(width: 6),

          // Side Drawer Menu button
          _HeaderIconButton(
            key: const Key('real_estate_drawer_button'),
            icon: Icons.menu_rounded,
            tooltip: isArabic ? 'القائمة' : 'Menu',
            size: buttonSize,
            onTap: () {
              final scaffoldState = Scaffold.maybeOf(context);
              if (scaffoldState?.hasDrawer == true) {
                scaffoldState!.openDrawer();
              } else if (context.canPop()) {
                context.pop();
              } else {
                context.go(RouteNames.root);
              }
            },
          ),
        ],
      ),
    );
  }
}

/// Compact Real Estate search + advanced filters shortcut row.
/// Map navigation lives exclusively in the Bottom Navigation Bar.
class RealEstateSearchRow extends StatelessWidget {
  final String hintText;
  final int activeFilterCount;
  final VoidCallback onSearchTap;
  final VoidCallback onFilterTap;

  const RealEstateSearchRow({
    super.key,
    required this.hintText,
    required this.activeFilterCount,
    required this.onSearchTap,
    required this.onFilterTap,
  });

  @override
  Widget build(BuildContext context) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final hPad = context.horizontalScreenPadding;
    final iconColor = isDark ? Colors.white : DealOneDesignColors.navy;
    final borderColor = isDark
        ? AppColors.darkBorder
        : Colors.black.withValues(alpha: 0.08);
    final surfaceColor = isDark ? AppColors.darkSurface : Colors.white;

    return Padding(
      padding: EdgeInsetsDirectional.fromSTEB(hPad, 2, hPad, 6),
      child: Row(
        children: [
          Expanded(
            child: Material(
              color: surfaceColor,
              borderRadius: BorderRadius.circular(14),
              child: InkWell(
                key: const Key('real_estate_search_field'),
                onTap: onSearchTap,
                borderRadius: BorderRadius.circular(14),
                child: Container(
                  constraints: const BoxConstraints(minHeight: 46),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 9,
                  ),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: borderColor),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.search_rounded,
                        size: 20,
                        color: isDark
                            ? AppColors.darkTextSecondary
                            : DealOneDesignColors.navy,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          hintText,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 13.5,
                            color: AppColors.textMutedOf(context),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          _CompactActionSquare(
            key: const Key('real_estate_advanced_filters_button'),
            icon: Icons.tune,
            tooltip: isArabic ? 'فلاتر متقدمة' : 'Advanced Filters',
            iconColor: activeFilterCount > 0 ? Colors.white : iconColor,
            surfaceColor: activeFilterCount > 0
                ? DealOneDesignColors.navy
                : surfaceColor,
            borderColor: activeFilterCount > 0
                ? DealOneDesignColors.navy
                : borderColor,
            badgeCount: activeFilterCount,
            onTap: onFilterTap,
          ),
        ],
      ),
    );
  }
}

class _CompactActionSquare extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final Color iconColor;
  final Color surfaceColor;
  final Color borderColor;
  final int badgeCount;
  final VoidCallback onTap;

  const _CompactActionSquare({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.iconColor,
    required this.surfaceColor,
    required this.borderColor,
    this.badgeCount = 0,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Material(
            color: surfaceColor,
            borderRadius: BorderRadius.circular(14),
            child: InkWell(
              onTap: onTap,
              borderRadius: BorderRadius.circular(14),
              child: Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: borderColor),
                ),
                child: Icon(icon, size: 20, color: iconColor),
              ),
            ),
          ),
          if (badgeCount > 0)
            PositionedDirectional(
              top: -4,
              end: -4,
              child: Container(
                key: const Key('real_estate_filter_badge'),
                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                constraints: const BoxConstraints(minWidth: 18, minHeight: 18),
                decoration: BoxDecoration(
                  color: DealOneDesignColors.amberPrice,
                  borderRadius: BorderRadius.circular(9),
                ),
                alignment: Alignment.center,
                child: Text(
                  badgeCount > 9 ? '9+' : '$badgeCount',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _HeaderIconButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;
  final double size;
  final int badgeCount;

  const _HeaderIconButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onTap,
    this.size = 40,
    this.badgeCount = 0,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Tooltip(
      message: tooltip,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Material(
            color: isDark ? AppColors.darkSurface : Colors.white,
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
                    color: isDark
                        ? AppColors.darkBorder
                        : Colors.black.withValues(alpha: 0.07),
                  ),
                ),
                child: Icon(
                  icon,
                  size: 20,
                  color: isDark ? Colors.white : DealOneDesignColors.navy,
                ),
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
                  color: const Color(0xFFDC2626),
                  borderRadius: BorderRadius.circular(9),
                  border: Border.all(
                    color: isDark ? AppColors.darkBackground : Colors.white,
                    width: 1.5,
                  ),
                ),
                alignment: Alignment.center,
                child: Text(
                  badgeCount > 99 ? '99+' : '$badgeCount',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 9.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
