import 'package:market_space/features/listings/domain/entities/listing_entity.dart';

enum RealEstateScenario { sale, rent, project }

/// Explicit domain classifier for Real Estate listings.
/// Centralizes sale / rent / developer-project routing instead of
/// ad-hoc string checks inside UI widgets.
class RealEstateListingClassifier {
  RealEstateListingClassifier._();

  static RealEstateScenario classify({
    required String listingKind,
    required String categorySlug,
    Map<String, dynamic> attributes = const {},
  }) {
    final kind = listingKind.trim().toLowerCase();
    final slug = categorySlug.trim().toLowerCase();

    if (kind == 'rent' || slug == 'rent' || slug.endsWith('-rent') || slug.endsWith('_rent')) {
      return RealEstateScenario.rent;
    }

    final hasProjectAttr =
        (attributes['project_id']?.toString().trim().isNotEmpty ?? false) ||
        (attributes['projectId']?.toString().trim().isNotEmpty ?? false);
    if (kind == 'project' ||
        kind == 'developer_project' ||
        slug == 'projects' ||
        slug == 'project' ||
        slug.endsWith('-projects') ||
        hasProjectAttr) {
      return RealEstateScenario.project;
    }

    return RealEstateScenario.sale;
  }

  static RealEstateScenario classifyListing(ListingItem item) {
    return classify(
      listingKind: item.listingKind,
      categorySlug: item.categorySlug,
      attributes: item.attributes,
    );
  }
}
