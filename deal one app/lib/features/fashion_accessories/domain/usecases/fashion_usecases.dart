import 'package:market_space/features/fashion_accessories/domain/entities/fashion_home_entities.dart';
import 'package:market_space/features/fashion_accessories/domain/repositories/fashion_repository.dart';

/// Single-responsibility UseCase: Load Fashion & Accessories Home Feed.
class GetFashionHomeFeedUseCase {
  final FashionRepository _repository;

  const GetFashionHomeFeedUseCase(this._repository);

  Future<FashionHomeFeed> call({
    int? governorateId,
    int? cityId,
    bool forceRefresh = false,
  }) {
    return _repository.getHomeFeed(
      governorateId: governorateId,
      cityId: cityId,
      forceRefresh: forceRefresh,
    );
  }
}

/// Single-responsibility UseCase: Fetch filtered & paginated fashion products.
class GetFashionProductsUseCase {
  final FashionRepository _repository;

  const GetFashionProductsUseCase(this._repository);

  Future<FashionProductsPage> call({
    required FashionFilterState filters,
    int? governorateId,
    int? cityId,
    String? cursor,
    int limit = 12,
  }) {
    return _repository.getFashionProducts(
      filters: filters,
      governorateId: governorateId,
      cityId: cityId,
      cursor: cursor,
      limit: limit,
    );
  }
}

/// Single-responsibility UseCase: Fetch verified fashion brands & stores.
class GetVerifiedFashionBrandsUseCase {
  final FashionRepository _repository;

  const GetVerifiedFashionBrandsUseCase(this._repository);

  Future<List<VerifiedFashionBrand>> call({
    int? governorateId,
    bool forceRefresh = false,
  }) {
    return _repository.getVerifiedBrands(
      governorateId: governorateId,
      forceRefresh: forceRefresh,
    );
  }
}

/// Single-responsibility UseCase: Add a fashion product (with optional variant) to cart.
class AddFashionProductToCartUseCase {
  final FashionRepository _repository;

  const AddFashionProductToCartUseCase(this._repository);

  Future<bool> call({
    required String listingId,
    int quantity = 1,
    String? selectedSize,
    String? selectedColor,
  }) {
    return _repository.addProductToCart(
      listingId: listingId,
      quantity: quantity,
      selectedSize: selectedSize,
      selectedColor: selectedColor,
    );
  }
}
