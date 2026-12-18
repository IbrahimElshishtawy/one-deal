import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:market_space/core/providers/core_providers.dart';
import 'package:market_space/core/security/session_state.dart';
import 'package:market_space/features/favorites/domain/entities/favorite_entity.dart';
import 'package:market_space/features/favorites/domain/repositories/favorites_repository.dart';
import 'package:market_space/features/favorites/presentation/providers/favorites_providers.dart';
import 'package:market_space/features/favorites/presentation/widgets/favorite_heart_button.dart';
import 'package:market_space/features/listings/domain/entities/listing_entity.dart';

class _FakeSessionNotifier extends SessionNotifier {
  final SessionState _initial;
  _FakeSessionNotifier(this._initial);

  @override
  SessionState build() => _initial;
}

class _FakeFavoritesRepository implements FavoritesRepository {
  final List<FavoriteItem> items = [];
  bool shouldFailNext = false;
  Completer<void>? pendingAddCompleter;
  int addCallCount = 0;
  int removeCallCount = 0;

  @override
  Future<List<FavoriteItem>> getMyFavorites() async => List.of(items);

  @override
  Future<void> addFavorite(String listingId) async {
    addCallCount++;
    if (pendingAddCompleter != null) {
      await pendingAddCompleter!.future;
    }
    if (shouldFailNext) {
      shouldFailNext = false;
      throw Exception('Network error');
    }
    if (!items.any((e) => e.listing.id == listingId)) {
      items.add(
        FavoriteItem(
          favoriteId: 'fav-$listingId',
          savedAt: DateTime(2026, 12, 18),
          listing: _makeListing(listingId),
        ),
      );
    }
  }

  @override
  Future<void> removeFavorite(String listingId) async {
    removeCallCount++;
    if (shouldFailNext) {
      shouldFailNext = false;
      throw Exception('Network error');
    }
    items.removeWhere((e) => e.listing.id == listingId);
  }

  @override
  Future<FavoriteToggleResult> toggleFavorite(String listingId) async {
    final exists = items.any((e) => e.listing.id == listingId);
    if (exists) {
      await removeFavorite(listingId);
      return const FavoriteToggleResult(success: true, isFavorite: false);
    }
    await addFavorite(listingId);
    return const FavoriteToggleResult(success: true, isFavorite: true);
  }
}

ListingItem _makeListing(String id) => ListingItem(
      id: id,
      title: 'منتج تجريبي $id',
      description: 'وصف تجريبي',
      price: 12000,
      categoryId: 'cat-1',
      categoryNameAr: 'أجهزة منزلية',
      categoryNameEn: 'Home Appliances',
      categorySlug: 'home-appliances',
      areaNameAr: 'المعادي',
      cityNameAr: 'القاهرة',
      governorateNameAr: 'القاهرة',
      sellerName: 'متجر ديل ون',
      isVerified: true,
    );

