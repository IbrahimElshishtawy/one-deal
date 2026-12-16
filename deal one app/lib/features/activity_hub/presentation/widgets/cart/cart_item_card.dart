import 'package:material_ui/material_ui.dart';

import 'package:market_space/app/app_localization.dart';
import 'package:market_space/features/activity_hub/domain/entities/activity_hub_tab.dart';
import 'package:market_space/features/activity_hub/domain/entities/cart_item_entity.dart';
import 'package:market_space/features/activity_hub/presentation/theme/activity_hub_theme.dart';
import 'package:market_space/features/activity_hub/presentation/utils/activity_hub_l10n.dart';
import 'package:market_space/features/activity_hub/presentation/widgets/cart/cart_item_image.dart';
import 'package:market_space/features/activity_hub/presentation/widgets/cart/cart_quantity_selector.dart';

class CartItemCard extends StatelessWidget {
  final CartItemEntity item;
  final VoidCallback onTap;
  final VoidCallback onIncrement;
  final VoidCallback onDecrement;
  final VoidCallback onRemove;
  final VoidCallback onSaveForLater;
  final VoidCallback? onChatTap;
  final bool isMutating;

  const CartItemCard({
    super.key,
    required this.item,
    required this.onTap,
    required this.onIncrement,
    required this.onDecrement,
    required this.onRemove,
    required this.onSaveForLater,
    this.onChatTap,
    this.isMutating = false,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalization.of(context);
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final primaryText = ActivityHubTheme.textPrimaryOf(context);
    final secondaryText = ActivityHubTheme.textSecondaryOf(context);
    final borderColor = ActivityHubTheme.borderOf(context);
    final shortRef = item.listingId.length > 8
        ? item.listingId.substring(0, 8)
        : item.listingId;
    final categoryLabel = item.sector != MarketplaceSectorCategory.all
        ? ActivityHubL10n.sectorLabel(context, item.sector)
        : item.categorySlug;

    return Material(
      color: ActivityHubTheme.cardSurfaceOf(context),
      borderRadius: BorderRadius.circular(ActivityHubTheme.cardRadius),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(ActivityHubTheme.cardRadius),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(ActivityHubTheme.cardRadius),
            border: Border.all(color: borderColor),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header: Category • #ref
              Row(
                children: [
                  Expanded(
                    child: Text(
                      categoryLabel.isNotEmpty
                          ? '$categoryLabel • #$shortRef'
                          : '#$shortRef',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: secondaryText,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    l10n.cartSellerLabel(item.sellerName),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 11.5, color: secondaryText),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              // Main content
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CartItemImage(imageUrl: item.imageUrl, size: 58),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: primaryText,
                          ),
                        ),
                        if (item.selectedSize != null ||
                            item.selectedColor != null) ...[
                          const SizedBox(height: 5),
                          Wrap(
                            spacing: 6,
                            runSpacing: 4,
                            children: [
                              if (item.selectedSize != null &&
                                  item.selectedSize!.isNotEmpty)
                                _VariantChip(
                                  label: l10n.cartSizeLabel(item.selectedSize!),
                                ),
                              if (item.selectedColor != null &&
                                  item.selectedColor!.isNotEmpty)
                                _VariantChip(
                                  label: l10n.cartColorLabel(
                                    item.selectedColor!,
                                  ),
                                ),
                            ],
                          ),
                        ],
                        const SizedBox(height: 8),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Flexible(
                              child: Text(
                                ActivityHubL10n.formatPrice(
                                  item.unitPrice,
                                  currency: item.currency,
                                  isArabic: isArabic,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w800,
                                  color: ActivityHubTheme.accent,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            CartQuantitySelector(
                              quantity: item.quantity,
                              isDisabled: isMutating,
                              onIncrement: onIncrement,
                              onDecrement: onDecrement,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Divider(height: 1, color: borderColor),
              const SizedBox(height: 6),
              // Footer actions
              Row(
                children: [
                  Expanded(
                    child: Wrap(
                      spacing: 4,
                      runSpacing: 2,
                      children: [
                        TextButton.icon(
                          onPressed: isMutating ? null : onSaveForLater,
                          style: TextButton.styleFrom(
                            foregroundColor: secondaryText,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            minimumSize: const Size(0, 32),
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                          icon: const Icon(
                            Icons.bookmark_border_rounded,
                            size: 16,
                          ),
                          label: Text(
                            l10n.cartSaveForLater,
                            style: const TextStyle(fontSize: 12),
                          ),
                        ),
                        if (onChatTap != null)
                          TextButton.icon(
                            onPressed: isMutating ? null : onChatTap,
                            style: TextButton.styleFrom(
                              foregroundColor: primaryText,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              minimumSize: const Size(0, 32),
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                            icon: const Icon(
                              Icons.chat_bubble_outline_rounded,
                              size: 15,
                            ),
                            label: Text(
                              ActivityHubL10n.chatActionLabel(context),
                              style: const TextStyle(fontSize: 12),
                            ),
                          ),
                      ],
                    ),
                  ),
                  TextButton.icon(
                    onPressed: isMutating ? null : onRemove,
                    style: TextButton.styleFrom(
                      foregroundColor: ActivityHubTheme.errorOf(context),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      minimumSize: const Size(0, 32),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    icon: const Icon(Icons.delete_outline_rounded, size: 16),
                    label: Text(
                      l10n.cartRemoveItem,
                      style: const TextStyle(fontSize: 12),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _VariantChip extends StatelessWidget {
  final String label;

  const _VariantChip({required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: ActivityHubTheme.inputSurfaceOf(context),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: ActivityHubTheme.borderOf(context)),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w500,
          color: ActivityHubTheme.textSecondaryOf(context),
        ),
      ),
    );
  }
}
