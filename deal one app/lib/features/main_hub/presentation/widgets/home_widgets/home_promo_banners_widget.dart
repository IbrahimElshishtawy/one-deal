import 'dart:async';
import 'dart:ui';

import 'package:material_ui/material_ui.dart';

import 'package:market_space/core/utils/responsive_utils.dart';
import 'package:market_space/features/main_hub/domain/entities/home_cms_config.dart';
import 'package:market_space/shared/widgets/app_network_image.dart';

/// Independent, Admin-configurable Promotional Banners widget for the Home Screen.
/// Supports carousel, single hero, compact strip, and 2-column grid layouts, plus
/// per-banner design templates (`hero_overlay`, `split_card`, `glass_card`,
/// `minimal_card`, `image_only`), custom shapes, gradients, badges, and CTA styles.
class HomePromoBannersWidget extends StatefulWidget {
  final HomeWidgetConfigModel config;
  final List<HomePromoBannerModel> banners;
  final bool isArabic;
  final ValueChanged<HomePromoBannerModel> onBannerTap;

  const HomePromoBannersWidget({
    super.key,
    required this.config,
    required this.banners,
    required this.isArabic,
    required this.onBannerTap,
  });

  @override
  State<HomePromoBannersWidget> createState() => _HomePromoBannersWidgetState();
}

class _HomePromoBannersWidgetState extends State<HomePromoBannersWidget> {
  late PageController _controller;
  Timer? _autoPlayTimer;
  int _activeIndex = 0;

  double get _viewportFraction {
    final raw = (widget.config.settings['viewportFraction'] as num?)?.toDouble();
    if (raw != null && raw >= 0.7 && raw <= 1.0) return raw;
    return 0.92;
  }

  int get _autoPlaySeconds {
    final raw = (widget.config.settings['autoPlaySeconds'] as num?)?.toInt();
    return raw ?? 5;
  }

  @override
  void initState() {
    super.initState();
    _controller = PageController(viewportFraction: _viewportFraction);
    _setupAutoPlay();
  }

