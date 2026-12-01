import 'package:flutter_test/flutter_test.dart';
import 'package:market_space/features/activity_hub/domain/entities/activity_hub_tab.dart';

void main() {
  group('MarketplaceSectorCategory.fromCategorySlug', () {
    test('maps fashion & accessories correctly (not hijacked by "ac")', () {
      expect(
        MarketplaceSectorCategory.fromCategorySlug('fashion'),
        MarketplaceSectorCategory.fashionAccessories,
      );
      expect(
        MarketplaceSectorCategory.fromCategorySlug('accessories'),
        MarketplaceSectorCategory.fashionAccessories,
      );
      expect(
        MarketplaceSectorCategory.fromCategorySlug('jewelry-accessories'),
        MarketplaceSectorCategory.fashionAccessories,
      );
      expect(
        MarketplaceSectorCategory.fromCategorySlug('silver-rings'),
        MarketplaceSectorCategory.fashionAccessories,
      );
      expect(
        MarketplaceSectorCategory.fromCategorySlug('scarves'),
        MarketplaceSectorCategory.fashionAccessories,
      );
    });

    test('maps services & AC correctly', () {
      expect(
        MarketplaceSectorCategory.fromCategorySlug('ac-service'),
        MarketplaceSectorCategory.servicesEngineering,
      );
      expect(
        MarketplaceSectorCategory.fromCategorySlug('ac'),
        MarketplaceSectorCategory.servicesEngineering,
      );
      expect(
        MarketplaceSectorCategory.fromCategorySlug('plumbing-services'),
        MarketplaceSectorCategory.servicesEngineering,
      );
      expect(
        MarketplaceSectorCategory.fromCategorySlug('carpentry'),
        MarketplaceSectorCategory.servicesEngineering,
      );
    });

    test('maps real estate, cars, home appliances, and building materials', () {
      expect(
        MarketplaceSectorCategory.fromCategorySlug('apartments-for-sale'),
        MarketplaceSectorCategory.realEstate,
      );
      expect(
        MarketplaceSectorCategory.fromCategorySlug('cars-for-sale'),
        MarketplaceSectorCategory.carsMaintenance,
      );
      expect(
        MarketplaceSectorCategory.fromCategorySlug('home-appliances'),
        MarketplaceSectorCategory.homeAppliances,
      );
      expect(
        MarketplaceSectorCategory.fromCategorySlug('building-materials'),
        MarketplaceSectorCategory.buildingMaterials,
      );
    });
  });
}
