import 'package:flutter_test/flutter_test.dart';
import 'package:market_space/features/purchase_requests/application/providers/purchase_requests_providers.dart';
import 'package:market_space/features/purchase_requests/data/repositories/purchase_requests_repository.dart';
import 'package:market_space/features/purchase_requests/domain/entities/purchase_request_entity.dart';

class _PagedPurchaseRequestsRepository implements PurchaseRequestsRepository {
  final List<(int?, int?)> requestedPages = [];

  @override
  Future<List<PurchaseRequestEntity>> getSellerRequests({
    int? page,
    int? limit,
  }) async {
    requestedPages.add((page, limit));
    final start = ((page ?? 1) - 1) * (limit ?? 20);
    final end = page == 1 ? 20 : 22;
    return [
      for (var index = start; index < end; index++)
        PurchaseRequestEntity(
          id: 'request-$index',
          reference: 'PR-$index',
          listingId: 'listing-$index',
          buyerUserId: 'buyer-$index',
          sellerAccountId: 'seller-1',
          quantity: 1,
          unitPrice: 100,
          totalAmount: 100,
          currency: 'EGP',
          status: PurchaseRequestStatus.pendingSeller,
          createdAt: DateTime.utc(2026, 1, 1),
        ),
    ];
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  test('loads and appends seller request pages once without duplicate IDs', () async {
    final repository = _PagedPurchaseRequestsRepository();
    final notifier = SellerCenterPurchaseRequestsNotifier(repository);
    addTearDown(notifier.dispose);

    await notifier.loadInitial();
    expect(notifier.state.items, hasLength(20));
    expect(notifier.state.hasMore, isTrue);

    await notifier.loadMore();

    expect(notifier.state.items, hasLength(22));
    expect(notifier.state.items.map((item) => item.id).toSet(), hasLength(22));
    expect(notifier.state.hasMore, isFalse);
    expect(repository.requestedPages, [(1, 20), (2, 20)]);
  });
}
