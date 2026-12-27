import 'package:market_space/features/real_estate/viewings/data/datasources/property_viewings_remote_datasource.dart';
import 'package:market_space/features/real_estate/viewings/domain/entities/property_viewing.dart';
import 'package:market_space/features/real_estate/viewings/domain/repositories/property_viewings_repository.dart';

class PropertyViewingsRepositoryImpl implements PropertyViewingsRepository {
  final PropertyViewingsRemoteDataSource remoteDataSource;

  const PropertyViewingsRepositoryImpl({required this.remoteDataSource});

  @override
  Future<PropertyViewingsPageResult> getMyViewings({
    required ViewingFilterTab tab,
    int page = 1,
    int limit = 20,
  }) {
    return remoteDataSource.getMyViewings(tab: tab, page: page, limit: limit);
  }

  @override
  Future<PropertyViewing> rescheduleViewing(RescheduleViewingParams params) {
    return remoteDataSource.rescheduleViewing(params);
  }

  @override
  Future<void> cancelViewing(CancelViewingParams params) {
    return remoteDataSource.cancelViewing(params);
  }

  @override
  Future<void> submitReview({
    required String viewingId,
    required int rating,
    String? comment,
  }) {
    return remoteDataSource.submitReview(
      viewingId: viewingId,
      rating: rating,
      comment: comment,
    );
  }
}
