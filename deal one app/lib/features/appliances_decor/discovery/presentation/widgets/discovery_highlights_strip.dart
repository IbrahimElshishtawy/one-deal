import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart' hide TextDirection;
import 'package:material_ui/material_ui.dart';

import 'package:market_space/core/routing/route_names.dart';
import 'package:market_space/features/appliances_decor/discovery/domain/models/appliances_discovery_models.dart';
import 'package:market_space/features/appliances_decor/presentation/theme/commerce_design_tokens.dart';
import 'package:market_space/features/favorites/presentation/widgets/favorite_heart_button.dart';
import 'package:market_space/shared/widgets/app_network_image.dart';

/// Compact horizontal discovery strip used for Daily Discoveries, Trending Products,
/// and New Arrivals — each backed by real, deduplicated Backend data.
class DiscoveryHighlightsStrip extends StatelessWidget {
  final String stripKey;
  final String title;
  final String? subtitle;
  final IconData icon;
  final Color accentColor;
  final List<DiscoveryProductItem> items;
  final double horizontalPadding;

  const DiscoveryHighlightsStrip({
    super.key,
    required this.stripKey,
    required this.title,
    this.subtitle,
    required this.icon,
    required this.accentColor,
    required this.items,
    this.horizontalPadding = 16,
  });

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const SizedBox.shrink();
    final isArabic = Directionality.of(context) == TextDirection.rtl;

    return Column(
      key: Key(stripKey),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(
            horizontalPadding,
            18,
            horizontalPadding,
            10,
          ),
          child: Row(
            children: [
              Icon(icon, size: 18, color: accentColor),
              const SizedBox(width: 6),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: CommerceDesignTokens.titleLarge(context)),
                    if (subtitle != null && subtitle!.isNotEmpty)
                      Text(
                        subtitle!,
                        style: CommerceDesignTokens.caption(context),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
        SizedBox(
          height: 214,
          child: ListView.separated(
            padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
            scrollDirection: Axis.horizontal,
            itemCount: items.length,
            separatorBuilder: (_, _) => const SizedBox(width: 12),
            itemBuilder: (context, index) {
              final item = items[index];
              final listing = item.listing;
              final formattedPrice = _formatPrice(
                listing.price,
                listing.currency,
                isArabic,
              );

              return GestureDetector(
                onTap: () =>
                    context.push(RouteNames.listingDetailFor(listing.id)),
                child: SizedBox(
                  width: 146,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(14),
                        child: SizedBox(
                          height: 142,
                          width: 146,
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              if (listing.primaryImageUrl != null &&
                                  listing.primaryImageUrl!.trim().isNotEmpty)
                                AppNetworkImage(
                                  imageUrl: listing.primaryImageUrl!,
                                  fit: BoxFit.cover,
                                  variantSize: ImageVariantSize.smallCard,
                                  backgroundColor: const Color(0xFF16191E),
                                )
                              else
                                Container(
                                  color: const Color(0xFF16191E),
                                  child: const Icon(
                                    Icons.devices_other_rounded,
                                    color: Colors.white38,
                                  ),
                                ),
                              PositionedDirectional(
                                top: 6,
                                end: 6,
                                child: FavoriteHeartButton(
                                  listingId: listing.id,
                                  listing: listing,
                                  size: 28,
                                  iconSize: 14,
                                ),
                              ),
                              if (item.hasRealDiscount)
                                PositionedDirectional(
                                  top: 6,
                                  start: 6,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 6,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFDC2626),
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: Text(
                                      '-${item.discountPercent}%',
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
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        listing.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          height: 1.25,
                          color: CommerceDesignTokens.textPrimaryOf(context),
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        formattedPrice,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                          color: CommerceDesignTokens.priceAccentOf(context),
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  String _formatPrice(double price, String currency, bool isArabic) {
    final formatted = NumberFormat('#,##0', isArabic ? 'ar_EG' : 'en_US')
        .format(price.round());
    final unit = currency.toUpperCase() == 'EGP'
        ? (isArabic ? 'ج.م' : 'EGP')
        : currency;
    return '$formatted $unit';
  }
}

/// Lightweight, privacy-respecting Personalization control bar.
class PersonalizedDiscoveryBar extends StatelessWidget {
  final bool enabled;
  final int interestsCount;
  final ValueChanged<bool> onToggle;
  final VoidCallback onClear;
  final double horizontalPadding;

  const PersonalizedDiscoveryBar({
    super.key,
    required this.enabled,
    required this.interestsCount,
    required this.onToggle,
    required this.onClear,
    this.horizontalPadding = 16,
  });

  @override
  Widget build(BuildContext context) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    return Padding(
      key: const Key('personalized_discovery_bar'),
      padding: EdgeInsets.fromLTRB(horizontalPadding, 8, horizontalPadding, 4),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: CommerceDesignTokens.surfaceOf(context),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: CommerceDesignTokens.borderOf(context).withValues(alpha: 0.5),
          ),
        ),
        child: Row(
          children: [
            Icon(
              enabled ? Icons.auto_awesome_rounded : Icons.explore_outlined,
              size: 16,
              color: enabled
                  ? const Color(0xFFFBBF24)
                  : CommerceDesignTokens.textSecondaryOf(context),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                enabled
                    ? (interestsCount > 0
                          ? (isArabic
                                ? 'اقتراحات مخصصة حسب اهتماماتك'
                                : 'Personalized for your interests')
                          : (isArabic
                                ? 'استكشف أفكار ومنتجات يومية لمنزلك'
                                : 'Explore daily home ideas & products'))
                    : (isArabic
                          ? 'الاكتشاف العام (التخصيص متوقف)'
                          : 'General discovery (personalization off)'),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: CommerceDesignTokens.caption(context),
              ),
            ),
            if (enabled && interestsCount > 0)
              TextButton(
                onPressed: onClear,
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  minimumSize: const Size(0, 28),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: Text(
                  isArabic ? 'إعادة ضبط' : 'Reset',
                  style: const TextStyle(fontSize: 11),
                ),
              ),
            Switch.adaptive(
              value: enabled,
              onChanged: onToggle,
              materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
          ],
        ),
      ),
    );
  }
}
