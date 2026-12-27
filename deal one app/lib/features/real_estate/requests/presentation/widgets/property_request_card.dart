import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:market_space/features/real_estate/requests/domain/entities/property_request.dart';
import 'package:market_space/shared/widgets/app_network_image.dart';

/// Module 3: Property Request Card supporting both:
/// - Variant A: Listing-Linked Request (Installment / Purchase Offer)
/// - Variant B: Custom Property Search Request (`طلب بحث خاص`)
class PropertyRequestCard extends StatelessWidget {
  final PropertyRequest request;
  final VoidCallback onDetailsTap;
  final VoidCallback onChatTap;
  final VoidCallback onBrowseOffersTap;
  final VoidCallback onEditRequestTap;

  const PropertyRequestCard({
    super.key,
    required this.request,
    required this.onDetailsTap,
    required this.onChatTap,
    required this.onBrowseOffersTap,
    required this.onEditRequestTap,
  });

  static const Color _surface = Color(0xFF1A1D21);
  static const Color _border = Color(0xFF2A2F36);
  static const Color _amber = Color(0xFFF59E0B);

  Color _statusColor(PropertyRequestStatus status) {
    switch (status) {
      case PropertyRequestStatus.offerReceived:
        return const Color(0xFF22C55E);
      case PropertyRequestStatus.matchedOffers:
        return _amber;
      case PropertyRequestStatus.underReview:
        return const Color(0xFF3B82F6);
      case PropertyRequestStatus.completed:
        return const Color(0xFF10B981);
      case PropertyRequestStatus.cancelled:
        return const Color(0xFFEF4444);
    }
  }

  String _statusLabel(PropertyRequest req) {
    if (req.isCustomSearch && req.matchedOffersCount > 0) {
      return '${req.matchedOffersCount} عروض مطابقة';
    }
    return req.status.labelAr;
  }

  String _formatPrice(double price, String currency) {
    final formatted = NumberFormat('#,##0', 'en_US').format(price.round());
    final unit = currency.toUpperCase() == 'EGP' ? 'ج.م' : currency;
    return '$formatted $unit';
  }

  @override
  Widget build(BuildContext context) {
    final statusColor = _statusColor(request.status);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _border, width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top Row: Status pill + relative timestamp
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: statusColor.withValues(alpha: 0.35),
                    width: 1,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 7,
                      height: 7,
                      decoration: BoxDecoration(
                        color: statusColor,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      _statusLabel(request),
                      style: TextStyle(
                        color: statusColor,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              const Spacer(),
              Text(
                request.createdAtLabel,
                style: const TextStyle(
                  color: Color(0xFF94A3B8),
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),

          if (request.isCustomSearch)
            _buildCustomSearchBody()
          else
            _buildListingLinkedBody(),
        ],
      ),
    );
  }

  Widget _buildListingLinkedBody() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: request.thumbnailUrl != null &&
                      request.thumbnailUrl!.isNotEmpty
                  ? AppNetworkImage(
                      imageUrl: request.thumbnailUrl!,
                      width: 82,
                      height: 76,
                      fit: BoxFit.cover,
                    )
                  : Container(
                      width: 82,
                      height: 76,
                      color: const Color(0xFF252A34),
                      child: const Icon(
                        Icons.home_work_rounded,
                        color: Colors.white54,
                        size: 28,
                      ),
                    ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    request.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 14.5,
                      fontWeight: FontWeight.w700,
                      height: 1.3,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    request.subtitleSummary,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Color(0xFF94A3B8),
                      fontSize: 12,
                    ),
                  ),
                  if (request.price != null) ...[
                    const SizedBox(height: 6),
                    Text(
                      _formatPrice(request.price!, request.currency),
                      style: const TextStyle(
                        color: _amber,
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),

        const SizedBox(height: 12),
        const Divider(height: 1, color: _border),
        const SizedBox(height: 10),

        // Agency Row + Type Tag
        Row(
          children: [
            Flexible(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Flexible(
                    child: Text(
                      request.agencyName ?? 'شريك عقاري معتمد',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  if (request.isAgencyVerified) ...[
                    const SizedBox(width: 5),
                    Container(
                      width: 16,
                      height: 16,
                      decoration: const BoxDecoration(
                        color: Color(0xFF3B82F6),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.check_rounded,
                        color: Colors.white,
                        size: 10,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const Spacer(),
            _typeTag(request.type.labelAr),
          ],
        ),

        const SizedBox(height: 12),

        // Action Row: "عرض التفاصيل ←" + "محادثة"
        Row(
          children: [
            Expanded(
              child: _RequestActionButton(
                label: 'عرض التفاصيل',
                trailingIcon: Icons.arrow_forward_rounded,
                backgroundColor: _amber,
                foregroundColor: const Color(0xFF111827),
                onTap: onDetailsTap,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _RequestActionButton(
                label: 'محادثة',
                leadingIcon: Icons.chat_bubble_outline_rounded,
                backgroundColor: const Color(0xFF1E293B),
                foregroundColor: const Color(0xFF60A5FA),
                borderColor: const Color(0xFF334155),
                onTap: onChatTap,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildCustomSearchBody() {
    final offersLabel = request.matchedOffersCount > 0
        ? 'تصفح العروض (${request.matchedOffersCount})'
        : 'تصفح العروض';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.06),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
              ),
              child: const Icon(
                Icons.manage_search_rounded,
                color: Color(0xFFCBD5E1),
                size: 26,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    request.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 14.5,
                      fontWeight: FontWeight.w700,
                      height: 1.3,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    request.subtitleSummary,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Color(0xFF94A3B8),
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(height: 8),
                  _typeTag(request.type.labelAr),
                ],
              ),
            ),
          ],
        ),

        const SizedBox(height: 14),

        // Action Row: "تصفح العروض (X)" + "تعديل الطلب"
        Row(
          children: [
            Expanded(
              child: _RequestActionButton(
                label: offersLabel,
                backgroundColor: _amber,
                foregroundColor: const Color(0xFF111827),
                onTap: onBrowseOffersTap,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _RequestActionButton(
                label: 'تعديل الطلب',
                backgroundColor: Colors.transparent,
                foregroundColor: Colors.white,
                borderColor: _border,
                onTap: onEditRequestTap,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _typeTag(String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: Color(0xFFCBD5E1),
          fontSize: 11.5,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _RequestActionButton extends StatelessWidget {
  final String label;
  final IconData? leadingIcon;
  final IconData? trailingIcon;
  final Color backgroundColor;
  final Color foregroundColor;
  final Color? borderColor;
  final VoidCallback onTap;

  const _RequestActionButton({
    required this.label,
    required this.backgroundColor,
    required this.foregroundColor,
    required this.onTap,
    this.leadingIcon,
    this.trailingIcon,
    this.borderColor,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: backgroundColor,
      borderRadius: BorderRadius.circular(11),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(11),
        child: Container(
          height: 38,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(11),
            border: borderColor != null
                ? Border.all(color: borderColor!, width: 1)
                : null,
          ),
          alignment: Alignment.center,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (leadingIcon != null) ...[
                  Icon(leadingIcon, size: 15, color: foregroundColor),
                  const SizedBox(width: 5),
                ],
                Text(
                  label,
                  style: TextStyle(
                    color: foregroundColor,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (trailingIcon != null) ...[
                  const SizedBox(width: 5),
                  Icon(trailingIcon, size: 15, color: foregroundColor),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
