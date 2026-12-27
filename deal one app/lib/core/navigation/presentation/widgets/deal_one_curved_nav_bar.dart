import 'dart:math' as math;
import 'dart:ui' show ImageFilter, lerpDouble;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:market_space/core/design_system/deal_one_brand_mark.dart';
import 'package:market_space/core/navigation/config/deal_one_navigation_tokens.dart';
import 'package:market_space/core/theme/app_colors.dart';
import 'package:market_space/core/utils/responsive_utils.dart';

/// View-model for a single slot inside [DealOneCurvedNavBar].
@immutable
class DealOneCurvedNavItem {
  final String id;
  final String label;
  final IconData icon;
  final IconData activeIcon;
  final bool useBrandMarkIcon;
  final int badgeCount;
  final bool isLoadingPlaceholder;
  final Key? itemKey;
  final Key? badgeKey;

  const DealOneCurvedNavItem({
    required this.id,
    required this.label,
    required this.icon,
    required this.activeIcon,
    this.useBrandMarkIcon = false,
    this.badgeCount = 0,
    this.isLoadingPlaceholder = false,
    this.itemKey,
    this.badgeKey,
  });
}

/// Shared curved-cradle bottom navigation bar matching Deal One's approved
/// buyer, seller, and section navigation design with fluid gliding transitions:
///
/// - Full-width docked surface with a smooth G1-continuous circular cradle
///   centered around the middle tab (when [items.length] is odd and >= 3).
/// - Gliding & morphing `#1B2B48` active circle that smoothly travels along a
///   gentle arc between tabs (supporting mid-flight retargeting on rapid taps).
/// - Center slot always renders a circular cradle socket: navy-filled when
///   active, white-filled with thin border when another tab is active.
class DealOneCurvedNavBar extends StatefulWidget {
  final Key? barKey;
  final List<DealOneCurvedNavItem> items;
  final int activeIndex;
  final ValueChanged<int> onItemTap;
  final bool isTranslucentGlass;

  const DealOneCurvedNavBar({
    super.key,
    this.barKey,
    required this.items,
    required this.activeIndex,
    required this.onItemTap,
    this.isTranslucentGlass = false,
  });

  @override
  State<DealOneCurvedNavBar> createState() => _DealOneCurvedNavBarState();
}

