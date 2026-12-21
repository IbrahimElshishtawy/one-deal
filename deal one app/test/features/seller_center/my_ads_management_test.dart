import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:market_space/core/theme/app_theme_data.dart';
import 'package:market_space/features/seller_center/application/providers/my_ads_providers.dart';
import 'package:market_space/features/seller_center/application/providers/seller_center_providers.dart';
import 'package:market_space/features/seller_center/domain/entities/my_ads_models.dart';
import 'package:market_space/features/seller_center/domain/entities/seller_center_entities.dart';
import 'package:market_space/features/seller_center/domain/repositories/seller_center_repository.dart';
import 'package:market_space/features/seller_center/presentation/widgets/my_ads/ad_performance_sheet.dart';
import 'package:market_space/features/seller_center/presentation/widgets/my_ads/ad_rejection_sheet.dart';
import 'package:market_space/features/seller_center/presentation/widgets/my_ads/my_ad_card.dart';
import 'package:market_space/features/seller_center/presentation/widgets/seller_ads_tab.dart';

SellerListingItemEntity _makeAd({
  required String id,
  String title = 'شقة للبيع بالتجمع الخامس',
  double price = 2500000,
  String currency = 'EGP',
  String listingKind = 'sale',
  String moderationStatus = 'approved',
  String publicationStatus = 'published',
  String availabilityStatus = 'available',
  String? rejectionReason,
  String? moderationNotes,
  int viewsCount = 100,
  int favoritesCount = 12,
  int inquiriesCount = 4,
  int contactRevealsCount = 3,
  DateTime? createdAt,
  DateTime? updatedAt,
  DateTime? expiresAt,
}) {
  return SellerListingItemEntity(
    id: id,
    title: title,
    price: price,
    currency: currency,
    listingKind: listingKind,
    moderationStatus: moderationStatus,
    publicationStatus: publicationStatus,
    availabilityStatus: availabilityStatus,
    rejectionReason: rejectionReason,
    moderationNotes: moderationNotes,
    categorySlug: 'real-estate',
    categoryNameAr: 'عقارات',
    categoryNameEn: 'Real Estate',
    viewsCount: viewsCount,
    favoritesCount: favoritesCount,
    contactRevealsCount: contactRevealsCount,
    inquiriesCount: inquiriesCount,
    createdAt: createdAt ?? DateTime(2026, 11, 10),
    updatedAt: updatedAt ?? DateTime(2026, 11, 20),
    expiresAt: expiresAt,
  );
}

