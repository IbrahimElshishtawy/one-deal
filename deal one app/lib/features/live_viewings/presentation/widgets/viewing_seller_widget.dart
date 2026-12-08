import 'package:material_ui/material_ui.dart';
import 'package:market_space/core/design_system/deal_one_design_tokens.dart';
import 'package:market_space/features/live_viewings/domain/models/property_viewing_models.dart';

class ViewingSellerWidget extends StatelessWidget {
  final ViewingSellerSummary seller;
  final bool isArabic;
  final VoidCallback? onContactPressed;

  const ViewingSellerWidget({
    super.key,
    required this.seller,
    required this.isArabic,
    this.onContactPressed,
  });

  @override
  Widget build(BuildContext context) {
    final initial =
        seller.name.trim().isNotEmpty ? seller.name.trim()[0].toUpperCase() : 'D';
    return Row(
      children: [
        CircleAvatar(
          radius: 18,
          backgroundColor: DealOneTokens.softTileBgOf(context),
          backgroundImage:
              seller.avatarUrl != null && seller.avatarUrl!.isNotEmpty
                  ? NetworkImage(seller.avatarUrl!)
                  : null,
          child: seller.avatarUrl == null || seller.avatarUrl!.isEmpty
              ? Text(
                  initial,
                  style: TextStyle(
                    color: DealOneTokens.primaryAccentOf(context),
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                  ),
                )
              : null,
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Flexible(
                    child: Text(
                      seller.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: DealOneTokens.textPrimaryOf(context),
                      ),
                    ),
                  ),
                  if (seller.isVerified) ...[
                    const SizedBox(width: 4),
                    const Icon(
                      Icons.verified_rounded,
                      size: 15,
                      color: DealOneTokens.successGreen,
                    ),
                  ],
                ],
              ),
              Text(
                seller.isVerified
                    ? (isArabic ? 'بائع موثق' : 'Verified Seller')
                    : (isArabic ? 'معلن عقاري' : 'Property Host'),
                style: TextStyle(
                  fontSize: 11.5,
                  color: DealOneTokens.textSecondaryOf(context),
                ),
              ),
            ],
          ),
        ),
        if (onContactPressed != null)
          OutlinedButton.icon(
            onPressed: onContactPressed,
            icon: const Icon(Icons.chat_bubble_outline_rounded, size: 16),
            label: Text(isArabic ? 'تواصل' : 'Contact'),
            style: OutlinedButton.styleFrom(
              foregroundColor: DealOneTokens.primaryAccentOf(context),
              side: BorderSide(color: DealOneTokens.cardBorderOf(context)),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              textStyle: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
      ],
    );
  }
}
