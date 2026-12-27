import 'package:market_space/features/real_estate/viewings/domain/entities/property_viewing.dart';
import 'package:market_space/features/real_estate/viewings/domain/repositories/property_viewings_repository.dart';

class GetMyViewingsUseCase {
  final PropertyViewingsRepository _repository;

  const GetMyViewingsUseCase(this._repository);

  Future<PropertyViewingsPageResult> call({
    required ViewingFilterTab tab,
    int page = 1,
    int limit = 20,
  }) {
    return _repository.getMyViewings(tab: tab, page: page, limit: limit);
  }
}

class RescheduleViewingUseCase {
  final PropertyViewingsRepository _repository;

  const RescheduleViewingUseCase(this._repository);

  Future<PropertyViewing> call(RescheduleViewingParams params) {
    return _repository.rescheduleViewing(params);
  }
}

class CancelViewingUseCase {
  final PropertyViewingsRepository _repository;

  const CancelViewingUseCase(this._repository);

  Future<void> call(CancelViewingParams params) {
    return _repository.cancelViewing(params);
  }
}

class SubmitViewingReviewUseCase {
  final PropertyViewingsRepository _repository;

  const SubmitViewingReviewUseCase(this._repository);

  Future<void> call({
    required String viewingId,
    required int rating,
    String? comment,
  }) {
    return _repository.submitReview(
      viewingId: viewingId,
      rating: rating,
      comment: comment,
    );
  }
}
