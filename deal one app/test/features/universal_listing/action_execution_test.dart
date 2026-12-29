import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:market_space/features/universal_listing/application/providers/universal_listing_providers.dart';
import 'package:market_space/features/universal_listing/domain/entities/ule_attribute_data_type.dart';
import 'package:market_space/features/universal_listing/domain/entities/universal_listing_details.dart';
import 'package:market_space/features/universal_listing/domain/repositories/universal_listing_repository.dart';

class _FakeUleRepo implements UniversalListingRepository {
  final bool shouldReject;
  _FakeUleRepo({this.shouldReject = false});

  @override
  Future<UleActionExecutionResult> executeAction({
    required String listingId,
    required UleActionType actionType,
    required String idempotencyKey,
    int? quantity,
    String? notes,
  }) async {
    if (shouldReject) {
      throw const UleException(
        kind: UleErrorKind.unauthorized,
        message: 'الإجراء غير مسموح لهذا العنصر.',
        statusCode: 403,
      );
    }
    return UleActionExecutionResult(
      transactionId: 'tx-canonical-99',
      transactionType: 'ORDER',
      currentStatus: 'INITIATED',
      sectionSlug: 'home-appliances',
      actionType: actionType,
      authoritativeUnitPrice: 2500,
      quantity: quantity ?? 1,
      totalAmount: 2500.0 * (quantity ?? 1),
      currency: 'EGP',
      idempotentReplay: false,
    );
  }

  @override
  Future<List<UleEvaluatedAction>> getListingActions(String listingId) async => const [];

  @override
  Future<UniversalListingDetails> getListingDetails(String listingId) =>
      throw UnimplementedError();

  @override
  Future<List<UleRelatedListingItem>> getRelatedListings({
    required String listingId,
    required String categoryId,
    int page = 1,
    int limit = 6,
  }) async =>
      const [];

  @override
  Future<Map<String, dynamic>> getSectionConfig(String sectionSlug) async => const {};

  @override
  Future<List<UleSectionDescriptor>> getSections() async => const [];

  @override
  Future<Map<String, dynamic>> validateSectionAttributes({
    required String sectionSlug,
    required Map<String, dynamic> values,
    String? listingTypeId,
    String? categoryId,
  }) async =>
      const {'valid': true, 'errors': []};

  @override
  Future<Map<String, dynamic>> saveListingAttributes({
    required String listingId,
    required String sectionSlug,
    required Map<String, dynamic> values,
    String? listingTypeId,
    String? categoryId,
  }) async =>
      const {'savedKeys': []};
}

void main() {
  test('UleActionExecutionController succeeds and returns canonical Transaction Center ID', () async {
    final container = ProviderContainer(
      overrides: [
        universalListingRepositoryProvider.overrideWithValue(_FakeUleRepo()),
      ],
    );
    addTearDown(container.dispose);

    final controller =
        container.read(uleActionExecutionControllerProvider.notifier);
    final result = await controller.execute(
      listingId: 'listing-1',
      actionType: UleActionType.directPurchase,
      idempotencyKey: 'idem-flutter-001',
      quantity: 2,
    );

    expect(result, isNotNull);
    expect(result!.transactionId, 'tx-canonical-99');
    expect(result.totalAmount, 5000);
    expect(container.read(uleActionExecutionControllerProvider).hasValue, true);
  });

  test('UleActionExecutionController surfaces Backend policy rejection as AsyncError', () async {
    final container = ProviderContainer(
      overrides: [
        universalListingRepositoryProvider
            .overrideWithValue(_FakeUleRepo(shouldReject: true)),
      ],
    );
    addTearDown(container.dispose);

    final controller =
        container.read(uleActionExecutionControllerProvider.notifier);
    final result = await controller.execute(
      listingId: 'listing-1',
      actionType: UleActionType.directPurchase,
      idempotencyKey: 'idem-flutter-002',
    );

    expect(result, isNull);
    final state = container.read(uleActionExecutionControllerProvider);
    expect(state.hasError, true);
    expect(state.error, isA<UleException>());
  });
}
