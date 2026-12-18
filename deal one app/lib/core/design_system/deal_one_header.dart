import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:market_space/core/design_system/deal_one_logo.dart';
import 'package:market_space/features/accounts/presentation/providers/user_profile_providers.dart';
import 'package:market_space/features/listings/presentation/widgets/location_selector_sheet.dart';
import 'package:market_space/features/locations/presentation/providers/locations_providers.dart';
import 'package:market_space/features/notifications/presentation/providers/user_notifications_providers.dart';
import 'package:market_space/core/providers/core_providers.dart';
import 'package:market_space/core/routing/route_names.dart';
import 'package:market_space/core/theme/app_colors.dart';
import 'package:market_space/core/utils/responsive_utils.dart';
import 'package:market_space/shared/widgets/app_network_image.dart';

/// Shared Deal One Marketplace Header matching all 7 Home reference PNGs:
/// - Warm circular portrait avatar with bottom overlapping Deal One handshake logo badge (`assets/image/logo.png`).
/// - Authenticated user's real full name (loaded from `userProfileProvider` / `activeUserDisplayNameProvider`) + Location pin.
/// - Two white rounded-square (`12dp`) icon buttons on the opposite side (Basket & Menu/Back).
class DealOneHomeHeader extends ConsumerWidget {
  final bool showBackToHub;
  final String? sectionBadge;
  final VoidCallback? onBackPressed;

