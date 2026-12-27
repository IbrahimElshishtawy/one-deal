import 'package:material_ui/material_ui.dart';
import 'package:market_space/core/widgets/cards/deal_one_listing_card.dart';
import 'package:market_space/core/widgets/cards/deal_one_listing_grid_delegate.dart';
import 'package:market_space/core/widgets/cards/models/listing_card_view_data.dart';
import 'package:market_space/features/seller_profile/domain/entities/seller_profile.dart';

/// Tab 1: Seller Listings Grid with Section Filter Pills + Shared `DealOneListingCard`.
class SellerListingsTabView extends StatelessWidget {
  final List<SellerSectionChip> sections;
  final String activeSectionSlug;
  final List<ListingCardViewData> listings;
  final bool isLoading;
  final ValueChanged<String> onSectionSelected;
  final ValueChanged<ListingCardViewData> onListingTap;
  final VoidCallback onLoadMore;

  const SellerListingsTabView({
    super.key,
    required this.sections,
    required this.activeSectionSlug,
    required this.listings,
    required this.isLoading,
    required this.onSectionSelected,
    required this.onListingTap,
    required this.onLoadMore,
  });

  static const Color _amber = Color(0xFFF59E0B);

  @override
  Widget build(BuildContext context) {
    return NotificationListener<ScrollNotification>(
      onNotification: (n) {
        if (n.metrics.pixels >= n.metrics.maxScrollExtent - 240) {
          onLoadMore();
        }
        return false;
      },
      child: CustomScrollView(
        slivers: [
          // Section Filter Pills
          SliverToBoxAdapter(
            child: SizedBox(
              height: 54,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
                itemCount: sections.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (context, index) {
                  final s = sections[index];
                  final selected = s.slug == activeSectionSlug;
                  return GestureDetector(
                    onTap: () => onSectionSelected(s.slug),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 7,
                      ),
                      decoration: BoxDecoration(
                        color: selected ? _amber : const Color(0xFF1A1D21),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: selected ? _amber : const Color(0xFF2A2F36),
                        ),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        s.labelAr,
                        style: TextStyle(
                          color: selected
                              ? const Color(0xFF111827)
                              : Colors.white,
                          fontSize: 13,
                          fontWeight: selected
                              ? FontWeight.w800
                              : FontWeight.w600,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),

          if (isLoading && listings.isEmpty)
            const SliverFillRemaining(
              hasScrollBody: false,
              child: Center(
                child: CircularProgressIndicator(color: _amber),
              ),
            )
          else if (listings.isEmpty)
            const SliverFillRemaining(
              hasScrollBody: false,
              child: Center(
                child: Padding(
                  padding: EdgeInsets.all(24),
                  child: Text(
                    'لا توجد إعلانات في هذا القسم حالياً',
                    style: TextStyle(color: Color(0xFF94A3B8), fontSize: 14),
                  ),
                ),
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
              sliver: SliverGrid(
                gridDelegate: dealOneListingGridDelegate(context),
                delegate: SliverChildBuilderDelegate(
                  (context, index) {
                    final item = listings[index];
                    return DealOneListingCard(
                      data: item,
                      onTap: () => onListingTap(item),
                      onActionTap: () => onListingTap(item),
                    );
                  },
                  childCount: listings.length,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Tab 2: Paginated Seller Reviews.
class SellerReviewsTabView extends StatelessWidget {
  final SellerProfile profile;
  final List<SellerReview> reviews;
  final bool isLoading;

  const SellerReviewsTabView({
    super.key,
    required this.profile,
    required this.reviews,
    required this.isLoading,
  });

  @override
  Widget build(BuildContext context) {
    if (isLoading && reviews.isEmpty) {
      return const Center(
        child: CircularProgressIndicator(color: Color(0xFFF59E0B)),
      );
    }
    if (reviews.isEmpty) {
      return const Center(
        child: Text(
          'لا توجد تقييمات بعد',
          style: TextStyle(color: Color(0xFF94A3B8), fontSize: 14),
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: reviews.length + 1,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        if (index == 0) {
          return Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFF1A1D21),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFF2A2F36)),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.star_rounded,
                  color: Color(0xFFF59E0B),
                  size: 32,
                ),
                const SizedBox(width: 10),
                Text(
                  profile.rating.toStringAsFixed(1),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  'بناءً على ${profile.reviewsCount} تقييم',
                  style: const TextStyle(
                    color: Color(0xFF94A3B8),
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          );
        }

        final r = reviews[index - 1];
        return Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: const Color(0xFF1A1D21),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFF2A2F36)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    radius: 18,
                    backgroundColor: const Color(0xFF252A34),
                    child: Text(
                      r.reviewerName.isNotEmpty
                          ? r.reviewerName.characters.first
                          : 'ع',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          r.reviewerName,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                            fontSize: 13.5,
                          ),
                        ),
                        Text(
                          r.createdAtLabel,
                          style: const TextStyle(
                            color: Color(0xFF94A3B8),
                            fontSize: 11.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.star_rounded,
                        color: Color(0xFFF59E0B),
                        size: 16,
                      ),
                      const SizedBox(width: 3),
                      Text(
                        r.rating.toStringAsFixed(1),
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              if (r.comment.isNotEmpty) ...[
                const SizedBox(height: 10),
                Text(
                  r.comment,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.9),
                    fontSize: 13.5,
                    height: 1.4,
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

/// Tab 3: About Storefront.
class SellerAboutTabView extends StatelessWidget {
  final SellerProfile profile;
  final VoidCallback onOpenMapsTap;

  const SellerAboutTabView({
    super.key,
    required this.profile,
    required this.onOpenMapsTap,
  });

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _infoCard(
          title: 'نبذة عن المتجر',
          child: Text(
            profile.bio.isNotEmpty
                ? profile.bio
                : 'شريك معتمد في منصة Deal One يقدم أفضل العروض والخدمات بضمان الجودة وسرعة الاستجابة.',
            style: const TextStyle(
              color: Color(0xFFCBD5E1),
              fontSize: 13.5,
              height: 1.5,
            ),
          ),
        ),
        const SizedBox(height: 12),
        _infoCard(
          title: 'ساعات العمل والعضوية',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.access_time_rounded,
                    color: Color(0xFFF59E0B),
                    size: 18,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      profile.workingHours,
                      style: const TextStyle(color: Colors.white, fontSize: 13),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  const Icon(
                    Icons.verified_user_outlined,
                    color: Color(0xFF3B82F6),
                    size: 18,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    profile.memberSinceLabel,
                    style: const TextStyle(
                      color: Color(0xFF94A3B8),
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        _infoCard(
          title: 'موقع الفرع',
          child: Row(
            children: [
              const Icon(
                Icons.location_on_rounded,
                color: Color(0xFFF59E0B),
                size: 20,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  profile.locationText,
                  style: const TextStyle(color: Colors.white, fontSize: 13.5),
                ),
              ),
              const SizedBox(width: 8),
              TextButton(
                onPressed: onOpenMapsTap,
                child: const Text(
                  'فتح في الخرائط',
                  style: TextStyle(
                    color: Color(0xFFF59E0B),
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _infoCard({required String title, required Widget child}) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF1A1D21),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFF2A2F36)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 14.5,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 10),
          child,
        ],
      ),
    );
  }
}