  @override
  void didUpdateWidget(covariant HomePromoBannersWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.config.settings['autoPlaySeconds'] !=
            widget.config.settings['autoPlaySeconds'] ||
        oldWidget.banners.length != widget.banners.length ||
        oldWidget.config.layout != widget.config.layout) {
      _setupAutoPlay();
    }
  }

  void _setupAutoPlay() {
    _autoPlayTimer?.cancel();
    _autoPlayTimer = null;
    final visibleCount = widget.banners.take(widget.config.itemLimit).length;
    final seconds = _autoPlaySeconds;
    if (seconds <= 0 ||
        visibleCount <= 1 ||
        widget.config.layout == 'single' ||
        widget.config.layout == 'grid_2col') {
      return;
    }
    _autoPlayTimer = Timer.periodic(Duration(seconds: seconds), (_) {
      if (!mounted || !_controller.hasClients) return;
      final next = (_activeIndex + 1) % visibleCount;
      _controller.animateToPage(
        next,
        duration: const Duration(milliseconds: 380),
        curve: Curves.easeOutCubic,
      );
    });
  }

  @override
  void dispose() {
    _autoPlayTimer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  double _resolveHeight(HomePromoBannerModel? firstBanner) {
    if (widget.config.layout == 'compact_strip') return 132.0;
    final sectionPreset = widget.config.settings['heightPreset']?.toString();
    final preset = (sectionPreset != null && sectionPreset.isNotEmpty)
        ? sectionPreset
        : (firstBanner?.styleConfig.heightPreset ?? 'standard');
    switch (preset) {
      case 'compact':
        return 132.0;
      case 'tall':
        return 216.0;
      default:
        return 176.0;
    }
  }

  @override
  Widget build(BuildContext context) {
    final visible = widget.banners.take(widget.config.itemLimit).toList();
    if (visible.isEmpty) return const SizedBox.shrink();

    final hPad = context.horizontalScreenPadding;
    final height = _resolveHeight(visible.first);

    if (widget.config.layout == 'grid_2col' && visible.length >= 2) {
      return Padding(
        key: const Key('home_promo_banners_widget'),
        padding: EdgeInsets.fromLTRB(hPad, 8, hPad, 6),
        child: GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: visible.length,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            mainAxisExtent: 152,
          ),
          itemBuilder: (context, index) => _PromoBannerCard(
            banner: visible[index],
            isArabic: widget.isArabic,
            compact: true,
            onTap: () => widget.onBannerTap(visible[index]),
          ),
        ),
      );
    }

    if (widget.config.layout == 'single' || visible.length == 1) {
      return Padding(
        key: const Key('home_promo_banners_widget'),
        padding: EdgeInsets.fromLTRB(hPad, 8, hPad, 6),
        child: SizedBox(
          height: height,
          child: _PromoBannerCard(
            banner: visible.first,
            isArabic: widget.isArabic,
            onTap: () => widget.onBannerTap(visible.first),
          ),
        ),
      );
    }

    final indicatorStyle =
        widget.config.settings['indicatorStyle']?.toString() ?? 'pill';
    final showIndicators =
        widget.config.settings['showIndicators'] != false &&
        indicatorStyle != 'none';

    return Column(
      key: const Key('home_promo_banners_widget'),
      children: [
        const SizedBox(height: 8),
        SizedBox(
          height: height,
          child: PageView.builder(
            controller: _controller,
            itemCount: visible.length,
            onPageChanged: (i) => setState(() => _activeIndex = i),
            itemBuilder: (context, index) => Padding(
              padding: const EdgeInsets.symmetric(horizontal: 5),
              child: _PromoBannerCard(
                banner: visible[index],
                isArabic: widget.isArabic,
                onTap: () => widget.onBannerTap(visible[index]),
              ),
            ),
          ),
        ),
        if (showIndicators) ...[
          const SizedBox(height: 8),
          _buildIndicators(
            context: context,
            count: visible.length,
            activeIndex: _activeIndex,
            style: indicatorStyle,
          ),
        ],
      ],
    );
  }

  Widget _buildIndicators({
    required BuildContext context,
    required int count,
    required int activeIndex,
    required String style,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final activeColor = isDark ? Colors.white : const Color(0xFF0F2A56);
    final inactiveColor = isDark
        ? Colors.white.withValues(alpha: 0.28)
        : Colors.grey.withValues(alpha: 0.35);

    if (style == 'bar') {
      final progress = count > 0 ? (activeIndex + 1) / count : 1.0;
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 64),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: progress,
            minHeight: 4,
            backgroundColor: inactiveColor,
            valueColor: AlwaysStoppedAnimation<Color>(activeColor),
          ),
        ),
      );
    }

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(count, (index) {
        final active = index == activeIndex;
        final width = style == 'dots' ? 7.0 : (active ? 20.0 : 6.0);
        return AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          margin: const EdgeInsets.symmetric(horizontal: 3),
          width: width,
          height: 6,
          decoration: BoxDecoration(
            color: active ? activeColor : inactiveColor,
            borderRadius: BorderRadius.circular(3),
          ),
        );
      }),
    );
  }
}

class _PromoBannerCard extends StatelessWidget {
  final HomePromoBannerModel banner;
  final bool isArabic;
  final bool compact;
  final VoidCallback onTap;

  const _PromoBannerCard({
    required this.banner,
    required this.isArabic,
    required this.onTap,
    this.compact = false,
  });