void main() {
  group('FavoritesNotifier — Optimistic Updates, Rollback & Deduplication', () {
    test('optimistically adds and removes favorites and persists state', () async {
      final repo = _FakeFavoritesRepository();
      final notifier = FavoritesNotifier(repo, autoLoad: false);

      final addRes = await notifier.toggleFavoriteWithResult(
        'lst-1',
        listing: _makeListing('lst-1'),
      );
      expect(addRes.succeeded, isTrue);
      expect(addRes.isFavorite, isTrue);
      expect(notifier.isFavorited('lst-1'), isTrue);
      expect(repo.addCallCount, 1);

      final removeRes = await notifier.toggleFavoriteWithResult('lst-1');
      expect(removeRes.succeeded, isTrue);
      expect(removeRes.isFavorite, isFalse);
      expect(notifier.isFavorited('lst-1'), isFalse);
      expect(repo.removeCallCount, 1);
    });

    test('rolls back optimistic UI state when API request fails', () async {
      final repo = _FakeFavoritesRepository()..shouldFailNext = true;
      final notifier = FavoritesNotifier(repo, autoLoad: false);

      expect(notifier.isFavorited('lst-err'), isFalse);
      final res = await notifier.toggleFavoriteWithResult(
        'lst-err',
        listing: _makeListing('lst-err'),
      );

      expect(res.succeeded, isFalse);
      expect(res.rolledBack, isTrue);
      expect(res.isFavorite, isFalse);
      expect(notifier.isFavorited('lst-err'), isFalse);
    });

    test('prevents duplicate concurrent favorite requests for the same listing', () async {
      final repo = _FakeFavoritesRepository();
      final completer = Completer<void>();
      repo.pendingAddCompleter = completer;

      final notifier = FavoritesNotifier(repo, autoLoad: false);

      final first = notifier.toggleFavoriteWithResult(
        'lst-dup',
        listing: _makeListing('lst-dup'),
      );
      // Immediately optimistic before network returns
      expect(notifier.isFavorited('lst-dup'), isTrue);

      // Second tap while first is in-flight should not trigger a duplicate API call
      final second = await notifier.toggleFavoriteWithResult(
        'lst-dup',
        listing: _makeListing('lst-dup'),
      );
      expect(second.isFavorite, isTrue);
      expect(repo.addCallCount, 1);

      completer.complete();
      await first;
      expect(repo.addCallCount, 1);
    });
  });

  group('FavoriteHeartButton — Cross-Card Sync & Guest Auth Preservation', () {
    testWidgets('synchronizes favorite heart state across multiple cards in RTL', (
      tester,
    ) async {
      final repo = _FakeFavoritesRepository();
      final listing = _makeListing('sync-101');

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sessionProvider.overrideWith(
              () => _FakeSessionNotifier(
                const SessionState.authenticated(userId: 'user-1'),
              ),
            ),
            favoritesRepositoryProvider.overrideWithValue(repo),
          ],
          child: MaterialApp(
            home: Directionality(
              textDirection: TextDirection.rtl,
              child: Scaffold(
                body: Row(
                  children: [
                    FavoriteHeartButton(
                      key: const Key('card_a_heart'),
                      listingId: listing.id,
                      listing: listing,
                    ),
                    FavoriteHeartButton(
                      key: const Key('card_b_heart'),
                      listingId: listing.id,
                      listing: listing,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Initially both show outlined heart
      expect(find.byIcon(Icons.favorite_border_rounded), findsNWidgets(2));
      expect(find.byIcon(Icons.favorite_rounded), findsNothing);

      // Tap first card's heart
      await tester.tap(find.byKey(const Key('card_a_heart')));
      await tester.pumpAndSettle();

      // Both cards update immediately to filled heart
      expect(find.byIcon(Icons.favorite_rounded), findsNWidgets(2));
      expect(find.byIcon(Icons.favorite_border_rounded), findsNothing);
    });

    testWidgets('guest tap preserves pending favorite listing ID and triggers auth gate', (
      tester,
    ) async {
      final repo = _FakeFavoritesRepository();
      var authTriggered = false;
      late ProviderContainer container;

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sessionProvider.overrideWith(
              () => _FakeSessionNotifier(const SessionState.unauthenticated()),
            ),
            favoritesRepositoryProvider.overrideWithValue(repo),
          ],
          child: Consumer(
            builder: (context, ref, _) {
              container = ProviderScope.containerOf(context);
              return MaterialApp(
                home: Directionality(
                  textDirection: TextDirection.rtl,
                  child: Scaffold(
                    body: FavoriteHeartButton(
                      listingId: 'guest-listing-9',
                      onAuthRequired: () => authTriggered = true,
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      );

      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('favorite_heart_guest-listing-9')));
      await tester.pump();

      expect(authTriggered, isTrue);
      expect(
        container.read(pendingFavoriteListingIdProvider),
        'guest-listing-9',
      );
      expect(repo.addCallCount, 0);
    });
  });
}