  const DealOneHomeHeader({
    super.key,
    this.showBackToHub = false,
    this.sectionBadge,
    this.onBackPressed,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isSmall = context.isSmallPhone;
    final hPad = context.horizontalScreenPadding;
    final session = ref.watch(sessionProvider);
    final profileAsync = session.isAuthenticated
        ? ref.watch(userProfileProvider)
        : null;
    final profile = profileAsync?.valueOrNull;
    final cachedName = session.isAuthenticated
        ? ref.watch(activeUserDisplayNameProvider)?.trim()
        : null;
    final isVerifyingUser =
        session.isAuthenticated &&
        (profileAsync?.isLoading ?? false) &&
        profile == null;
    final hasVerificationError =
        session.isAuthenticated &&
        (profileAsync?.hasError ?? false) &&
        profile == null;
    final profileName = profile?.fullName.trim();
    final profilePhone = profile?.phone.trim();
    final userName = !session.isAuthenticated
        ? (isArabic ? 'مرحباً بك' : 'Welcome Guest')
        : (profileName != null && profileName.isNotEmpty)
        ? profileName
        : (cachedName != null && cachedName.isNotEmpty)
        ? cachedName
        : (profilePhone != null && profilePhone.isNotEmpty)
        ? profilePhone
        : (isArabic ? 'مستخدم Deal One' : 'Deal One User');
    final avatarUrl = profile?.avatarUrl;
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
        ? (isArabic ? 'جاري تحديد الموقع...' : 'Detecting location...')
        : selectedCity != null
        ? '${isArabic ? selectedGov?.nameAr ?? '' : selectedGov?.nameEn ?? ''} - ${isArabic ? selectedCity.nameAr : selectedCity.nameEn}'
        : selectedGov != null
        ? (isArabic ? selectedGov.nameAr : selectedGov.nameEn)
        : (locationDetection.detectedLabel != null &&
              locationDetection.detectedLabel!.isNotEmpty)
        ? locationDetection.detectedLabel!
        : (isArabic ? 'تحديد الموقع' : 'Select location');

    return Padding(
      padding: EdgeInsetsDirectional.fromSTEB(hPad, 12, hPad, 6),
      child: Row(
        children: [
          // Circular Portrait Avatar + Overlapping Deal One Logo Badge
          SizedBox(
            width: isSmall ? 46 : 54,
            height: isSmall ? 50 : 58,
            child: Stack(
              clipBehavior: Clip.none,
              alignment: Alignment.topCenter,
              children: [
                Container(
                  width: isSmall ? 44 : 52,
                  height: isSmall ? 44 : 52,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [Color(0xFFE7D2B8), Color(0xFFD2B48C)],
                    ),
                    border: Border.all(color: Colors.white, width: 2),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.08),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: ClipOval(
                    child: avatarUrl != null && avatarUrl.isNotEmpty
                        ? AppNetworkImage(
                            imageUrl: avatarUrl,
                            width: isSmall ? 44 : 52,
                            height: isSmall ? 44 : 52,
                            variantSize: ImageVariantSize.thumbnail,
                            fit: BoxFit.cover,
                            errorWidget: Icon(
                              Icons.person_rounded,
                              size: isSmall ? 26 : 30,
                              color: DealOneDesignColors.navy,
                            ),
                          )
                        : Icon(
                            Icons.person_rounded,
                            size: isSmall ? 26 : 30,
                            color: DealOneDesignColors.navy,
                          ),
                  ),
                ),
                Positioned(
                  bottom: -2,
                  child: Container(
                    width: isSmall ? 26 : 30,
                    height: isSmall ? 20 : 22,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 3,
                      vertical: 1.5,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(10),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.12),
                          blurRadius: 4,
                          offset: const Offset(0, 1),
                        ),
                      ],
                    ),
                    child: const DealOneLogo(
                      fallback: Center(
                        child: Text(
                          'DealOne',
                          style: TextStyle(
                            fontSize: 6.5,
                            fontWeight: FontWeight.w900,
                            color: DealOneDesignColors.navy,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          SizedBox(width: isSmall ? 8 : 10),

          // User Name + Location Selector
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Flexible(
                      flex: 3,
                      child: isVerifyingUser
                          ? _HeaderUserNameLoading(
                              isDark: isDark,
                              isSmall: isSmall,
                            )
                          : hasVerificationError
                          ? InkWell(
                              key: const Key('header_user_name_retry'),
                              onTap: () => ref.invalidate(userProfileProvider),
                              borderRadius: BorderRadius.circular(8),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Flexible(
                                    child: Text(
                                      (cachedName != null &&
                                              cachedName.isNotEmpty)
                                          ? cachedName
                                          : (isArabic
                                                ? 'تعذر التحقق • إعادة'
                                                : 'Verify account • Retry'),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: isSmall ? 13.5 : 15,
                                        fontWeight: FontWeight.w700,
                                        color: isDark
                                            ? AppColors.darkTextPrimary
                                            : DealOneDesignColors.navy,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 4),
                                  Icon(
                                    Icons.refresh_rounded,
                                    size: 15,
                                    color: isDark
                                        ? Colors.white70
                                        : DealOneDesignColors.navy,
                                  ),
                                ],
                              ),
                            )
                          : Text(
                              userName,
                              key: const Key('header_user_name_text'),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: isSmall ? 14.5 : 16.5,
                                fontWeight: FontWeight.w800,
                                color: isDark
                                    ? AppColors.darkTextPrimary
                                    : DealOneDesignColors.navy,
                              ),
                            ),
                    ),
                    if (sectionBadge != null && sectionBadge!.isNotEmpty) ...[
                      const SizedBox(width: 6),
                      Flexible(
                        flex: 2,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: DealOneDesignColors.navy.withValues(
                              alpha: isDark ? 0.45 : 0.08,
                            ),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            sectionBadge!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              color: isDark
                                  ? Colors.white
                                  : DealOneDesignColors.navy,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 2),
                InkWell(
                  onTap: () => showLocationSelectorSheet(context, ref),
                  borderRadius: BorderRadius.circular(8),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (locationDetection.isDetecting)
                        SizedBox(
                          width: 13,
                          height: 13,
                          child: CircularProgressIndicator(
                            strokeWidth: 1.8,
                            valueColor: AlwaysStoppedAnimation<Color>(
                              isDark
                                  ? Colors.white70
                                  : DealOneDesignColors.navy,
                            ),
                          ),
                        )
                      else
                        Icon(
                          Icons.pin_drop_rounded,
                          size: 15,
                          color: isDark
                              ? Colors.white70
                              : DealOneDesignColors.navy,
                        ),
                      const SizedBox(width: 5),
                      Flexible(
                        child: Text(
                          locationDisplay,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12.5,
                            color: locationDetection.isDetecting
                                ? (isDark
                                      ? Colors.white70
                                      : DealOneDesignColors.navy)
                                : AppColors.textMutedOf(context),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          SizedBox(width: isSmall ? 6 : 8),
          _DealOneSquareIconButton(
            key: const Key('header_notifications_button'),
            icon: unreadNotificationsCount > 0
                ? Icons.notifications_active_rounded
                : Icons.notifications_none_rounded,
            tooltip: isArabic ? 'الإشعارات' : 'Notifications',
            size: isSmall ? 38 : 42,
            badgeCount: unreadNotificationsCount,
            onTap: () => context.push(RouteNames.globalNotifications),
          ),
          if (Scaffold.maybeOf(context)?.hasDrawer == true ||
              showBackToHub ||
              sectionBadge != null) ...[
            SizedBox(width: isSmall ? 6 : 8),
            _DealOneSquareIconButton(
              icon: Icons.menu_rounded,
              tooltip: isArabic ? 'القائمة' : 'Menu',
              size: isSmall ? 38 : 42,
              onTap: () {
                final scaffoldState = Scaffold.maybeOf(context);
                if (scaffoldState?.hasDrawer == true) {
                  scaffoldState!.openDrawer();
                } else if (onBackPressed != null) {
                  onBackPressed!();
                } else if (context.canPop()) {
                  context.pop();
                } else {
                  context.go(RouteNames.root);
                }
              },
            ),
          ],
        ],
      ),
    );
  }
}

class _DealOneSquareIconButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;
  final double size;
  final int badgeCount;

  const _DealOneSquareIconButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onTap,
    this.size = 42,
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
                        : Colors.black.withValues(alpha: 0.05),
                  ),
                  boxShadow: isDark
                      ? null
                      : [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.04),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ],
                ),
                child: Icon(
                  icon,
                  size: 21,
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
                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
                constraints: const BoxConstraints(minWidth: 18, minHeight: 18),
                decoration: BoxDecoration(
                  color: const Color(0xFFDC2626),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: isDark ? AppColors.darkBackground : Colors.white,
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

class _HeaderUserNameLoading extends StatelessWidget {
  final bool isDark;
  final bool isSmall;

  const _HeaderUserNameLoading({required this.isDark, required this.isSmall});

  @override
  Widget build(BuildContext context) {
    final pillColor = isDark
        ? Colors.white.withValues(alpha: 0.14)
        : DealOneDesignColors.navy.withValues(alpha: 0.12);
    return Row(
      key: const Key('header_user_name_loading'),
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: isSmall ? 12 : 14,
          height: isSmall ? 12 : 14,
          child: CircularProgressIndicator(
            strokeWidth: 2,
            valueColor: AlwaysStoppedAnimation<Color>(
              isDark ? AppColors.darkTextPrimary : DealOneDesignColors.navy,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Flexible(
          child: Container(
            width: isSmall ? 84 : 112,
            height: isSmall ? 14 : 16,
            decoration: BoxDecoration(
              color: pillColor,
              borderRadius: BorderRadius.circular(6),
            ),
          ),
        ),
      ],
    );
  }
}