class _FakeSellerCenterRepository implements SellerCenterRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);

  final Map<String, List<SellerListingItemEntity>> byStatus;
  final Map<String, int> totalsByStatus;
  final int totalPagesForAll;
  final List<String> calls = [];
  bool shouldThrowOnFetch = false;

  _FakeSellerCenterRepository({
    Map<String, List<SellerListingItemEntity>>? byStatus,
    Map<String, int>? totalsByStatus,
    this.totalPagesForAll = 1,
  }) : byStatus = byStatus ?? {},
       totalsByStatus = totalsByStatus ?? {};

  @override
  Future<({List<SellerListingItemEntity> items, int total, int totalPages})>
  getSellerListings({
    String? status,
    String? availability,
    String? categoryId,
    String? categorySlug,
    String? subcategoryId,
    double? minPrice,
    double? maxPrice,
    String? createdFrom,
    String? createdTo,
    String? expiresBefore,
    String? search,
    String? sort,
    int page = 1,
    int limit = 20,
  }) async {
    final key = status ?? 'all';
    calls.add('getSellerListings:$key:p$page:l$limit');
    if (shouldThrowOnFetch) {
      throw Exception('Network failure');
    }
    final list = byStatus[key] ?? const [];
    final total = totalsByStatus[key] ?? list.length;
    if (limit == 1) {
      return (
        items: list.take(1).toList(),
        total: total,
        totalPages: total == 0 ? 1 : total,
      );
    }
    if (page == 2 && key == 'all') {
      return (
        items: [_makeAd(id: 'page-2-ad', title: 'إعلان الصفحة الثانية')],
        total: total,
        totalPages: totalPagesForAll,
      );
    }
    return (
      items: list,
      total: total,
      totalPages: key == 'all' ? totalPagesForAll : 1,
    );
  }

  @override
  Future<SellerListingDetailEntity> getSellerListingDetail(
    String listingId,
  ) async {
    calls.add('getSellerListingDetail:$listingId');
    final allItems = byStatus.values.expand((e) => e);
    final found = allItems.where((e) => e.id == listingId).firstOrNull ??
        _makeAd(id: listingId);
    return SellerListingDetailEntity(listing: found);
  }

  @override
  Future<MyAdsStatusCounts> getSellerListingsStats({String? categorySlug}) async {
    calls.add('getSellerListingsStats');
    if (shouldThrowOnFetch) {
      throw Exception('Network failure');
    }
    return MyAdsStatusCounts(
      all: totalsByStatus['all'] ?? 0,
      published: totalsByStatus['published'] ?? 0,
      pending: totalsByStatus['pending'] ?? 0,
      draft: totalsByStatus['draft'] ?? 0,
      rejected: totalsByStatus['rejected'] ?? 0,
      archived: totalsByStatus['archived'] ?? 0,
      expired: totalsByStatus['expired'] ?? 0,
      isLoaded: true,
    );
  }

  @override
  Future<ListingAnalyticsEntity> getListingAnalytics(String listingId) async {
    calls.add('getListingAnalytics:$listingId');
    return ListingAnalyticsEntity(
      listingId: listingId,
      totalViews: 512,
      uniqueViews: 320,
      viewsLast7Days: 84,
      viewsLast30Days: 290,
      favoritesCount: 34,
      inquiriesCount: 9,
      contactRevealsCount: 6,
      dailyViews: const [
        DailyViewPoint(date: '2026-11-23', views: 10),
        DailyViewPoint(date: '2026-11-24', views: 14),
        DailyViewPoint(date: '2026-11-25', views: 8),
        DailyViewPoint(date: '2026-11-26', views: 20),
        DailyViewPoint(date: '2026-11-27', views: 12),
        DailyViewPoint(date: '2026-11-28', views: 9),
        DailyViewPoint(date: '2026-11-29', views: 11),
      ],
    );
  }

  @override
  Future<String> duplicateListingAsDraft(String listingId) async {
    calls.add('duplicate:$listingId');
    return 'duplicated-$listingId';
  }

  @override
  Future<void> renewListing(String listingId) async {
    calls.add('renew:$listingId');
  }

  @override
  Future<({int succeeded, int failed})> bulkListingAction({
    required String action,
    required List<String> listingIds,
  }) async {
    calls.add('bulk:$action:${listingIds.join(",")}');
    return (succeeded: listingIds.length, failed: 0);
  }

  @override
  Future<void> updateListingPublicationStatus(
    String listingId,
    String status,
  ) async {
    calls.add('updateStatus:$listingId:$status');
  }

  @override
  Future<void> updateListingAvailability(
    String listingId,
    String availability,
  ) async {
    calls.add('updateAvailability:$listingId:$availability');
  }

  @override
  Future<void> submitListingForModeration(String listingId) async {
    calls.add('submit:$listingId');
  }

  @override
  Future<void> updateListingDetails(
    String listingId, {
    String? title,
    String? description,
    double? price,
    List<String>? mediaKeys,
    String? city,
    String? governorate,
    String? district,
    String? fullAddress,
    int? availableQuantity,
    Map<String, dynamic>? attributes,
  }) async {
    calls.add('updateDetails:$listingId:$title:$price');
  }

  @override
  Future<void> deleteListing(String listingId) async {
    calls.add('delete:$listingId');
  }

  @override
  Future<SellerDashboardEntity> getDashboard({String? categorySlug}) => throw UnimplementedError();

  @override
  Future<SellerInteractionsResultEntity> getInteractions({String? categorySlug, 
    String? listingId,
    String? type,
    int page = 1,
    int limit = 20,
  }) => throw UnimplementedError();

  @override
  Future<List<SellerInboxConversationEntity>> getSellerConversations({String? categorySlug, 
    String? listingId,
    String? search,
    bool unreadOnly = false,
    int page = 1,
    int limit = 20,
  }) => throw UnimplementedError();

  @override
  Future<List<SellerDealEntity>> getDeals({String? categorySlug, 
    SellerDealStatus? status,
    String? search,
    int page = 1,
    int limit = 20,
  }) => throw UnimplementedError();

  @override
  Future<SellerDealEntity> createDeal({
    required String listingId,
    required String customerName,
    String? customerReference,
    double? agreedPrice,
    SellerDealStatus status = SellerDealStatus.newInquiry,
    String? notes,
  }) => throw UnimplementedError();

  @override
  Future<SellerDealEntity> updateDeal(
    String dealId, {
    SellerDealStatus? status,
    double? agreedPrice,
    String? notes,
  }) => throw UnimplementedError();

  @override
  Future<void> deleteDeal(String dealId) => throw UnimplementedError();

  @override
  Future<SellerAnalyticsEntity> getAnalytics({String? categorySlug, String range = '30d'}) =>
      throw UnimplementedError();
}

