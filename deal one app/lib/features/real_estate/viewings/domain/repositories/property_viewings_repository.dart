import 'package:market_space/features/real_estate/viewings/domain/entities/property_viewing.dart';

abstract class PropertyViewingsRepository {
  Future<PropertyViewingsPageResult> getMyViewings({
    required ViewingFilterTab tab,
    int page = 1,
    int limit = 20,
  });

  Future<PropertyViewing> rescheduleViewing(RescheduleViewingParams params);

  Future<void> cancelViewing(CancelViewingParams params);

  Future<void> submitReview({
    required String viewingId,
    required int rating,
    String? comment,
  });
}
