import 'package:dio/dio.dart';
import 'package:market_space/core/network/api_client.dart';
import 'package:market_space/features/universal_listing/data/dto/universal_listing_details_dto.dart';
import 'package:market_space/features/universal_listing/domain/entities/ule_attribute_data_type.dart';
import 'package:market_space/features/universal_listing/domain/entities/universal_listing_details.dart';
import 'package:market_space/features/universal_listing/domain/repositories/universal_listing_repository.dart';

class UniversalListingRepositoryImpl implements UniversalListingRepository {
  final ApiClient apiClient;

  UniversalListingRepositoryImpl({required this.apiClient});

  @override
  Future<List<UleSectionDescriptor>> getSections() async {
    try {
      final response = await apiClient.get('/universal-listings/sections');
      final list = UniversalListingDetailsParser.unwrapList(response.data);
      return list
          .whereType<Map>()
          .map((m) => UniversalListingDetailsParser.parseSection(
                Map<String, dynamic>.from(m),
              ))
          .toList();
    } on DioException catch (e) {
      throw _mapDioError(e);
    }
  }

  @override
  Future<Map<String, dynamic>> getSectionConfig(String sectionSlug) async {
    try {
      final response = await apiClient.get(
        '/universal-listings/sections/$sectionSlug/config',
      );
      return UniversalListingDetailsParser.unwrapObject(response.data);
    } on DioException catch (e) {
      throw _mapDioError(e);
    }
  }

  @override
  Future<UniversalListingDetails> getListingDetails(String listingId) async {
    try {
      final response = await apiClient.get(
        '/universal-listings/$listingId/details',
      );
      final obj = UniversalListingDetailsParser.unwrapObject(response.data);
      if (obj.isEmpty) {
        throw const UleException(
          kind: UleErrorKind.notFound,
          message: 'العنصر غير موجود أو لم يعد متاحاً.',
          statusCode: 404,
        );
      }
      return UniversalListingDetailsParser.parseDetails(obj);
    } on DioException catch (e) {
      throw _mapDioError(e);
    }
  }

  @override
  Future<List<UleEvaluatedAction>> getListingActions(String listingId) async {
    try {
      final response = await apiClient.get(
        '/universal-listings/$listingId/actions',
      );
      final obj = UniversalListingDetailsParser.unwrapObject(response.data);
      final actionsRaw = obj['actions'];
      if (actionsRaw is List) {
        return actionsRaw
            .whereType<Map>()
            .map((m) => UniversalListingDetailsParser.parseAction(
                  Map<String, dynamic>.from(m),
                ))
            .toList();
      }
      return const [];
    } on DioException catch (e) {
      throw _mapDioError(e);
    }
  }

  @override
  Future<List<UleRelatedListingItem>> getRelatedListings({
    required String listingId,
    required String categoryId,
    int page = 1,
    int limit = 6,
  }) async {
    try {
      final response = await apiClient.get(
        '/universal-listings/$listingId/related',
        queryParameters: {
          'categoryId': categoryId,
          'page': page,
          'limit': limit,
        },
      );
      final list = UniversalListingDetailsParser.unwrapList(response.data);
      return list
          .whereType<Map>()
          .map((m) => UniversalListingDetailsParser.parseRelatedItem(
                Map<String, dynamic>.from(m),
              ))
          .toList();
    } on DioException catch (e) {
      throw _mapDioError(e);
    }
  }

  @override
  Future<UleActionExecutionResult> executeAction({
    required String listingId,
    required UleActionType actionType,
    required String idempotencyKey,
    int? quantity,
    String? notes,
  }) async {
    try {
      final response = await apiClient.post(
        '/universal-listings/$listingId/actions/${actionType.apiValue}/execute',
        data: {
          'idempotencyKey': idempotencyKey,
          'quantity': ?quantity,
          if (notes != null && notes.trim().isNotEmpty) 'notes': notes.trim(),
        },
      );
      final obj = UniversalListingDetailsParser.unwrapObject(response.data);
      return UleActionExecutionResult(
        transactionId: (obj['transactionId'] ?? '').toString(),
        transactionType: (obj['transactionType'] ?? '').toString(),
        currentStatus: (obj['currentStatus'] ?? 'INITIATED').toString(),
        sectionSlug: (obj['sectionSlug'] ?? '').toString(),
        actionType: UleActionType.fromApi(obj['actionType']?.toString()),
        authoritativeUnitPrice:
            (obj['authoritativeUnitPrice'] as num?)?.toDouble() ?? 0.0,
        quantity: (obj['quantity'] as num?)?.toInt() ?? 1,
        totalAmount: (obj['totalAmount'] as num?)?.toDouble() ?? 0.0,
        currency: (obj['currency'] ?? 'EGP').toString(),
        idempotentReplay: obj['idempotentReplay'] == true,
      );
    } on DioException catch (e) {
      throw _mapDioError(e);
    }
  }

  @override
  Future<Map<String, dynamic>> validateSectionAttributes({
    required String sectionSlug,
    required Map<String, dynamic> values,
    String? listingTypeId,
    String? categoryId,
  }) async {
    try {
      final response = await apiClient.post(
        '/universal-listings/sections/$sectionSlug/validate-attributes',
        data: {
          'sectionSlug': sectionSlug,
          'listingTypeId': ?listingTypeId,
          'categoryId': ?categoryId,
          'values': values,
        },
      );
      return UniversalListingDetailsParser.unwrapObject(response.data);
    } on DioException catch (e) {
      throw _mapDioError(e);
    }
  }

  @override
  Future<Map<String, dynamic>> saveListingAttributes({
    required String listingId,
    required String sectionSlug,
    required Map<String, dynamic> values,
    String? listingTypeId,
    String? categoryId,
  }) async {
    try {
      final response = await apiClient.put(
        '/universal-listings/$listingId/attributes',
        data: {
          'sectionSlug': sectionSlug,
          'listingTypeId': ?listingTypeId,
          'categoryId': ?categoryId,
          'values': values,
        },
      );
      return UniversalListingDetailsParser.unwrapObject(response.data);
    } on DioException catch (e) {
      throw _mapDioError(e);
    }
  }

  UleException _mapDioError(DioException e) {
    final status = e.response?.statusCode;
    if (status == 404) {
      return const UleException(
        kind: UleErrorKind.notFound,
        message: 'العنصر غير موجود أو غير متاح حالياً.',
        statusCode: 404,
      );
    }
    if (status == 401 || status == 403) {
      return UleException(
        kind: UleErrorKind.unauthorized,
        message: 'ليس لديك صلاحية لعرض هذا العنصر.',
        statusCode: status,
      );
    }
    if (e.type == DioExceptionType.connectionTimeout ||
        e.type == DioExceptionType.receiveTimeout ||
        e.type == DioExceptionType.connectionError) {
      return const UleException(
        kind: UleErrorKind.network,
        message: 'تعذر الاتصال بالخادم. تحقق من اتصال الإنترنت وحاول مرة أخرى.',
      );
    }
    if (status != null && status >= 500) {
      return UleException(
        kind: UleErrorKind.server,
        message: 'حدث خطأ مؤقت في الخادم. يرجى المحاولة لاحقاً.',
        statusCode: status,
      );
    }
    return UleException(
      kind: UleErrorKind.unknown,
      message: e.message ?? 'حدث خطأ غير متوقع.',
      statusCode: status,
    );
  }
}
