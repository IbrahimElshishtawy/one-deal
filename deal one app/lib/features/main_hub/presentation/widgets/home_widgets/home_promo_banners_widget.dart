import 'package:material_ui/material_ui.dart';

import 'package:market_space/core/utils/responsive_utils.dart';
import 'package:market_space/features/main_hub/domain/entities/home_cms_config.dart';
import 'package:market_space/shared/widgets/app_network_image.dart';

/// Independent, Admin-configurable Promotional Banners widget for the Home Screen.
/// Supports carousel, single hero, and compact strip layouts with real uploaded imagery.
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
  final PageController _controller = PageController(viewportFraction: 0.92);
  int _activeIndex = 0;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final visible = widget.banners.take(widget.config.itemLimit).toList();
    if (visible.isEmpty) return const SizedBox.shrink();

    final hPad = context.horizontalScreenPadding;
    final height = widget.config.layout == 'compact_strip' ? 128.0 : 176.0;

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
        if (widget.config.settings['showIndicators'] != false) ...[
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(visible.length, (index) {
              final active = index == _activeIndex;
              return AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                margin: const EdgeInsets.symmetric(horizontal: 3),
                width: active ? 20 : 6,
                height: 6,
                decoration: BoxDecoration(
                  color: active
                      ? const Color(0xFF0F2A56)
                      : Colors.grey.withValues(alpha: 0.35),
                  borderRadius: BorderRadius.circular(3),
                ),
              );
            }),
          ),
        ],
      ],
    );
  }
}

class _PromoBannerCard extends StatelessWidget {
  final HomePromoBannerModel banner;
  final bool isArabic;
  final VoidCallback onTap;

  const _PromoBannerCard({
    required this.banner,
    required this.isArabic,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final bg = banner.resolvedBgColor;
    final desc = banner.description(isArabic: isArabic);
    final cta = banner.ctaLabel(isArabic: isArabic);

    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.12),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (banner.imageUrl.trim().isNotEmpty)
              AppNetworkImage(
                imageUrl: banner.imageUrl,
                fit: BoxFit.cover,
              ),
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: AlignmentDirectional.centerStart,
                  end: AlignmentDirectional.centerEnd,
                  colors: [
                    bg.withValues(alpha: 0.88),
                    bg.withValues(alpha: 0.52),
                    bg.withValues(alpha: 0.18),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    banner.title(isArabic: isArabic),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 16.5,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                      height: 1.25,
                    ),
                  ),
                  if (desc != null && desc.trim().isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(
                      desc,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12.5,
                        color: Colors.white.withValues(alpha: 0.90),
                        height: 1.35,
                      ),
                    ),
                  ],
                  if (cta != null && cta.trim().isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        cta,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: bg,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
