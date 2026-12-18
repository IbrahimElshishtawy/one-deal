import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:market_space/core/marketplace/section_home_controller.dart';
import 'package:market_space/core/marketplace/section_home_models.dart';
import 'package:market_space/features/listings/domain/entities/listing_entity.dart';
import 'package:market_space/features/real_estate/domain/models/real_estate_explore_models.dart';
import 'package:market_space/features/real_estate/presentation/pages/real_estate_home_page.dart';

/// Selected Quick Filter on Explore Tab C (Hot Deals).
final realEstateHotDealFilterProvider = StateProvider<HotDealFilter>(
  (ref) => HotDealFilter.all,
);

/// Optional developer account filter on Explore Tab B (Projects & Developers).
final realEstateSelectedDeveloperIdProvider = StateProvider<String?>(
  (ref) => null,
);

/// Approved / verified real estate companies & developers from live backend feed.
final realEstateApprovedDevelopersProvider =
    Provider<List<SectionProviderItem>>((ref) {
      final state = ref.watch(
        sectionHomeControllerProvider(RealEstateHomePage.sectionSlug),
      );
      final providers = state.feed?.providers ?? const <SectionProviderItem>[];
      return providers
          .where((p) => p.isVerified)
          .toList(growable: false);
    });

/// Deduplicated pool of all live real estate listings already loaded by the
/// Real Estate section controller (zero extra redundant API requests).
final realEstateAllKnownListingsProvider = Provider<List<ListingItem>>((ref) {
  final state = ref.watch(
    sectionHomeControllerProvider(RealEstateHomePage.sectionSlug),
  );
  final seen = <String>{};
  final merged = <ListingItem>[];

  void addAll(List<ListingItem> items) {
    for (final item in items) {
      if (seen.add(item.id)) {
        merged.add(item);
      }
    }
  }

  addAll(state.listings);
  final feed = state.feed;
  if (feed != null) {
    addAll(feed.featured);
    addAll(feed.latest);
    addAll(feed.recommended);
  }
  return merged;
});

/// Real computed Area Price Guide (average price/m² per area & property type).
final realEstateAreaPriceGuideProvider =
    Provider.family<List<AreaPriceGuideEntry>, bool>((ref, isArabic) {
      final listings = ref.watch(realEstateAllKnownListingsProvider);
      return computeAreaPriceGuide(listings, isArabic: isArabic);
    });

/// Real estate projects extracted from verified developer/project listings.
final realEstateProjectsProvider =
    Provider.family<List<RealEstateProjectCardModel>, bool>((ref, isArabic) {
      final listings = ref.watch(realEstateAllKnownListingsProvider);
      final approvedDevs = ref.watch(realEstateApprovedDevelopersProvider);
      final selectedDevId = ref.watch(realEstateSelectedDeveloperIdProvider);
      final allProjects = extractProjectsFromListings(
        listings,
        approvedDevs,
        isArabic: isArabic,
      );
      if (selectedDevId == null || selectedDevId.isEmpty) {
        return allProjects;
      }
      return allProjects
          .where((p) => p.developerAccountId == selectedDevId)
          .toList(growable: false);
    });

/// Real estate Hot Deals computed with strict data integrity.
final realEstateHotDealsProvider = Provider<List<HotDealItem>>((ref) {
  final listings = ref.watch(realEstateAllKnownListingsProvider);
  final priceGuide = ref.watch(realEstateAreaPriceGuideProvider(true));
  return computeHotDeals(listings, priceGuide);
});
