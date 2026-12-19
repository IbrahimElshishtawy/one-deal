import 'package:flutter_test/flutter_test.dart';
import 'package:market_space/features/real_estate/domain/mappers/real_estate_listing_classifier.dart';

void main() {
  group('RealEstateListingClassifier', () {
    test('classifies sale listings including land and commercial', () {
      expect(
        RealEstateListingClassifier.classify(
          listingKind: 'sale',
          categorySlug: 'apartments',
        ),
        RealEstateScenario.sale,
      );
      expect(
        RealEstateListingClassifier.classify(
          listingKind: 'sale',
          categorySlug: 'land',
        ),
        RealEstateScenario.sale,
      );
      expect(
        RealEstateListingClassifier.classify(
          listingKind: 'sale',
          categorySlug: 'commercial',
        ),
        RealEstateScenario.sale,
      );
    });

    test('classifies rental listings explicitly', () {
      expect(
        RealEstateListingClassifier.classify(
          listingKind: 'rent',
          categorySlug: 'apartments',
        ),
        RealEstateScenario.rent,
      );
      expect(
        RealEstateListingClassifier.classify(
          listingKind: '',
          categorySlug: 'real-estate-rent',
        ),
        RealEstateScenario.rent,
      );
    });

    test('classifies developer projects and project units via structured data', () {
      expect(
        RealEstateListingClassifier.classify(
          listingKind: 'project',
          categorySlug: 'compounds',
        ),
        RealEstateScenario.project,
      );
      expect(
        RealEstateListingClassifier.classify(
          listingKind: 'sale',
          categorySlug: 'apartments',
          attributes: {'project_id': 'proj-123'},
        ),
        RealEstateScenario.project,
      );
      // Random text containing "project" in unrelated slug does NOT misclassify
      expect(
        RealEstateListingClassifier.classify(
          listingKind: 'sale',
          categorySlug: 'my-project-office',
        ),
        RealEstateScenario.sale,
      );
    });
  });
}
