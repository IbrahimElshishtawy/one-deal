import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'package:market_space/core/widgets/cards/models/listing_card_view_data.dart';
import 'package:market_space/shared/widgets/app_network_image.dart';

/// Unified Adaptive Listing Card for all Deal One verticals
/// (Main Home, Real Estate, Cars, Appliances & Decor, Building Materials,
/// Fashion, and Services).
///
/// Strictly decoupled from vertical domain models via [ListingCardViewData].
/// Designed for zero dead space and strict overflow protection inside 2-column
/// grids (`dealOneListingGridDelegate`).
class DealOneListingCard extends StatefulWidget {
  final ListingCardViewData data;
  final VoidCallback? onTap;
  final VoidCallback? onFavoriteToggle;
  final VoidCallback? onActionTap;

  /// Optional quantity badge shown on `addToCart` / `addToRfq` CTA button.
  final int actionBadgeCount;

  /// Optional completed state (shows checkmark on CTA button).
  final bool isActionCompleted;

  const DealOneListingCard({
    super.key,
    required this.data,
    this.onTap,
    this.onFavoriteToggle,
    this.onActionTap,
    this.actionBadgeCount = 0,
    this.isActionCompleted = false,
  });

  static const Color surfaceColor = Color(0xFF1A1D21);
  static const Color borderColor = Color(0xFF2A2F36);
  static const Color amberAccent = Color(0xFFF59E0B);
  static const Color successGreen = Color(0xFF22C55E);
  static const Color infoBlue = Color(0xFF3B82F6);
  static const Color textPrimary = Color(0xFFF9FAFB);
  static const Color textMuted = Color(0xFF9CA3AF);

  @override
  State<DealOneListingCard> createState() => _DealOneListingCardState();
}