class _DealOneCurvedNavBarState extends State<DealOneCurvedNavBar>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late Animation<double> _curvedAnimation;

  late double _startLogicalX;
  late double _endLogicalX;
  late double _startCenterFactor;
  late double _endCenterFactor;

  bool get _hasCenterNotch =>
      widget.items.length.isOdd && widget.items.length >= 3;

  int get _centerIndex => _hasCenterNotch ? widget.items.length ~/ 2 : -1;

  double _logicalXForIndex(int index, int count) {
    if (count <= 0) return 0.5;
    final clamped = index.clamp(0, count - 1);
    return (clamped + 0.5) / count;
  }

  double _centerFactorForIndex(int index) {
    return (index >= 0 && index == _centerIndex) ? 1.0 : 0.0;
  }

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: DealOneBottomNavTokens.transitionDuration,
      value: 1.0,
    );
    _curvedAnimation = CurvedAnimation(
      parent: _controller,
      curve: DealOneBottomNavTokens.transitionCurve,
    );

    final initialIndex =
        widget.activeIndex >= 0 && widget.activeIndex < widget.items.length
        ? widget.activeIndex
        : _centerIndex;
    _startLogicalX = _logicalXForIndex(initialIndex, widget.items.length);
    _endLogicalX = _startLogicalX;
    _startCenterFactor = _centerFactorForIndex(widget.activeIndex);
    _endCenterFactor = _startCenterFactor;
  }

  @override
  void didUpdateWidget(covariant DealOneCurvedNavBar oldWidget) {
    super.didUpdateWidget(oldWidget);

    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final newDuration = disableAnimations
        ? Duration.zero
        : DealOneBottomNavTokens.transitionDuration;
    if (_controller.duration != newDuration) {
      _controller.duration = newDuration;
    }

    final validNew =
        widget.activeIndex >= 0 && widget.activeIndex < widget.items.length;
    final validOld =
        oldWidget.activeIndex >= 0 &&
        oldWidget.activeIndex < oldWidget.items.length;

    if (oldWidget.items.length != widget.items.length ||
        !validNew ||
        !validOld ||
        disableAnimations) {
      final fallback = validNew ? widget.activeIndex : _centerIndex;
      _startLogicalX = _logicalXForIndex(fallback, widget.items.length);
      _endLogicalX = _startLogicalX;
      _startCenterFactor = _centerFactorForIndex(widget.activeIndex);
      _endCenterFactor = _startCenterFactor;
      _controller.value = 1.0;
      return;
    }

    if (oldWidget.activeIndex != widget.activeIndex) {
      final t = _curvedAnimation.value;
      _startLogicalX = lerpDouble(_startLogicalX, _endLogicalX, t)!;
      _startCenterFactor = lerpDouble(
        _startCenterFactor,
        _endCenterFactor,
        t,
      )!;
      _endLogicalX = _logicalXForIndex(
        widget.activeIndex,
        widget.items.length,
      );
      _endCenterFactor = _centerFactorForIndex(widget.activeIndex);
      _controller.forward(from: 0.0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _handleTap(int index) {
    if (index != widget.activeIndex) {
      HapticFeedback.selectionClick();
    }
    widget.onItemTap(index);
  }

  @override
  Widget build(BuildContext context) {
    assert(
      widget.items.isNotEmpty,
      'DealOneCurvedNavBar requires at least 1 item',
    );

    final isSmall = context.isSmallPhone;
    final isDark = AppColors.isDark(context);
    final isRtl = Directionality.of(context) == TextDirection.rtl;
    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final transitionDuration = disableAnimations
        ? Duration.zero
        : DealOneBottomNavTokens.transitionDuration;
    final iconSwitchDuration = disableAnimations
        ? Duration.zero
        : DealOneBottomNavTokens.iconSwitchDuration;

    final centerIndex = _centerIndex;
    final hasActiveSelection =
        widget.activeIndex >= 0 && widget.activeIndex < widget.items.length;
    final isCenterActive =
        hasActiveSelection && widget.activeIndex == centerIndex;

    final topOverhang = isSmall
        ? DealOneBottomNavTokens.compactCradleTopOverhang
        : DealOneBottomNavTokens.cradleTopOverhang;
    final barBodyHeight = isSmall
        ? DealOneBottomNavTokens.compactCurvedBarBodyHeight
        : DealOneBottomNavTokens.curvedBarBodyHeight;
    final totalHeight = topOverhang + barBodyHeight;

    final centerCircleDiameter = isSmall
        ? DealOneBottomNavTokens.compactCenterCircleDiameter
        : DealOneBottomNavTokens.centerCircleDiameter;
    final sideCircleDiameter = isSmall
        ? DealOneBottomNavTokens.compactSideActiveCircleDiameter
        : DealOneBottomNavTokens.sideActiveCircleDiameter;
    final sideIconSize = isSmall
        ? DealOneBottomNavTokens.compactIconSize
        : DealOneBottomNavTokens.iconSize;
    final centerIconSize = isSmall
        ? DealOneBottomNavTokens.compactCenterIconSize
        : DealOneBottomNavTokens.centerIconSize;
    final labelFontSize = isSmall
        ? DealOneBottomNavTokens.compactLabelFontSize
        : DealOneBottomNavTokens.labelFontSize;

    final hPad = isSmall
        ? DealOneBottomNavTokens.compactHorizontalPadding
        : DealOneBottomNavTokens.horizontalPadding;
    final centerCircleCenterY =
        topOverhang - DealOneBottomNavTokens.centerCircleVerticalOffset;
    final sideCircleCenterY =
        (topOverhang + 4.0) + ((totalHeight - 26.0 - (topOverhang + 4.0)) / 2.0);

    final barBg = widget.isTranslucentGlass
        ? Colors.black.withValues(alpha: 0.28)
        : DealOneBottomNavTokens.barBackgroundOf(context);
    final barBorder = widget.isTranslucentGlass
        ? Colors.white.withValues(alpha: 0.14)
        : DealOneBottomNavTokens.barBorderOf(context);
    final activeBg = DealOneBottomNavTokens.activeBackgroundOf(context);
    final centerBorderColor = widget.isTranslucentGlass
        ? Colors.white.withValues(alpha: 0.22)
        : DealOneBottomNavTokens.centerCircleBorderOf(context);
    final shadowColor = widget.isTranslucentGlass
        ? Colors.black.withValues(alpha: 0.25)
        : (isDark
              ? Colors.black.withValues(alpha: 0.34)
              : DealOneBottomNavTokens.activeBackground.withValues(alpha: 0.08));
    final bottomInset = MediaQuery.paddingOf(context).bottom;

    final barBody = MediaQuery.withClampedTextScaling(
      minScaleFactor: 1.0,
      maxScaleFactor: 1.2,
      child: SizedBox(
        key: widget.barKey,
        width: double.infinity,
        height: totalHeight,
        child: CustomPaint(
          painter: DealOneCurvedNavPainter(
            backgroundColor: barBg,
            borderColor: barBorder,
            shadowColor: shadowColor,
            topOverhang: topOverhang,
            centerCircleDiameter: centerCircleDiameter,
            centerCircleVerticalOffset:
                DealOneBottomNavTokens.centerCircleVerticalOffset,
            cradleGap: DealOneBottomNavTokens.cradleGap,
            filletRadius: DealOneBottomNavTokens.cradleFilletRadius,
            hasCenterNotch: _hasCenterNotch,
          ),
          child: Align(
            alignment: Alignment.bottomCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: DealOneBottomNavTokens.maxBarWidth,
              ),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final rowWidth =
                      (constraints.maxWidth - (hPad * 2)).clamp(1.0, 2000.0);
                  final centerX = hPad + (rowWidth / 2.0);

                  return Stack(
                    clipBehavior: Clip.none,
                    children: [
                      // 1. Center cradle socket (white bordered base; becomes
                      // solid navy when settled on center tab).
                      if (_hasCenterNotch)
                        AnimatedBuilder(
                          animation: _controller,
                          builder: (context, _) {
                            final settledOnCenter =
                                isCenterActive && !_controller.isAnimating;
                            final centerItem = widget.items[centerIndex];
                            return Positioned(
                              left: centerX - (centerCircleDiameter / 2.0),
                              top: (centerCircleCenterY -
                                      (centerCircleDiameter / 2.0))
                                  .clamp(0.0, totalHeight),
                              child: IgnorePointer(
                                child: AnimatedContainer(
                                  key: Key(
                                    'deal_one_nav_center_circle_${centerItem.id}',
                                  ),
                                  duration: transitionDuration,
                                  curve: DealOneBottomNavTokens.transitionCurve,
                                  width: centerCircleDiameter,
                                  height: centerCircleDiameter,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: settledOnCenter ? activeBg : barBg,
                                    border: settledOnCenter
                                        ? null
                                        : Border.all(
                                            color: centerBorderColor,
                                            width: 1.2,
                                          ),
                                    boxShadow: settledOnCenter
                                        ? [
                                            BoxShadow(
                                              color: activeBg.withValues(
                                                alpha: isDark ? 0.45 : 0.24,
                                              ),
                                              blurRadius: 12,
                                              offset: const Offset(0, 4),
                                            ),
                                          ]
                                        : [
                                            BoxShadow(
                                              color: Colors.black.withValues(
                                                alpha: isDark ? 0.22 : 0.05,
                                              ),
                                              blurRadius: 6,
                                              offset: const Offset(0, 2),
                                            ),
                                          ],
                                  ),
                                ),
                              ),
                            );
                          },
                        ),

                      // 2. Gliding & morphing navy circle indicator across tabs.
                      if (hasActiveSelection)
                        AnimatedBuilder(
                          animation: _controller,
                          builder: (context, _) {
                            final isAnimating = _controller.isAnimating;
                            if (isCenterActive && !isAnimating) {
                              return const SizedBox.shrink();
                            }

                            final t = _curvedAnimation.value;
                            final logicalX = lerpDouble(
                              _startLogicalX,
                              _endLogicalX,
                              t,
                            )!;
                            final centerFactor = lerpDouble(
                              _startCenterFactor,
                              _endCenterFactor,
                              t,
                            )!;
                            final visualX = isRtl ? (1.0 - logicalX) : logicalX;
                            final pxCenterX = hPad + (visualX * rowWidth);

                            final arcLift =
                                isAnimating ? (math.sin(t * math.pi) * 6.0) : 0.0;
                            final pxCenterY =
                                lerpDouble(
                                  sideCircleCenterY,
                                  centerCircleCenterY,
                                  centerFactor,
                                )! -
                                arcLift;
                            final diameter = lerpDouble(
                              sideCircleDiameter,
                              centerCircleDiameter,
                              centerFactor,
                            )!;
                            final flightScale = isAnimating
                                ? (1.0 + (math.sin(t * math.pi) * 0.07))
                                : 1.0;

                            return Positioned(
                              left: pxCenterX - (diameter / 2.0),
                              top: (pxCenterY - (diameter / 2.0)).clamp(
                                0.0,
                                totalHeight,
                              ),
                              child: IgnorePointer(
                                child: Transform.scale(
                                  scale: flightScale,
                                  child: Container(
                                    key: const Key('deal_one_nav_active_circle'),
                                    width: diameter,
                                    height: diameter,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: activeBg,
                                      boxShadow: isDark
                                          ? const []
                                          : [
                                              BoxShadow(
                                                color: activeBg.withValues(
                                                  alpha: 0.22,
                                                ),
                                                blurRadius: 10,
                                                offset: const Offset(0, 4),
                                              ),
                                            ],
                                    ),
                                  ),
                                ),
                              ),
                            );
                          },
                        ),

                      // 3. Foreground icons & labels row.
                      Padding(
                        padding: EdgeInsets.symmetric(horizontal: hPad),
                        child: Row(
                          children: List.generate(widget.items.length, (index) {
                            final item = widget.items[index];
                            final isActive =
                                hasActiveSelection && index == widget.activeIndex;
                            final isCenter = index == centerIndex;

                            return Expanded(
                              child: item.isLoadingPlaceholder
                                  ? _CurvedNavLoadingPlaceholder(
                                      topOverhang: topOverhang,
                                      totalHeight: totalHeight,
                                      isSmall: isSmall,
                                    )
                                  : _CurvedNavTabSlot(
                                      item: item,
                                      isActive: isActive,
                                      isCenter: isCenter,
                                      totalHeight: totalHeight,
                                      topOverhang: topOverhang,
                                      centerCircleCenterY: centerCircleCenterY,
                                      centerCircleDiameter:
                                          centerCircleDiameter,
                                      sideIconSize: sideIconSize,
                                      centerIconSize: centerIconSize,
                                      labelFontSize: labelFontSize,
                                      transitionDuration: transitionDuration,
                                      iconSwitchDuration: iconSwitchDuration,
                                      onTap: () => _handleTap(index),
                                    ),
                            );
                          }),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );

    final wrappedBarBody = widget.isTranslucentGlass
        ? ClipRRect(
            borderRadius: BorderRadius.circular(28),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
              child: barBody,
            ),
          )
        : barBody;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        isSmall ? 10 : 14,
        0,
        isSmall ? 10 : 14,
        bottomInset + 10,
      ),
      child: wrappedBarBody,
    );
  }
}

class _CurvedNavTabSlot extends StatelessWidget {
  final DealOneCurvedNavItem item;
  final bool isActive;
  final bool isCenter;
  final double totalHeight;
  final double topOverhang;
  final double centerCircleCenterY;
  final double centerCircleDiameter;
  final double centerIconSize;
  final double sideIconSize;
  final double labelFontSize;
  final Duration transitionDuration;
  final Duration iconSwitchDuration;
  final VoidCallback onTap;

  const _CurvedNavTabSlot({
    required this.item,
    required this.isActive,
    required this.isCenter,
    required this.totalHeight,
    required this.topOverhang,
    required this.centerCircleCenterY,
    required this.centerCircleDiameter,
    required this.centerIconSize,
    required this.sideIconSize,
    required this.labelFontSize,
    required this.transitionDuration,
    required this.iconSwitchDuration,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final activeBg = DealOneBottomNavTokens.activeBackgroundOf(context);
    final activeFg = DealOneBottomNavTokens.activeForegroundOf(context);
    final activeLabelColor = DealOneBottomNavTokens.activeLabelOf(context);
    final inactiveLabelColor =
        DealOneBottomNavTokens.inactiveForegroundOf(context);
    final centerInactiveIconColor =
        DealOneBottomNavTokens.centerInactiveIconOf(context);
    final barBg = DealOneBottomNavTokens.barBackgroundOf(context);

    final labelColor = isActive ? activeLabelColor : inactiveLabelColor;
    final labelStyle = TextStyle(
      fontFamily: DealOneBottomNavTokens.fontFamily,
      fontSize: labelFontSize,
      height: 1.2,
      fontWeight: isActive
          ? DealOneBottomNavTokens.activeFontWeight
          : DealOneBottomNavTokens.inactiveFontWeight,
      color: labelColor,
    );

    final targetIconColor = isActive
        ? activeFg
        : (isCenter ? centerInactiveIconColor : inactiveLabelColor);

    final iconWidget = TweenAnimationBuilder<Color?>(
      duration: transitionDuration,
      curve: DealOneBottomNavTokens.transitionCurve,
      tween: ColorTween(end: targetIconColor),
      builder: (context, animatedColor, _) {
        return _NavIconWithBadge(
          icon: isActive ? item.activeIcon : item.icon,
          useBrandMarkIcon: item.useBrandMarkIcon,
          isActive: isActive,
          size: isCenter ? centerIconSize : sideIconSize,
          color: animatedColor ?? targetIconColor,
          badgeCount: item.badgeCount,
          badgeKey: item.badgeKey,
          badgeBorderColor: isActive ? activeBg : barBg,
          iconSwitchDuration: iconSwitchDuration,
        );
      },
    );

    final centerCircleTop =
        (centerCircleCenterY - (centerCircleDiameter / 2.0)).clamp(
          0.0,
          totalHeight,
        );

    return Semantics(
      button: true,
      selected: isActive,
      label: item.label,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          key: item.itemKey,
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          splashColor: activeBg.withValues(alpha: 0.08),
          highlightColor: Colors.transparent,
          child: SizedBox(
            height: totalHeight,
            child: Stack(
              alignment: Alignment.bottomCenter,
              clipBehavior: Clip.none,
              children: [
                if (isCenter)
                  Positioned(
                    top: centerCircleTop,
                    height: centerCircleDiameter,
                    width: centerCircleDiameter,
                    child: Center(
                      child: AnimatedSlide(
                        offset: isActive ? const Offset(0, -0.03) : Offset.zero,
                        duration: transitionDuration,
                        curve: DealOneBottomNavTokens.transitionCurve,
                        child: AnimatedScale(
                          scale: isActive ? 1.06 : 1.0,
                          duration: transitionDuration,
                          curve: DealOneBottomNavTokens.transitionCurve,
                          child: iconWidget,
                        ),
                      ),
                    ),
                  )
                else
                  Positioned(
                    top: topOverhang + 4.0,
                    bottom: 26.0,
                    left: 0,
                    right: 0,
                    child: Center(
                      child: AnimatedSlide(
                        offset: isActive ? const Offset(0, -0.03) : Offset.zero,
                        duration: transitionDuration,
                        curve: DealOneBottomNavTokens.transitionCurve,
                        child: AnimatedScale(
                          scale: isActive
                              ? DealOneBottomNavTokens.activeIconScale
                              : 1.0,
                          duration: transitionDuration,
                          curve: DealOneBottomNavTokens.transitionCurve,
                          child: iconWidget,
                        ),
                      ),
                    ),
                  ),
                Positioned(
                  left: 2,
                  right: 2,
                  bottom: 7.0,
                  child: AnimatedDefaultTextStyle(
                    duration: transitionDuration,
                    curve: DealOneBottomNavTokens.transitionCurve,
                    style: labelStyle,
                    child: Text(
                      item.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      softWrap: false,
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _NavIconWithBadge extends StatelessWidget {
  final IconData icon;
  final bool useBrandMarkIcon;
  final bool isActive;
  final double size;
  final Color color;
  final int badgeCount;
  final Key? badgeKey;
  final Color badgeBorderColor;
  final Duration iconSwitchDuration;

  const _NavIconWithBadge({
    required this.icon,
    this.useBrandMarkIcon = false,
    required this.isActive,
    required this.size,
    required this.color,
    required this.badgeCount,
    required this.badgeKey,
    required this.badgeBorderColor,
    required this.iconSwitchDuration,
  });

  @override
  Widget build(BuildContext context) {
    final iconWidget = useBrandMarkIcon
        ? AnimatedOpacity(
            duration: iconSwitchDuration,
            opacity: isActive ? 1.0 : 0.86,
            child: DealOneBrandMark(
              size: size + 4,
              isActive: isActive,
              fallbackColor: color,
            ),
          )
        : AnimatedSwitcher(
            duration: iconSwitchDuration,
            switchInCurve: Curves.easeOutCubic,
            switchOutCurve: Curves.easeInCubic,
            transitionBuilder: (child, animation) => FadeTransition(
              opacity: animation,
              child: ScaleTransition(
                scale: Tween<double>(begin: 0.85, end: 1.0).animate(animation),
                child: child,
              ),
            ),
            child: Icon(
              icon,
              key: ValueKey<bool>(isActive),
              size: size,
              color: color,
            ),
          );

    if (badgeCount <= 0) {
      return iconWidget;
    }

    final badgeText = badgeCount > 99 ? '99+' : '$badgeCount';
    return Stack(
      clipBehavior: Clip.none,
      children: [
        iconWidget,
        PositionedDirectional(
          top: -5,
          end: -9,
          child: Container(
            key: badgeKey,
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
            constraints: const BoxConstraints(minWidth: 16, minHeight: 16),
            decoration: BoxDecoration(
              color: const Color(0xFFDC2626),
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: badgeBorderColor, width: 1.2),
            ),
            alignment: Alignment.center,
            child: Text(
              badgeText,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 9.5,
                fontWeight: FontWeight.w700,
                height: 1.1,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _CurvedNavLoadingPlaceholder extends StatelessWidget {
  final double topOverhang;
  final double totalHeight;
  final bool isSmall;

  const _CurvedNavLoadingPlaceholder({
    required this.topOverhang,
    required this.totalHeight,
    required this.isSmall,
  });

  @override
  Widget build(BuildContext context) {
    final baseColor = DealOneBottomNavTokens.inactiveForegroundOf(
      context,
    ).withValues(alpha: 0.18);

    return SizedBox(
      key: const Key('section_nav_role_slot_loading'),
      height: totalHeight,
      child: Padding(
        padding: EdgeInsets.only(top: topOverhang + 6, bottom: 9),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: isSmall ? 18 : 20,
              height: isSmall ? 18 : 20,
              decoration: BoxDecoration(
                color: baseColor,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(height: 6),
            Container(
              width: isSmall ? 30 : 36,
              height: 8,
              decoration: BoxDecoration(
                color: baseColor,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Draws the docked navigation surface with a G1-continuous circular cradle
/// around the center floating action button.
class DealOneCurvedNavPainter extends CustomPainter {
  final Color backgroundColor;
  final Color borderColor;
  final Color shadowColor;
  final double topOverhang;
  final double centerCircleDiameter;
  final double centerCircleVerticalOffset;
  final double cradleGap;
  final double filletRadius;
  final bool hasCenterNotch;

  const DealOneCurvedNavPainter({
    required this.backgroundColor,
    required this.borderColor,
    required this.shadowColor,
    required this.topOverhang,
    required this.centerCircleDiameter,
    required this.centerCircleVerticalOffset,
    required this.cradleGap,
    required this.filletRadius,
    required this.hasCenterNotch,
  });

  Path _buildFloatingBarPath(Size size) {
    const cornerRadius = 24.0;
    final maxCorner = math.min(
      cornerRadius,
      math.min(size.width * 0.12, (size.height - topOverhang) * 0.48),
    );
    final path = Path()..moveTo(maxCorner, topOverhang);

    if (!_hasValidNotch(size)) {
      path.lineTo(size.width - maxCorner, topOverhang);
    } else {
      final cx = size.width / 2.0;
      final cy = topOverhang - centerCircleVerticalOffset;
      final rCradle = (centerCircleDiameter / 2.0) + cradleGap;
      final rFillet = filletRadius;
      final yFillet = topOverhang + rFillet;
      final dy = yFillet - cy;
      final sumR = rCradle + rFillet;
      final dx = math.sqrt((sumR * sumR) - (dy * dy));
      final theta = math.atan2(cy - yFillet, dx);

      // 1. Flat left segment to tangent point of left fillet.
      path.lineTo(cx - dx, topOverhang);

      // 2. Left smooth fillet shoulder curving downward into the cradle.
      path.arcTo(
        Rect.fromCircle(center: Offset(cx - dx, yFillet), radius: rFillet),
        -math.pi / 2.0,
        theta + (math.pi / 2.0),
        false,
      );

      // 3. Center circular cradle sweeping counter-clockwise under the circle.
      path.arcTo(
        Rect.fromCircle(center: Offset(cx, cy), radius: rCradle),
        math.pi + theta,
        -(math.pi + (2.0 * theta)),
        false,
      );

      // 4. Right smooth fillet shoulder curving back up to the flat top line.
      path.arcTo(
        Rect.fromCircle(center: Offset(cx + dx, yFillet), radius: rFillet),
        math.pi - theta,
        (math.pi / 2.0) + theta,
        false,
      );

      // 5. Flat right segment to the top-right corner start.
      path.lineTo(size.width - maxCorner, topOverhang);
    }

    // Rounded outer perimeter for floating pill appearance.
    path.arcToPoint(
      Offset(size.width, topOverhang + maxCorner),
      radius: Radius.circular(maxCorner),
    );
    path.lineTo(size.width, size.height - maxCorner);
    path.arcToPoint(
      Offset(size.width - maxCorner, size.height),
      radius: Radius.circular(maxCorner),
    );
    path.lineTo(maxCorner, size.height);
    path.arcToPoint(
      Offset(0, size.height - maxCorner),
      radius: Radius.circular(maxCorner),
    );
    path.lineTo(0, topOverhang + maxCorner);
    path.arcToPoint(
      Offset(maxCorner, topOverhang),
      radius: Radius.circular(maxCorner),
    );
    path.close();
    return path;
  }

  bool _hasValidNotch(Size size) {
    if (!hasCenterNotch) return false;
    final cx = size.width / 2.0;
    final cy = topOverhang - centerCircleVerticalOffset;
    final rCradle = (centerCircleDiameter / 2.0) + cradleGap;
    final rFillet = filletRadius;
    final yFillet = topOverhang + rFillet;
    final dy = yFillet - cy;
    final sumR = rCradle + rFillet;
    return dy < sumR && cx > sumR;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final fillPath = _buildFloatingBarPath(size);

    // Floating drop shadow behind the curved pill.
    final shadowPaint = Paint()
      ..color = shadowColor
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12);
    canvas.save();
    canvas.translate(0, 4.0);
    canvas.drawPath(fillPath, shadowPaint);
    canvas.restore();

    // Bar surface fill.
    final fillPaint = Paint()
      ..color = backgroundColor
      ..style = PaintingStyle.fill;
    canvas.drawPath(fillPath, fillPaint);

    // Crisp 1px border around the floating curved bar.
    final borderPaint = Paint()
      ..color = borderColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;
    canvas.drawPath(fillPath, borderPaint);
  }

  @override
  bool shouldRepaint(covariant DealOneCurvedNavPainter oldDelegate) {
    return backgroundColor != oldDelegate.backgroundColor ||
        borderColor != oldDelegate.borderColor ||
        shadowColor != oldDelegate.shadowColor ||
        topOverhang != oldDelegate.topOverhang ||
        centerCircleDiameter != oldDelegate.centerCircleDiameter ||
        centerCircleVerticalOffset != oldDelegate.centerCircleVerticalOffset ||
        cradleGap != oldDelegate.cradleGap ||
        filletRadius != oldDelegate.filletRadius ||
        hasCenterNotch != oldDelegate.hasCenterNotch;
  }
}
