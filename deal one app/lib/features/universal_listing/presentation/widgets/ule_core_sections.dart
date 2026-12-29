import 'package:material_ui/material_ui.dart';
import 'package:market_space/features/universal_listing/domain/entities/universal_listing_details.dart';
import 'package:market_space/shared/widgets/app_network_image.dart';

class UleHeaderSection extends StatelessWidget {
  final UniversalListingDetails details;

  const UleHeaderSection({super.key, required this.details});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final sectionName = isArabic ? details.section.nameAr : details.section.nameEn;
    final categoryName = isArabic ? details.category.nameAr : details.category.nameEn;
    final locationLabel = details.location.formattedLabel;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 6,
          children: [
            if (sectionName.isNotEmpty)
              Chip(
                label: Text(sectionName),
                visualDensity: VisualDensity.compact,
              ),
            if (categoryName.isNotEmpty && categoryName != sectionName)
              Chip(
                label: Text(categoryName),
                visualDensity: VisualDensity.compact,
              ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          details.basicInfo.title,
          style: theme.textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        if (locationLabel.isNotEmpty) ...[
          const SizedBox(height: 6),
          Row(
            children: [
              Icon(
                Icons.location_on_outlined,
                size: 16,
                color: theme.colorScheme.onSurfaceVariant,
              ),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  locationLabel,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }
}

class UlePricingCard extends StatelessWidget {
  final UlePricingInfo pricing;

  const UlePricingCard({super.key, required this.pricing});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isArabic = Directionality.of(context) == TextDirection.rtl;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.4),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: theme.colorScheme.outlineVariant.withValues(alpha: 0.4),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${pricing.amount.toStringAsFixed(0)} ${pricing.currency}',
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  children: [
                    if (pricing.negotiable)
                      _Badge(label: isArabic ? 'قابل للتفاوض' : 'Negotiable'),
                    if (pricing.installmentAvailable)
                      _Badge(label: isArabic ? 'متاح بالتقسيط' : 'Installments'),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class UleAvailabilityCard extends StatelessWidget {
  final UleAvailabilityInfo availability;

  const UleAvailabilityCard({super.key, required this.availability});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final isAvailable = availability.status.toLowerCase() == 'available';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.3),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(
            isAvailable ? Icons.check_circle_outline : Icons.info_outline,
            size: 18,
            color: isAvailable ? Colors.greenAccent : theme.colorScheme.error,
          ),
          const SizedBox(width: 8),
          Text(
            isAvailable
                ? (isArabic ? 'متاح حالياً' : 'Available')
                : availability.status,
            style: theme.textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
          const Spacer(),
          if (availability.availableQuantity != null)
            Text(
              isArabic
                  ? 'الكمية المتاحة: ${availability.availableQuantity}'
                  : 'Stock: ${availability.availableQuantity}',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
        ],
      ),
    );
  }
}

class UleSellerSummaryCard extends StatelessWidget {
  final UleSellerSummary seller;

  const UleSellerSummaryCard({super.key, required this.seller});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isArabic = Directionality.of(context) == TextDirection.rtl;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.35),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: theme.colorScheme.outlineVariant.withValues(alpha: 0.4),
        ),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 22,
            backgroundImage: seller.avatarUrl != null && seller.avatarUrl!.isNotEmpty
                ? NetworkImage(seller.avatarUrl!)
                : null,
            child: seller.avatarUrl == null || seller.avatarUrl!.isEmpty
                ? const Icon(Icons.storefront_outlined)
                : null,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        seller.displayName.isNotEmpty
                            ? seller.displayName
                            : (isArabic ? 'بائع موثق' : 'Seller'),
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (seller.isVerified) ...[
                      const SizedBox(width: 6),
                      const Icon(Icons.verified, size: 16, color: Colors.lightBlueAccent),
                    ],
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  seller.accountType,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class UleDeliveryCard extends StatelessWidget {
  final UleDeliveryInfo delivery;

  const UleDeliveryCard({super.key, required this.delivery});

  @override
  Widget build(BuildContext context) {
    if (!delivery.supported) return const SizedBox.shrink();
    final theme = Theme.of(context);
    final isArabic = Directionality.of(context) == TextDirection.rtl;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.3),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            isArabic ? 'التوصيل والتسليم' : 'Delivery & Fulfillment',
            style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              const Icon(Icons.local_shipping_outlined, size: 18),
              const SizedBox(width: 8),
              Text(
                delivery.deliveryAvailable
                    ? (isArabic ? 'التوصيل متاح' : 'Delivery available')
                    : (isArabic ? 'استلام من المتجر فقط' : 'Pickup only'),
              ),
            ],
          ),
          if (delivery.installationAvailable) ...[
            const SizedBox(height: 6),
            Row(
              children: [
                const Icon(Icons.build_outlined, size: 18),
                const SizedBox(width: 8),
                Text(isArabic ? 'خدمة التركيب متاحة' : 'Installation available'),
              ],
            ),
          ],
          if (delivery.returnPolicy != null && delivery.returnPolicy!.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              delivery.returnPolicy!,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class UleReviewsSummaryCard extends StatelessWidget {
  final UleReviewsSummary reviews;

  const UleReviewsSummaryCard({super.key, required this.reviews});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isArabic = Directionality.of(context) == TextDirection.rtl;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.3),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          const Icon(Icons.star_rounded, color: Colors.amber, size: 24),
          const SizedBox(width: 8),
          Text(
            reviews.averageRating.toStringAsFixed(1),
            style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(width: 8),
          Text(
            isArabic
                ? '(${reviews.totalCount} تقييم)'
                : '(${reviews.totalCount} reviews)',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class UleRelatedListingsSection extends StatelessWidget {
  final List<UleRelatedListingItem> items;
  final void Function(String listingId)? onTapListing;

  const UleRelatedListingsSection({
    super.key,
    required this.items,
    this.onTapListing,
  });

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const SizedBox.shrink();
    final theme = Theme.of(context);
    final isArabic = Directionality.of(context) == TextDirection.rtl;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          isArabic ? 'عناصر مشابهة' : 'Related Listings',
          style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 190,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: items.length,
            separatorBuilder: (_, _) => const SizedBox(width: 12),
            itemBuilder: (context, index) {
              final item = items[index];
              return GestureDetector(
                onTap: () => onTapListing?.call(item.id),
                child: Container(
                  width: 155,
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surfaceContainerHighest
                        .withValues(alpha: 0.35),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(
                        height: 105,
                        width: double.infinity,
                        child: item.thumbnailUrl != null
                            ? AppNetworkImage(
                                imageUrl: item.thumbnailUrl!,
                                fit: BoxFit.cover,
                              )
                            : const Center(child: Icon(Icons.image_outlined)),
                      ),
                      Padding(
                        padding: const EdgeInsets.all(8),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              item.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.bodySmall?.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${item.price.toStringAsFixed(0)} ${item.currency}',
                              style: theme.textTheme.labelMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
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
}

/// Strictly renders Backend-evaluated actions. Never invents permissions or fake buttons.
class UleStickyActionBar extends StatelessWidget {
  final List<UleEvaluatedAction> actions;
  final void Function(UleEvaluatedAction action)? onActionSelected;

  const UleStickyActionBar({
    super.key,
    required this.actions,
    this.onActionSelected,
  });

  @override
  Widget build(BuildContext context) {
    final enabledActions = actions.where((a) => a.enabled && a.allowed).toList();
    if (enabledActions.isEmpty) return const SizedBox.shrink();

    final theme = Theme.of(context);
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final primary = enabledActions.first;
    final secondary = enabledActions.length > 1 ? enabledActions[1] : null;

    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: theme.colorScheme.surface,
          border: Border(
            top: BorderSide(
              color: theme.colorScheme.outlineVariant.withValues(alpha: 0.4),
            ),
          ),
        ),
        child: Row(
          children: [
            Expanded(
              child: FilledButton(
                onPressed: onActionSelected != null
                    ? () => onActionSelected!(primary)
                    : null,
                child: Text(isArabic ? primary.labelAr : primary.labelEn),
              ),
            ),
            if (secondary != null) ...[
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton(
                  onPressed: onActionSelected != null
                      ? () => onActionSelected!(secondary)
                      : null,
                  child: Text(isArabic ? secondary.labelAr : secondary.labelEn),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  final String label;
  const _Badge({required this.label});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: theme.colorScheme.primaryContainer.withValues(alpha: 0.4),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label,
        style: theme.textTheme.labelSmall?.copyWith(fontWeight: FontWeight.w600),
      ),
    );
  }
}
