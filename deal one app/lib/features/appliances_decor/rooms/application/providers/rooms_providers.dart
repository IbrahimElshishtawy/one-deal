import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:market_space/core/providers/core_providers.dart';
import 'package:market_space/features/appliances_decor/rooms/data/repositories/rooms_repository.dart';
import 'package:market_space/features/appliances_decor/rooms/domain/models/room_category_model.dart';

final roomsRepositoryProvider = Provider<RoomsRepository>((ref) {
  return RoomsRepository(ref.read(apiClientProvider));
});

final activeRoomsProvider =
    FutureProvider.autoDispose<List<RoomCategoryModel>>((ref) async {
      try {
        return await ref.read(roomsRepositoryProvider).fetchActiveRooms();
      } catch (_) {
        return const [];
      }
    });

final roomProductsProvider = FutureProvider.autoDispose
    .family<RoomProductsPageModel, ({String slug, String sortBy})>((
      ref,
      params,
    ) async {
      return ref
          .read(roomsRepositoryProvider)
          .fetchRoomProducts(params.slug, sortBy: params.sortBy);
    });
