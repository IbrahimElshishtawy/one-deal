import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:market_space/features/universal_listing/application/providers/universal_listing_providers.dart';
import 'package:market_space/features/universal_listing/domain/entities/universal_listing_details.dart';
import 'package:market_space/features/universal_listing/presentation/sections/ule_section_experience_registry.dart';
import 'package:market_space/features/universal_listing/presentation/states/ule_state_views.dart';
import 'package:market_space/features/universal_listing/presentation/widgets/ule_core_sections.dart';
import 'package:market_space/features/universal_listing/presentation/widgets/ule_dynamic_attribute_renderer.dart';
import 'package:market_space/features/universal_listing/presentation/widgets/ule_media_gallery.dart';

/// Universal Listing Details Core Orchestrator (Phase 3).
/// Renders Backend-driven sections, dynamic attributes, and evaluated actions
/// without coupling to any single vertical or duplicating Transaction Center.
class UniversalListingDetailsPage extends ConsumerWidget {
  final String listingId;
  final void Function(String relatedListingId)? onOpenRelated;
  final void Function(UleEvaluatedAction action)? onActionSelected;
  final VoidCallback? onShareTap;
  final VoidCallback? onFavoriteTap;

  const UniversalListingDetailsPage({
    super.key,
    required this.listingId,
    this.onOpenRelated,
    this.onActionSelected,
    this.onShareTap,
    this.onFavoriteTap,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncDetails = ref.watch(uleListingDetailsProvider(listingId));

    return asyncDetails.when(
      loading: () => const Scaffold(body: UleLoadingState()),
      error: (err, _) => Scaffold(
        appBar: AppBar(),
        body: UleErrorState(
          error: err,
          onRetry: () => ref.invalidate(uleListingDetailsProvider(listingId)),
        ),
      ),
      data: (details) => Scaffold(
        appBar: AppBar(
          title: Text(
            details.basicInfo.title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          actions: [
            IconButton(
              tooltip: 'مشاركة',
              icon: const Icon(Icons.share_outlined),
              onPressed: onShareTap,
            ),
            IconButton(
              tooltip: 'المفضلة',
              icon: Icon(
                details.viewerState.isFavorite
                    ? Icons.favorite_rounded
                    : Icons.favorite_border_rounded,
              ),
              onPressed: onFavoriteTap,
            ),
          ],
        ),
        body: RefreshIndicator(
          onRefresh: () async {
            ref.invalidate(uleListingDetailsProvider(listingId));
          },
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
            children: _buildOrderedSections(context, details),
          ),
        ),
        bottomNavigationBar: UleStickyActionBar(
          actions: details.actions,
          onActionSelected: onActionSelected,
        ),
      ),
    );
  }

  List<Widget> _buildOrderedSections(
    BuildContext context,
    UniversalListingDetails details,
  ) {
    final slots = details.template.sections.where((s) => s.visible).toList();
    final keys = slots.isNotEmpty
        ? slots.map((s) => s.componentKey).toList()
        : const [
            'media_gallery',
            'listing_header',
            'pricing_block',
            'availability_block',
            'basic_info',
            'dynamic_attributes',
            'delivery_fulfillment',
            'seller_card',
            'reviews_summary',
            'related_listings',
          ];

    final widgets = <Widget>[];
    for (final key in keys) {
      final w = _buildSlotWidget(context, key, details);
      if (w != null) {
        widgets.add(w);
        widgets.add(const SizedBox(height: 14));
      }
    }
    return widgets;
  }

  Widget? _buildSlotWidget(
    BuildContext context,
    String componentKey,
    UniversalListingDetails details,
  ) {
    switch (componentKey) {
      case 'media_gallery':
        return UleMediaGallery(media: details.media);
      case 'listing_header':
        return UleHeaderSection(details: details);
      case 'pricing_block':
        return UlePricingCard(pricing: details.pricing);
      case 'availability_block':
        return UleAvailabilityCard(availability: details.availability);
      case 'basic_info':
        if (details.basicInfo.description.trim().isEmpty) return null;
        return Text(
          details.basicInfo.description,
          style: Theme.of(context).textTheme.bodyMedium,
        );
      case 'dynamic_attributes':
        if (details.dynamicAttributes.isEmpty) return null;
        return UleDynamicAttributesSection(
          attributes: details.dynamicAttributes,
        );
      case 'delivery_fulfillment':
        if (!details.delivery.supported) return null;
        return UleDeliveryCard(delivery: details.delivery);
      case 'seller_card':
        return UleSellerSummaryCard(seller: details.seller);
      case 'reviews_summary':
        return UleReviewsSummaryCard(reviews: details.reviews);
      case 'related_listings':
        if (details.relatedListings.isEmpty) return null;
        return UleRelatedListingsSection(
          items: details.relatedListings,
          onTapListing: onOpenRelated,
        );
      default:
        return UleSectionExperienceRegistry.buildSectionSlot(
          componentKey,
          details,
        );
    }
  }
}
