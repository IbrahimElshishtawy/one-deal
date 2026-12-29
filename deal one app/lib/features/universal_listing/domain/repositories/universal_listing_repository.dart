import 'package:market_space/features/universal_listing/domain/entities/ule_attribute_data_type.dart';
import 'package:market_space/features/universal_listing/domain/entities/universal_listing_details.dart';

enum UleErrorKind {
  notFound,
  unauthorized,
  network,
  server,
  unknown,
}

class UleException implements Exception {
  final UleErrorKind kind;
  final String message;
  final int? statusCode;

  const UleException({
    required this.kind,
    required this.message,
    this.statusCode,
  });

  @override
  String toString() => 'UleException($kind, status=$statusCode): $message';
}

abstract class UniversalListingRepository {
  Future<List<UleSectionDescriptor>> getSections();

  Future<Map<String, dynamic>> getSectionConfig(String sectionSlug);

  Future<UniversalListingDetails> getListingDetails(String listingId);

  Future<List<UleEvaluatedAction>> getListingActions(String listingId);

  Future<List<UleRelatedListingItem>> getRelatedListings({
    required String listingId,
    required String categoryId,
    int page = 1,
    int limit = 6,
  });

  Future<UleActionExecutionResult> executeAction({
    required String listingId,
    required UleActionType actionType,
    required String idempotencyKey,
    int? quantity,
    String? notes,
  });

  Future<Map<String, dynamic>> validateSectionAttributes({
    required String sectionSlug,
    required Map<String, dynamic> values,
    String? listingTypeId,
    String? categoryId,
  });

  Future<Map<String, dynamic>> saveListingAttributes({
    required String listingId,
    required String sectionSlug,
    required Map<String, dynamic> values,
    String? listingTypeId,
    String? categoryId,
  });
}