class _DealOneListingCardState extends State<DealOneListingCard>
    with SingleTickerProviderStateMixin {
  late bool _optimisticFavorite;
  late final AnimationController _heartController;
  late final Animation<double> _heartScale;

  @override
  void initState() {
    super.initState();
    _optimisticFavorite = widget.data.isFavorite;
    _heartController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 220),
    );
    _heartScale = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween<double>(begin: 1.0, end: 1.24)
            .chain(CurveTween(curve: Curves.easeOut)),
        weight: 45,
      ),
      TweenSequenceItem(
        tween: Tween<double>(begin: 1.24, end: 1.0)
            .chain(CurveTween(curve: Curves.easeInOut)),
        weight: 55,
      ),
    ]).animate(_heartController);
  }

  @override
  void didUpdateWidget(covariant DealOneListingCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.data.isFavorite != widget.data.isFavorite) {
      _optimisticFavorite = widget.data.isFavorite;
    }
  }

  @override
  void dispose() {
    _heartController.dispose();
    super.dispose();
  }

  void _handleFavoriteTap() {
    HapticFeedback.selectionClick();
    setState(() {
      _optimisticFavorite = !_optimisticFavorite;
    });
    _heartController.forward(from: 0);
    widget.onFavoriteToggle?.call();
  }

  IconData _fallbackIconForSection(String sectionType) {
    return switch (sectionType.toLowerCase()) {
      'cars' || 'automotive' => Icons.directions_car_rounded,
      'real_estate' || 'real-estate' => Icons.apartment_rounded,
      'materials' || 'building-materials' => Icons.construction_rounded,
      'appliances' || 'home-appliances' => Icons.kitchen_rounded,
      'fashion' => Icons.checkroom_rounded,
      'services' => Icons.handyman_rounded,
      _ => Icons.image_outlined,
    };
  }

  @override
  Widget build(BuildContext context) {
    final data = widget.data;
    final hasRating = data.rating != null && data.rating! > 0;
    final hasBadge =
        data.badgeLabel != null && data.badgeLabel!.trim().isNotEmpty;
    final hasMicroSpecs =
        data.microSpecs != null && data.microSpecs!.trim().isNotEmpty;

    return Material(
      color: DealOneListingCard.surfaceColor,
      borderRadius: BorderRadius.circular(16),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: widget.onTap,
        borderRadius: BorderRadius.circular(16),
        splashColor: Colors.white.withValues(alpha: 0.06),
        highlightColor: Colors.white.withValues(alpha: 0.03),
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: DealOneListingCard.borderColor,
              width: 1,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // ── Top Media Section (~48% of card height) ──
              Expanded(
                flex: 48,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    AppNetworkImage(
                      imageUrl: data.imageUrl.isNotEmpty ? data.imageUrl : null,
                      variantSize: ImageVariantSize.mediumCard,
                      fit: BoxFit.cover,
                      backgroundColor: const Color(0xFF14171A),
                      fallbackIcon: _fallbackIconForSection(data.sectionType),
                    ),
                    // Subtle bottom gradient scrim for seamless transition into card body
                    const Positioned.fill(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            stops: [0.58, 1.0],
                            colors: [
                              Colors.transparent,
                              Color(0xD91A1D21),
                            ],
                          ),
                        ),
                      ),
                    ),
                    // Top-Start (Top-Right in RTL) Dark-Glass Status Pill
                    if (hasBadge)
                      PositionedDirectional(
                        top: 8,
                        start: 8,
                        child: _StatusGlassPill(
                          label: data.badgeLabel!.trim(),
                          variant: data.badgeVariant,
                        ),
                      ),
                    // Top-End (Top-Left in RTL) Compact Circular Favorite Button
                    PositionedDirectional(
                      top: 8,
                      end: 8,
                      child: _FavoriteGlassButton(
                        isFavorite: _optimisticFavorite,
                        scaleAnimation: _heartScale,
                        onTap: _handleFavoriteTap,
                      ),
                    ),
                  ],
                ),
              ),

              // ── Bottom Details Section (~52% of card height) ──
              Expanded(
                flex: 52,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          // Row 1: Brand/Provider + Verified Checkmark | Amber Star + Rating
                          Row(
                            children: [
                              Expanded(
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Flexible(
                                      child: Text(
                                        data.providerOrBrandName,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w500,
                                          color: DealOneListingCard.textMuted,
                                          height: 1.2,
                                        ),
                                      ),
                                    ),
                                    if (data.isVerified) ...[
                                      const SizedBox(width: 3),
                                      const Icon(
                                        Icons.check_rounded,
                                        size: 13,
                                        color: DealOneListingCard.successGreen,
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                              if (hasRating) ...[
                                const SizedBox(width: 6),
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      data.rating!.toStringAsFixed(1),
                                      style: const TextStyle(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w600,
                                        color: Color(0xFFE5E7EB),
                                        fontFeatures: [
                                          FontFeature.tabularFigures(),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 2),
                                    const Icon(
                                      Icons.star_rounded,
                                      size: 13.5,
                                      color: DealOneListingCard.amberAccent,
                                    ),
                                  ],
                                ),
                              ],
                            ],
                          ),
                          const SizedBox(height: 3),

                          // Row 2: Bold White Title (max 2 lines)
                          Text(
                            data.title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: DealOneListingCard.textPrimary,
                              height: 1.2,
                            ),
                          ),

                          // Row 3: Dynamic Micro-Specs (single concise line)
                          if (hasMicroSpecs) ...[
                            const SizedBox(height: 2),
                            Text(
                              data.microSpecs!.trim(),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w400,
                                color: DealOneListingCard.textMuted,
                                height: 1.2,
                              ),
                            ),
                          ],
                        ],
                      ),

                      // Row 4: Bold Amber Price (or "حسب المعاينة") + Contextual Action CTA
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Expanded(
                            child: Align(
                              alignment: AlignmentDirectional.centerStart,
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: AlignmentDirectional.centerStart,
                                child: Text(
                                  data.formattedPrice.trim().isEmpty
                                      ? 'حسب المعاينة'
                                      : data.formattedPrice,
                                  maxLines: 1,
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w800,
                                    color: DealOneListingCard.amberAccent,
                                    fontFeatures: [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          _ContextualActionButton(
                            actionType: data.actionType,
                            badgeCount: widget.actionBadgeCount,
                            isCompleted: widget.isActionCompleted,
                            onTap: widget.onActionTap,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatusGlassPill extends StatelessWidget {
  final String label;
  final ListingBadgeVariant variant;

  const _StatusGlassPill({
    required this.label,
    required this.variant,
  });

  @override
  Widget build(BuildContext context) {
    final (accentColor, textColor, showDot) = switch (variant) {
      ListingBadgeVariant.success => (
        DealOneListingCard.successGreen,
        const Color(0xFF4ADE80),
        true,
      ),
      ListingBadgeVariant.warning => (
        DealOneListingCard.amberAccent,
        const Color(0xFFFBBF24),
        false,
      ),
      ListingBadgeVariant.info => (
        DealOneListingCard.infoBlue,
        const Color(0xFF93C5FD),
        false,
      ),
      ListingBadgeVariant.neutral => (
        const Color(0xFF9CA3AF),
        const Color(0xFFE5E7EB),
        false,
      ),
    };

    return Container(
      constraints: const BoxConstraints(maxWidth: 118),
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.65),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: accentColor.withValues(alpha: 0.45),
          width: 1,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (showDot) ...[
            Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(
                color: accentColor,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 5),
          ],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: textColor,
                fontSize: 10.5,
                fontWeight: FontWeight.w700,
                height: 1.15,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FavoriteGlassButton extends StatelessWidget {
  final bool isFavorite;
  final Animation<double> scaleAnimation;
  final VoidCallback onTap;

  const _FavoriteGlassButton({
    required this.isFavorite,
    required this.scaleAnimation,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.black.withValues(alpha: 0.58),
      shape: CircleBorder(
        side: BorderSide(
          color: Colors.white.withValues(alpha: 0.14),
          width: 1,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: SizedBox(
          width: 34,
          height: 34,
          child: ScaleTransition(
            scale: scaleAnimation,
            child: Icon(
              isFavorite
                  ? Icons.favorite_rounded
                  : Icons.favorite_border_rounded,
              size: 18,
              color: isFavorite ? const Color(0xFFEF4444) : Colors.white,
            ),
          ),
        ),
      ),
    );
  }
}

class _ContextualActionButton extends StatelessWidget {
  final ListingCardActionType actionType;
  final int badgeCount;
  final bool isCompleted;
  final VoidCallback? onTap;

  const _ContextualActionButton({
    required this.actionType,
    required this.badgeCount,
    required this.isCompleted,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isCommerce = actionType == ListingCardActionType.addToCart ||
        actionType == ListingCardActionType.addToRfq;

    final Color bgColor = isCommerce
        ? DealOneListingCard.amberAccent
        : DealOneListingCard.infoBlue.withValues(alpha: 0.18);
    final Color borderColor = isCommerce
        ? DealOneListingCard.amberAccent
        : DealOneListingCard.infoBlue.withValues(alpha: 0.38);
    final Color iconColor = isCommerce
        ? const Color(0xFF111827)
        : const Color(0xFF60A5FA);

    final IconData icon = switch (actionType) {
      ListingCardActionType.addToCart || ListingCardActionType.addToRfq =>
        isCompleted ? Icons.check_rounded : Icons.add_rounded,
      ListingCardActionType.chat => Icons.chat_bubble_outline_rounded,
      ListingCardActionType.call => Icons.phone_in_talk_outlined,
    };

    return Stack(
      clipBehavior: Clip.none,
      children: [
        Material(
          color: bgColor,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
            side: BorderSide(color: borderColor, width: 1),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () {
              HapticFeedback.lightImpact();
              onTap?.call();
            },
            borderRadius: BorderRadius.circular(10),
            child: SizedBox(
              width: 34,
              height: 34,
              child: Icon(icon, size: 18, color: iconColor),
            ),
          ),
        ),
        if (isCommerce && badgeCount > 0)
          PositionedDirectional(
            top: -5,
            end: -5,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 4.5, vertical: 1),
              decoration: BoxDecoration(
                color: const Color(0xFF111827),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: DealOneListingCard.amberAccent,
                  width: 1,
                ),
              ),
              child: Text(
                badgeCount > 99 ? '99+' : '$badgeCount',
                style: const TextStyle(
                  color: DealOneListingCard.amberAccent,
                  fontSize: 9.5,
                  fontWeight: FontWeight.w800,
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
            ),
          ),
      ],
    );
  }
}
