import 'package:flutter_test/flutter_test.dart';
import 'package:market_space/features/seller_center/application/providers/seller_center_providers.dart';
import 'package:market_space/features/seller_center/domain/entities/seller_center_entities.dart';
import 'package:market_space/features/seller_center/domain/repositories/seller_center_repository.dart';

class _PagedSellerCenterRepository implements SellerCenterRepository {
  final List<(int, int, String?, bool)> requestedPages = [];

  @override
  Future<List<SellerInboxConversationEntity>> getSellerConversations({String? categorySlug, 
    String? listingId,
    String? search,
    bool unreadOnly = false,
    int page = 1,
    int limit = 20,
  }) async {
    requestedPages.add((page, limit, search, unreadOnly));
    if (page == 3) return [];
    final start = page == 1 ? 0 : 19;
    return [
      for (var index = start; index < start + limit; index++)
        SellerInboxConversationEntity(
          id: 'conversation-$index',
          listingId: 'listing-$index',
          listingTitle: 'Listing $index',
          listingPrice: 100,
          customerUserId: 'customer-$index',
          customerName: 'Customer $index',
          lastMessageText: 'Message $index',
          unreadCount: 0,
        ),
    ];
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  test(
    'loads and appends seller inbox pages without duplicate conversations',
    () async {
      final repository = _PagedSellerCenterRepository();
      final controller = SellerInboxController(
        repository: repository,
        unreadOnly: false,
        search: '',
      );
      addTearDown(controller.dispose);

      await controller.loadInitial();
      expect(controller.state.items, hasLength(20));
      expect(controller.state.hasMore, isTrue);

      await controller.loadMore();
      expect(controller.state.items, hasLength(39));
      expect(
        controller.state.items.map((item) => item.id).toSet(),
        hasLength(39),
      );
      expect(controller.state.hasMore, isTrue);

      await controller.loadMore();
      expect(controller.state.hasMore, isFalse);
      expect(repository.requestedPages, [
        (1, 20, '', false),
        (2, 20, '', false),
        (3, 20, '', false),
      ]);
    },
  );
}
