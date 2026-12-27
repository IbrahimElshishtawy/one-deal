import 'dart:ui' show ImageFilter;

import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:market_space/features/video_tours/domain/entities/video_tour_reel.dart';
import 'package:market_space/shared/widgets/app_network_image.dart';

/// Module 3: Right-Aligned RTL Bottom Info & Floating Linked Listing Card.
///
/// Includes:
/// - Dark-glass pill badge: `📹 جولة فيديو معتمدة`.
/// - Verified creator handle (`@ابراهيم_للتجارة ✓`) + subtitle (`شركة معتمدة • منذ ٢ ساعة`).
/// - Expandable 2–3 line caption.
/// - Floating Linked Listing Card (`#1A1D21` dark-glass, 1px border, radius 16)
///   with thumbnail, title, specs, bold Amber price, and vertical-aware Amber CTA.
class ReelBottomInfoAndListingCard extends StatefulWidget {
  final VideoTourReel reel;
  final VoidCallback onListingCardTap;
  final VoidCallback onPrimaryCtaTap;

  const ReelBottomInfoAndListingCard({
    super.key,
    required this.reel,
    required this.onListingCardTap,
    required this.onPrimaryCtaTap,
  });

  @override
  State<ReelBottomInfoAndListingCard> createState() =>
      _ReelBottomInfoAndListingCardState();
}

class _ReelBottomInfoAndListingCardState
    extends State<ReelBottomInfoAndListingCard> {
  bool _captionExpanded = false;

  static const Color _amber = Color(0xFFF59E0B);

  String _formatPrice(double price, String currency) {
    final formatted = NumberFormat('#,##0', 'en_US').format(price.round());
    final unit = currency.toUpperCase() == 'EGP' ? 'ج.م' : currency;
    return '$formatted $unit';
  }

  @override
  Widget build(BuildContext context) {
    final reel = widget.reel;
    final listing = reel.linkedListing;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Certified Video Tour Pill
        if (reel.isCertifiedTour)
          ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.45),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: _amber.withValues(alpha: 0.45),
                    width: 1,
                  ),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.videocam_rounded, color: _amber, size: 14),
                    SizedBox(width: 5),
                    Text(
                      'جولة فيديو معتمدة',
                      style: TextStyle(
                        color: Color(0xFFFCD34D),
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

        const SizedBox(height: 8),

        // Creator handle + verified badge
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: Text(
                reel.creator.handle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  shadows: [
                    Shadow(
                      color: Colors.black87,
                      blurRadius: 6,
                      offset: Offset(0, 1),
                    ),
                  ],
                ),
              ),
            ),
            if (reel.creator.isVerified) ...[
              const SizedBox(width: 6),
              Container(
                width: 17,
                height: 17,
                decoration: const BoxDecoration(
                  color: Color(0xFF3B82F6),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.check_rounded,
                  color: Colors.white,
                  size: 11,
                ),
              ),
            ],
          ],
        ),

        const SizedBox(height: 2),

        // Subtitle: "شركة معتمدة • منذ ٢ ساعة"
        Text(
          '${reel.creator.badgeSubtitle} • ${reel.createdAtLabel}',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.78),
            fontSize: 12,
            fontWeight: FontWeight.w500,
          ),
        ),

        const SizedBox(height: 6),

        // Expandable 2–3 line caption
        GestureDetector(
          onTap: () => setState(() => _captionExpanded = !_captionExpanded),
          child: Text(
            reel.caption,
            maxLines: _captionExpanded ? 6 : 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 13.5,
              height: 1.4,
              shadows: [
                Shadow(
                  color: Colors.black87,
                  blurRadius: 6,
                  offset: Offset(0, 1),
                ),
              ],
            ),
          ),
        ),

        const SizedBox(height: 12),

        // Floating Linked Listing Card (#1A1D21 dark-glass, 1px border, radius 16)
        ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
            child: Material(
              color: const Color(0xFF1A1D21).withValues(alpha: 0.84),
              child: InkWell(
                onTap: widget.onListingCardTap,
                borderRadius: BorderRadius.circular(16),
                child: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.14),
                      width: 1,
                    ),
                  ),
                  child: Row(
                    children: [
                      // Thumbnail (Right side in RTL)
                      ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: listing.thumbnailUrl != null &&
                                listing.thumbnailUrl!.isNotEmpty
                            ? AppNetworkImage(
                                imageUrl: listing.thumbnailUrl!,
                                width: 64,
                                height: 64,
                                fit: BoxFit.cover,
                              )
                            : Container(
                                width: 64,
                                height: 64,
                                color: const Color(0xFF2A2F37),
                                child: const Icon(
                                  Icons.home_work_rounded,
                                  color: Colors.white54,
                                  size: 26,
                                ),
                              ),
                      ),
                      const SizedBox(width: 10),
                      // Title, specs, price + CTA
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              listing.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 13.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            if (listing.specsSummary.isNotEmpty) ...[
                              const SizedBox(height: 2),
                              Text(
                                listing.specsSummary,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.72),
                                  fontSize: 11.5,
                                ),
                              ),
                            ],
                            const SizedBox(height: 6),
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    _formatPrice(
                                      listing.price,
                                      listing.currency,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: _amber,
                                      fontSize: 14,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                SizedBox(
                                  height: 30,
                                  child: ElevatedButton.icon(
                                    onPressed: widget.onPrimaryCtaTap,
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: _amber,
                                      foregroundColor: const Color(0xFF111827),
                                      elevation: 0,
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                      ),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                    ),
                                    icon: const Icon(
                                      Icons.calendar_month_rounded,
                                      size: 14,
                                    ),
                                    label: Text(
                                      listing.ctaLabel(isArabic: true),
                                      style: const TextStyle(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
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
            ),
          ),
        ),
      ],
    );
  }
}