  Gradient _buildGradient({
    required Color primary,
    required Color secondary,
    required String direction,
    double opacity = 1.0,
  }) {
    final c1 = primary.withValues(alpha: opacity);
    final c2 = secondary.withValues(alpha: (opacity * 0.72).clamp(0.0, 1.0));
    final c3 = secondary.withValues(alpha: (opacity * 0.25).clamp(0.0, 1.0));

    switch (direction) {
      case 'vertical':
        return LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [c1, c2, c3],
        );
      case 'diagonal':
        return LinearGradient(
          begin: AlignmentDirectional.topStart,
          end: AlignmentDirectional.bottomEnd,
          colors: [c1, c2, c3],
        );
      default:
        return LinearGradient(
          begin: AlignmentDirectional.centerStart,
          end: AlignmentDirectional.centerEnd,
          colors: [c1, c2, c3],
        );
    }
  }

  CrossAxisAlignment _crossAxisAlignment(String textAlign) {
    switch (textAlign) {
      case 'center':
        return CrossAxisAlignment.center;
      case 'end':
        return CrossAxisAlignment.end;
      default:
        return CrossAxisAlignment.start;
    }
  }

  TextAlign _textAlign(String textAlign) {
    switch (textAlign) {
      case 'center':
        return TextAlign.center;
      case 'end':
        return TextAlign.end;
      default:
        return TextAlign.start;
    }
  }

  Widget? _buildBadge(HomeBannerStyleConfig style) {
    final label = style.badge(isArabic: isArabic);
    if (label == null) return null;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3.5),
      decoration: BoxDecoration(
        color: style.resolvedBadgeColor.withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(
          fontSize: 10.5,
          fontWeight: FontWeight.w700,
          color: Colors.white,
        ),
      ),
    );
  }

  Widget? _buildCta(HomeBannerStyleConfig style, String? cta) {
    if (style.ctaStyle == 'none' || cta == null || cta.trim().isEmpty) {
      return null;
    }
    final isOutline = style.ctaStyle == 'outline';
    final radius = style.ctaStyle == 'pill' ? 999.0 : 10.0;

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 10 : 14,
        vertical: compact ? 5 : 7,
      ),
      decoration: BoxDecoration(
        color: isOutline ? Colors.transparent : style.resolvedCtaBgColor,
        borderRadius: BorderRadius.circular(radius),
        border: isOutline
            ? Border.all(color: style.resolvedTextColor, width: 1.5)
            : null,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            cta,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: compact ? 11 : 12,
              fontWeight: FontWeight.w700,
              color: isOutline
                  ? style.resolvedTextColor
                  : style.resolvedCtaTextColor,
            ),
          ),
          if (!compact) ...[
            const SizedBox(width: 4),
            Icon(
              Icons.arrow_forward_rounded,
              size: 14,
              color: isOutline
                  ? style.resolvedTextColor
                  : style.resolvedCtaTextColor,
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildTextBlock(
    HomeBannerStyleConfig style,
    String? desc,
    String? cta,
  ) {
    final badge = _buildBadge(style);
    final ctaWidget = _buildCta(style, cta);
    final textColor = style.resolvedTextColor;
    final align = _textAlign(style.textAlign);

    return Column(
      crossAxisAlignment: _crossAxisAlignment(style.textAlign),
      mainAxisAlignment: MainAxisAlignment.center,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (badge != null) ...[
          badge,
          SizedBox(height: compact ? 5 : 8),
        ],
        Text(
          banner.title(isArabic: isArabic),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          textAlign: align,
          style: TextStyle(
            fontSize: compact ? 13.5 : 16.5,
            fontWeight: FontWeight.w800,
            color: textColor,
            height: 1.25,
          ),
        ),
        if (!compact && desc != null && desc.trim().isNotEmpty) ...[
          const SizedBox(height: 5),
          Text(
            desc,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            textAlign: align,
            style: TextStyle(
              fontSize: 12,
              color: textColor.withValues(alpha: 0.90),
              height: 1.35,
            ),
          ),
        ],
        if (ctaWidget != null) ...[
          SizedBox(height: compact ? 6 : 10),
          ctaWidget,
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final style = banner.styleConfig;
    final primary = banner.resolvedBgColor;
    final secondary = style.resolvedSecondaryColor;
    final desc = banner.description(isArabic: isArabic);
    final cta = banner.ctaLabel(isArabic: isArabic);
    final hasImage = banner.imageUrl.trim().isNotEmpty;

    Widget content;
    switch (style.template) {
      case 'split_card':
        content = Row(
          children: [
            Expanded(
              flex: 6,
              child: Padding(
                padding: EdgeInsets.all(compact ? 10 : 14),
                child: _buildTextBlock(style, desc, cta),
              ),
            ),
            Expanded(
              flex: 4,
              child: hasImage
                  ? AppNetworkImage(
                      imageUrl: banner.imageUrl,
                      fit: BoxFit.cover,
                      width: double.infinity,
                      height: double.infinity,
                    )
                  : Container(
                      color: Colors.black.withValues(alpha: 0.15),
                    ),
            ),
          ],
        );
        break;

      case 'minimal_card':
        content = Padding(
          padding: EdgeInsets.all(compact ? 10 : 16),
          child: Row(
            children: [
              Expanded(child: _buildTextBlock(style, desc, cta)),
              if (hasImage && !compact) ...[
                const SizedBox(width: 12),
                ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: AppNetworkImage(
                    imageUrl: banner.imageUrl,
                    width: 92,
                    height: 92,
                    fit: BoxFit.cover,
                  ),
                ),
              ],
            ],
          ),
        );
        break;

      case 'image_only':
        final badge = _buildBadge(style);
        final ctaWidget = _buildCta(style, cta);
        content = Stack(
          fit: StackFit.expand,
          children: [
            if (hasImage)
              AppNetworkImage(
                imageUrl: banner.imageUrl,
                fit: BoxFit.cover,
              ),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  if (badge != null) badge else const SizedBox.shrink(),
                  if (ctaWidget != null)
                    Align(
                      alignment: AlignmentDirectional.bottomEnd,
                      child: ctaWidget,
                    ),
                ],
              ),
            ),
          ],
        );
        break;

      case 'glass_card':
        content = Stack(
          fit: StackFit.expand,
          children: [
            if (hasImage)
              AppNetworkImage(
                imageUrl: banner.imageUrl,
                fit: BoxFit.cover,
              ),
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: _buildGradient(
                  primary: primary,
                  secondary: secondary,
                  direction: style.gradientDirection,
                  opacity: style.overlayOpacity * 0.55,
                ),
              ),
            ),
            Padding(
              padding: EdgeInsets.all(compact ? 8 : 12),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(
                  (style.borderRadius - 6).clamp(8.0, 24.0),
                ),
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
                  child: Container(
                    padding: EdgeInsets.all(compact ? 10 : 14),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.34),
                      borderRadius: BorderRadius.circular(
                        (style.borderRadius - 6).clamp(8.0, 24.0),
                      ),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.22),
                      ),
                    ),
                    child: _buildTextBlock(style, desc, cta),
                  ),
                ),
              ),
            ),
          ],
        );
        break;

      case 'hero_overlay':
      default:
        content = Stack(
          fit: StackFit.expand,
          children: [
            if (hasImage)
              AppNetworkImage(
                imageUrl: banner.imageUrl,
                fit: BoxFit.cover,
              ),
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: _buildGradient(
                  primary: primary,
                  secondary: secondary,
                  direction: style.gradientDirection,
                  opacity: style.overlayOpacity,
                ),
              ),
            ),
            Padding(
              padding: EdgeInsets.all(compact ? 10 : 16),
              child: _buildTextBlock(style, desc, cta),
            ),
          ],
        );
        break;
    }

    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: AlignmentDirectional.topStart,
            end: AlignmentDirectional.bottomEnd,
            colors: [primary, secondary],
          ),
          borderRadius: BorderRadius.circular(style.borderRadius),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.12),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        clipBehavior: Clip.antiAlias,
        child: content,
      ),
    );
  }
}
