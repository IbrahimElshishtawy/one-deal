import 'package:market_space/features/fashion_accessories/domain/entities/fashion_home_entities.dart';

/// Abstract repository contract for Fashion & Accessories (`fashion`).
abstract class FashionRepository {
  static const String sectionSlug = 'fashion';

  Future<FashionHomeFeed> getHomeFeed({
    int? governorateId,
    int? cityId,
    bool forceRefresh = false,
  });

  Future<FashionProductsPage> getFashionProducts({
    required FashionFilterState filters,
    int? governorateId,
    int? cityId,
    String? cursor,
    int limit = 12,
  });

  Future<List<VerifiedFashionBrand>> getVerifiedBrands({
    int? governorateId,
    bool forceRefresh = false,
  });

  Future<bool> addProductToCart({
    required String listingId,
    int quantity = 1,
    String? selectedSize,
    String? selectedColor,
  });
}