void main() {
  group('MyAdLifecycleRules (3-Axis State Machine Alignment)', () {
    test(
      'Draft exposes edit, submitForReview, duplicateAsDraft, delete only',
      () {
        final ad = _makeAd(
          id: 'd1',
          moderationStatus: 'draft',
          publicationStatus: 'unpublished',
        );
        final actions = MyAdLifecycleRules.availableActionsFor(ad);
        expect(
          actions,
          containsAll([
            MyAdAction.edit,
            MyAdAction.submitForReview,
            MyAdAction.duplicateAsDraft,
            MyAdAction.delete,
          ]),
        );
        expect(actions, isNot(contains(MyAdAction.resume)));
        expect(actions, isNot(contains(MyAdAction.pause)));
        expect(actions, isNot(contains(MyAdAction.renew)));
      },
    );

    test(
      'Pending Review does not expose direct publish or unsupported cancel',
      () {
        final ad = _makeAd(
          id: 'p1',
          moderationStatus: 'pending',
          publicationStatus: 'unpublished',
        );
        final actions = MyAdLifecycleRules.availableActionsFor(ad);
        expect(actions, contains(MyAdAction.viewPerformance));
        expect(actions, contains(MyAdAction.duplicateAsDraft));
        expect(actions, isNot(contains(MyAdAction.resume)));
        expect(actions, isNot(contains(MyAdAction.submitForReview)));
      },
    );

    test('Rejected / Changes Required cannot be published directly without resubmitting', () {
      final rejected = _makeAd(
        id: 'r1',
        moderationStatus: 'rejected',
        publicationStatus: 'unpublished',
      );
      final actions = MyAdLifecycleRules.availableActionsFor(rejected);
      expect(
        actions,
        containsAll([
          MyAdAction.viewRejection,
          MyAdAction.edit,
          MyAdAction.submitForReview,
          MyAdAction.duplicateAsDraft,
          MyAdAction.delete,
        ]),
      );
      expect(actions, isNot(contains(MyAdAction.resume)));
      expect(actions, isNot(contains(MyAdAction.renew)));
    });

    test('Published ad exposes pause, archive, sold/rented based on kind', () {
      final saleAd = _makeAd(id: 'pub1', listingKind: 'sale');
      final rentAd = _makeAd(id: 'pub2', listingKind: 'rent');

      expect(
        MyAdLifecycleRules.availableActionsFor(saleAd),
        containsAll([
          MyAdAction.viewDetails,
          MyAdAction.viewPerformance,
          MyAdAction.edit,
          MyAdAction.pause,
          MyAdAction.markSoldOrRented,
          MyAdAction.archive,
        ]),
      );
      expect(MyAdLifecycleRules.soldOrRentedTarget(saleAd), 'sold');
      expect(MyAdLifecycleRules.soldOrRentedTarget(rentAd), 'rented');
    });

    test('Archived is terminal and never exposes resume or archive', () {
      final archived = _makeAd(
        id: 'arch1',
        moderationStatus: 'approved',
        publicationStatus: 'archived',
      );
      final actions = MyAdLifecycleRules.availableActionsFor(archived);
      expect(actions, isNot(contains(MyAdAction.resume)));
      expect(actions, isNot(contains(MyAdAction.archive)));
      expect(actions, contains(MyAdAction.duplicateAsDraft));
    });

    test('Sorting and local ID/title search work accurately', () {
      final a = _makeAd(
        id: 'uuid-aaa-111',
        title: 'فيلا في الشيخ زايد',
        viewsCount: 50,
        createdAt: DateTime(2026, 1, 1),
      );
      final b = _makeAd(
        id: 'uuid-bbb-222',
        title: 'سيارة مرسيدس',
        viewsCount: 300,
        createdAt: DateTime(2026, 5, 1),
      );

      final newest = MyAdLifecycleRules.sortListings([
        a,
        b,
      ], MyAdsSortOption.newest);
      expect(newest.first.id, 'uuid-bbb-222');

      final oldest = MyAdLifecycleRules.sortListings([
        a,
        b,
      ], MyAdsSortOption.oldest);
      expect(oldest.first.id, 'uuid-aaa-111');

      final mostViewed = MyAdLifecycleRules.sortListings([
        a,
        b,
      ], MyAdsSortOption.mostViewed);
      expect(mostViewed.first.id, 'uuid-bbb-222');

      final byId = MyAdLifecycleRules.filterByQuery([a, b], 'uuid-aaa');
      expect(byId.length, 1);
      expect(byId.first.id, 'uuid-aaa-111');
    });
  });

  group('MyAdsController (State, Pagination, Counts, Bulk Actions)', () {
    test(
      'Loads initial page, counts, paginates without duplicates, and refreshes',
      () async {
        final ad1 = _makeAd(id: 'ad-1', title: 'إعلان أول');
        final repo = _FakeSellerCenterRepository(
          byStatus: {
            'all': [ad1],
          },
          totalsByStatus: {
            'all': 2,
            'published': 1,
            'pending': 0,
            'draft': 1,
            'rejected': 0,
            'archived': 0,
            'expired': 0,
          },
          totalPagesForAll: 2,
        );

        final controller = MyAdsController(repository: repo, autoLoad: false);
        await controller.refreshAll();

        expect(controller.state.items.length, 1);
        expect(controller.state.counts.all, 2);
        expect(controller.state.counts.published, 1);
        expect(controller.state.counts.draft, 1);
        expect(controller.state.hasMore, isTrue);

        await controller.loadMore();
        expect(controller.state.items.length, 2);
        expect(controller.state.items.last.id, 'page-2-ad');
        expect(controller.state.hasMore, isFalse);

        controller.dispose();
      },
    );

    test(
      'Bulk delete drafts ONLY deletes drafts and skips published ads',
      () async {
        final draft = _makeAd(
          id: 'draft-1',
          moderationStatus: 'draft',
          publicationStatus: 'unpublished',
        );
        final published = _makeAd(
          id: 'pub-1',
          moderationStatus: 'approved',
          publicationStatus: 'published',
        );
        final repo = _FakeSellerCenterRepository(
          byStatus: {
            'all': [draft, published],
          },
        );
        final controller = MyAdsController(repository: repo, autoLoad: false);
        await controller.loadInitial();

        controller.toggleSelectionMode();
        controller.toggleSelected('draft-1');
        controller.toggleSelected('pub-1');

        final result = await controller.bulkDeleteSelectedDrafts();
        expect(result.succeeded, 1);
        expect(result.failed, 0);
        expect(repo.calls, contains('bulk:delete_drafts:draft-1'));
        expect(repo.calls.any((c) => c.contains('pub-1')), isFalse);

        controller.dispose();
      },
    );

    test('Handles network error gracefully without mutating items', () async {
      final repo = _FakeSellerCenterRepository()..shouldThrowOnFetch = true;
      final controller = MyAdsController(repository: repo, autoLoad: false);
      await controller.loadInitial();

      expect(controller.state.error, isNotNull);
      expect(controller.state.isLoadingInitial, isFalse);

      controller.dispose();
    });
  });

  group('My Ads Widgets (RTL, Dark/Light, Rejection & Performance Sheets)', () {
    testWidgets(
      'SellerAdsTab renders header, stats, filters, and cards in RTL Dark Mode',
      (tester) async {
        final ad = _makeAd(
          id: 'ad-rtl-1',
          title: 'شقة فاخرة بمدينة نصر',
          viewsCount: 240,
          favoritesCount: 18,
          inquiriesCount: 7,
        );
        final repo = _FakeSellerCenterRepository(
          byStatus: {
            'all': [ad],
          },
          totalsByStatus: {
            'all': 1,
            'published': 1,
            'pending': 0,
            'draft': 0,
            'rejected': 0,
            'archived': 0,
            'expired': 0,
          },
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [sellerCenterRepositoryProvider.overrideWithValue(repo)],
            child: MaterialApp(
              theme: AppThemeData.lightTheme,
              darkTheme: AppThemeData.darkTheme,
              themeMode: ThemeMode.dark,
              home: const Directionality(
                textDirection: TextDirection.rtl,
                child: Scaffold(body: SellerAdsTab()),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('إدارة المنشورات'), findsOneWidget);
        expect(find.text('شقة فاخرة بمدينة نصر'), findsOneWidget);
        expect(find.text('240'), findsOneWidget);
        expect(find.byKey(const Key('my_ad_menu_ad-rtl-1')), findsOneWidget);
      },
    );

    testWidgets(
      'AdRejectionSheet displays real reason & notes and does not invent text when omitted',
      (tester) async {
        final adWithoutReason = _makeAd(
          id: 'rej-empty',
          moderationStatus: 'rejected',
          publicationStatus: 'unpublished',
        );
        final repo = _FakeSellerCenterRepository();
        await tester.pumpWidget(
          ProviderScope(
            overrides: [sellerCenterRepositoryProvider.overrideWithValue(repo)],
            child: MaterialApp(
              home: Directionality(
                textDirection: TextDirection.rtl,
                child: Scaffold(
                  body: AdRejectionSheet(
                    ad: adWithoutReason,
                    onEditAndResubmit: () {},
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(
          find.textContaining('لم يرفق الخادم نص سبب الرفض'),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('rejection_edit_resubmit_button')),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'AdPerformanceSheet renders real 7d/30d metrics and daily chart from API',
      (tester) async {
        final ad = _makeAd(
          id: 'perf-1',
          viewsCount: 512,
          favoritesCount: 34,
          inquiriesCount: 9,
          contactRevealsCount: 6,
        );
        final repo = _FakeSellerCenterRepository();
        await tester.pumpWidget(
          ProviderScope(
            overrides: [sellerCenterRepositoryProvider.overrideWithValue(repo)],
            child: MaterialApp(
              home: Directionality(
                textDirection: TextDirection.rtl,
                child: Scaffold(body: AdPerformanceSheet(ad: ad)),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('512'), findsOneWidget);
        expect(find.text('84'), findsOneWidget);
        expect(find.text('290'), findsOneWidget);
        expect(find.text('320'), findsOneWidget);
        expect(
          find.byKey(const Key('ad_performance_daily_chart')),
          findsOneWidget,
        );
      },
    );

    testWidgets('MyAdCard renders correctly in Light Mode LTR', (tester) async {
      final ad = _makeAd(id: 'ltr-1', title: 'Modern Villa in New Cairo');
      await tester.pumpWidget(
        MaterialApp(
          theme: AppThemeData.lightTheme,
          home: Directionality(
            textDirection: TextDirection.ltr,
            child: Scaffold(
              body: MyAdCard(ad: ad, onAction: (_) {}),
            ),
          ),
        ),
      );
      expect(find.text('Modern Villa in New Cairo'), findsOneWidget);
      expect(find.text('Published'), findsOneWidget);
    });
  });
}
