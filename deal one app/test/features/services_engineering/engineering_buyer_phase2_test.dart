import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:market_space/features/services_engineering/application/providers/engineering_buyer_providers.dart';
import 'package:market_space/features/services_engineering/domain/entities/engineering_buyer_entities.dart';
import 'package:market_space/features/services_engineering/domain/repositories/engineering_buyer_repository.dart';
import 'package:market_space/features/services_engineering/presentation/pages/buyer/engineering_favorites_page.dart';
import 'package:market_space/features/services_engineering/presentation/pages/buyer/engineering_saved_locations_page.dart';

class _FakeEngineeringBuyerRepository implements EngineeringBuyerRepository {
  List<EngineeringSavedLocationEntity> locations;
  Map<EngineeringFavoritesTab, List<EngineeringFavoriteItemEntity>> favorites;
  bool shouldThrow;
  final List<String> actions = [];

  _FakeEngineeringBuyerRepository({
    List<EngineeringSavedLocationEntity>? locations,
    Map<EngineeringFavoritesTab, List<EngineeringFavoriteItemEntity>>?
        favorites,
    this.shouldThrow = false,
  })  : locations = locations ?? [],
        favorites = favorites ??
            {
              EngineeringFavoritesTab.services: [],
              EngineeringFavoritesTab.engineers: [],
              EngineeringFavoritesTab.offices: [],
            };

  @override
  Future<List<EngineeringSavedLocationEntity>> listSavedLocations({
    int page = 1,
    int limit = 20,
  }) async {
    if (shouldThrow) throw Exception('network error');
    return locations;
  }

  @override
  Future<EngineeringSavedLocationEntity> createSavedLocation(
    EngineeringLocationInput input,
  ) async {
    actions.add('create:${input.label}');
    final entity = EngineeringSavedLocationEntity(
      id: 'loc-new',
      label: input.label,
      locationType: input.locationType,
      address: input.address,
      latitude: input.latitude,
      longitude: input.longitude,
      isDefault: input.isDefault,
    );
    locations = [...locations, entity];
    return entity;
  }

  @override
  Future<EngineeringSavedLocationEntity> updateSavedLocation(
    String id,
    EngineeringLocationInput input,
  ) async {
    actions.add('update:$id');
    return locations.first;
  }

  @override
  Future<EngineeringSavedLocationEntity> setDefaultLocation(String id) async {
    actions.add('setDefault:$id');
    locations = locations
        .map(
          (l) => EngineeringSavedLocationEntity(
            id: l.id,
            label: l.label,
            locationType: l.locationType,
            address: l.address,
            latitude: l.latitude,
            longitude: l.longitude,
            isDefault: l.id == id,
          ),
        )
        .toList();
    return locations.firstWhere((l) => l.id == id);
  }

  @override
  Future<void> deleteSavedLocation(String id) async {
    actions.add('delete:$id');
    locations = locations.where((l) => l.id != id).toList();
  }

  @override
  Future<List<EngineeringFavoriteItemEntity>> listFavorites({
    required EngineeringFavoritesTab tab,
    String? search,
    int page = 1,
    int limit = 20,
  }) async {
    if (shouldThrow) throw Exception('network error');
    return favorites[tab] ?? const [];
  }

  @override
  Future<void> addServiceFavorite(String listingId) async {
    actions.add('addService:$listingId');
  }

  @override
  Future<void> removeServiceFavorite(String listingId) async {
    actions.add('removeService:$listingId');
    favorites[EngineeringFavoritesTab.services] =
        (favorites[EngineeringFavoritesTab.services] ?? [])
            .where((e) => e.targetId != listingId)
            .toList();
  }

  @override
  Future<void> addProviderFavorite(String accountId) async {
    actions.add('addProvider:$accountId');
  }

  @override
  Future<void> removeProviderFavorite(String accountId) async {
    actions.add('removeProvider:$accountId');
    for (final tab in const [
      EngineeringFavoritesTab.engineers,
      EngineeringFavoritesTab.offices,
    ]) {
      favorites[tab] =
          (favorites[tab] ?? []).where((e) => e.targetId != accountId).toList();
    }
  }

  @override
  Future<List<EngineeringTransactionSummaryEntity>> listTransactions({
    String statusBucket = 'all',
    int page = 1,
    int limit = 20,
  }) async =>
      const [];

  @override
  Future<List<EngineeringDocumentEntity>> listDocuments({
    String category = 'all',
    String? search,
    int page = 1,
    int limit = 20,
  }) async =>
      const [];

  @override
  Future<EngineeringReviewsBundle> listReviews() async =>
      const EngineeringReviewsBundle();

  @override
  Future<void> submitReview({
    required String transactionId,
    required int rating,
    String? comment,
  }) async {}

  @override
  Future<List<EngineeringComparisonItemEntity>> compareItems({
    required String targetType,
    required List<String> ids,
  }) async =>
      const [];
  @override
  Future<List<EngineeringProjectSummaryEntity>> listProjects({
    int page = 1,
    int limit = 20,
  }) async =>
      const [];
  @override
  Future<EngineeringProjectSummaryEntity> createProject({
    required String name,
    required String projectTypeKey,
    String? description,
    String? address,
    double? estimatedBudget,
  }) =>
      throw UnimplementedError();
  @override
  Future<EngineeringProjectDetailEntity> getProjectDetail(String projectId) =>
      throw UnimplementedError();
  @override
  Future<void> createMilestone({
    required String projectId,
    required String title,
    String? description,
  }) async {}
  @override
  Future<void> reviewMilestone({
    required String projectId,
    required String milestoneId,
    required String decision,
    String? reason,
    int? expectedVersion,
  }) async {}

  @override
  Future<EngineeringBudgetSummaryEntity> getBudgetSummary(String projectId) =>
      throw UnimplementedError();
  @override
  Future<void> decideChangeOrder({
    required String projectId,
    required String changeOrderId,
    required String decision,
    String? reason,
    int? expectedVersion,
  }) async {}
  @override
  Future<List<EngineeringProjectFileEntity>> listProjectFiles({
    required String projectId,
    String? category,
    String? search,
  }) async =>
      const [];
  @override
  Future<List<EngineeringAppointmentEntity>> listAppointments({
    String? status,
  }) async =>
      const [];
  @override
  Future<void> cancelAppointment({
    required String appointmentId,
    required String reason,
  }) async {}
  @override
  Future<EngineeringPreferencesEntity> getPreferences() async =>
      const EngineeringPreferencesEntity();
  @override
  Future<EngineeringPreferencesEntity> updatePreferences(
    EngineeringPreferencesEntity prefs,
  ) async =>
      prefs;
  @override
  Future<List<EngineeringDisputeEntity>> listDisputes() async => const [];
}

Widget _wrapRtl(Widget child, EngineeringBuyerRepository repo) {
  return ProviderScope(
    overrides: [
      engineeringBuyerRepositoryProvider.overrideWithValue(repo),
    ],
    child: MaterialApp(
      theme: ThemeData.dark(useMaterial3: true),
      home: Directionality(
        textDirection: TextDirection.rtl,
        child: child,
      ),
    ),
  );
}

void main() {
  group('EngineeringSavedLocationsPage (Phase 2)', () {
    testWidgets('renders saved locations, default badge, and sets default', (
      tester,
    ) async {
      final repo = _FakeEngineeringBuyerRepository(
        locations: const [
          EngineeringSavedLocationEntity(
            id: 'loc-1',
            label: 'فيلا التجمع الخامس',
            locationType: EngineeringLocationType.projectSite,
            address: 'القاهرة الجديدة، التجمع الخامس',
            latitude: 30.0074,
            longitude: 31.4913,
            isDefault: true,
          ),
          EngineeringSavedLocationEntity(
            id: 'loc-2',
            label: 'مكتب المعادي',
            locationType: EngineeringLocationType.office,
            address: 'شارع 9، المعادي',
            latitude: 29.9602,
            longitude: 31.2569,
            isDefault: false,
          ),
        ],
      );

      await tester.pumpWidget(
        _wrapRtl(const EngineeringSavedLocationsPage(), repo),
      );
      await tester.pumpAndSettle();

      expect(find.text('فيلا التجمع الخامس'), findsOneWidget);
      expect(
        find.byKey(const Key('eng_location_default_badge_loc-1')),
        findsOneWidget,
      );
      expect(find.text('مكتب المعادي'), findsOneWidget);

      await tester.tap(find.byKey(const Key('eng_location_set_default_loc-2')));
      await tester.pumpAndSettle();

      expect(repo.actions, contains('setDefault:loc-2'));
      expect(
        find.byKey(const Key('eng_location_default_badge_loc-2')),
        findsOneWidget,
      );
    });

    testWidgets('shows empty state and error+retry state cleanly', (
      tester,
    ) async {
      final emptyRepo = _FakeEngineeringBuyerRepository();
      await tester.pumpWidget(
        _wrapRtl(const EngineeringSavedLocationsPage(), emptyRepo),
      );
      await tester.pumpAndSettle();
      expect(find.text('لا توجد مواقع هندسية محفوظة بعد'), findsOneWidget);

      final errorRepo = _FakeEngineeringBuyerRepository(shouldThrow: true);
      await tester.pumpWidget(
        _wrapRtl(const EngineeringSavedLocationsPage(), errorRepo),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('eng_locations_retry_btn')), findsOneWidget);
    });
  });

  group('EngineeringFavoritesPage — 3 Tabs (Phase 2)', () {
    testWidgets('renders all 3 tabs, switches tabs, and removes favorite', (
      tester,
    ) async {
      final repo = _FakeEngineeringBuyerRepository(
        favorites: {
          EngineeringFavoritesTab.services: const [
            EngineeringFavoriteItemEntity(
              favoriteId: 'f1',
              targetId: 'srv-1',
              tab: EngineeringFavoritesTab.services,
              title: 'تصميم إنشائي كامل',
              subtitle: 'مكتب القمة الهندسي',
              price: 15000,
              currency: 'EGP',
            ),
          ],
          EngineeringFavoritesTab.engineers: const [
            EngineeringFavoriteItemEntity(
              favoriteId: 'f2',
              targetId: 'eng-1',
              tab: EngineeringFavoritesTab.engineers,
              title: 'م. أحمد حسن',
              subtitle: 'individual',
            ),
          ],
          EngineeringFavoritesTab.offices: const [
            EngineeringFavoriteItemEntity(
              favoriteId: 'f3',
              targetId: 'off-1',
              tab: EngineeringFavoritesTab.offices,
              title: 'دار الهندسة للاستشارات',
              subtitle: 'office',
            ),
          ],
        },
      );

      await tester.pumpWidget(
        _wrapRtl(const EngineeringFavoritesPage(), repo),
      );
      await tester.pumpAndSettle();

      // Tab 1: Services
      expect(find.text('تصميم إنشائي كامل'), findsOneWidget);
      await tester.tap(find.byKey(const Key('eng_favorite_remove_srv-1')));
      await tester.pumpAndSettle();
      expect(repo.actions, contains('removeService:srv-1'));
      expect(find.text('تصميم إنشائي كامل'), findsNothing);

      // Tab 2: Engineers
      await tester.tap(find.byKey(const Key('eng_favorites_tab_engineers')));
      await tester.pumpAndSettle();
      expect(find.text('م. أحمد حسن'), findsOneWidget);

      // Tab 3: Offices
      await tester.tap(find.byKey(const Key('eng_favorites_tab_offices')));
      await tester.pumpAndSettle();
      expect(find.text('دار الهندسة للاستشارات'), findsOneWidget);
    });

    testWidgets(
      'navigates each favorite type to its registered GoRoute and handles invalid targetId safely',
      (tester) async {
        final navigated = <String>[];
        final repo = _FakeEngineeringBuyerRepository(
          favorites: {
            EngineeringFavoritesTab.services: const [
              EngineeringFavoriteItemEntity(
                favoriteId: 'f1',
                targetId: 'srv-101',
                tab: EngineeringFavoritesTab.services,
                title: 'إشراف هندسي',
              ),
              EngineeringFavoriteItemEntity(
                favoriteId: 'f-bad',
                targetId: '',
                tab: EngineeringFavoritesTab.services,
                title: 'عنصر بدون معرف',
              ),
            ],
            EngineeringFavoritesTab.engineers: const [
              EngineeringFavoriteItemEntity(
                favoriteId: 'f2',
                targetId: 'eng-202',
                tab: EngineeringFavoritesTab.engineers,
                title: 'م. كريم طارق',
              ),
            ],
            EngineeringFavoritesTab.offices: const [
              EngineeringFavoriteItemEntity(
                favoriteId: 'f3',
                targetId: 'off-303',
                tab: EngineeringFavoritesTab.offices,
                title: 'مكتب النيل الهندسي',
              ),
            ],
          },
        );

        await tester.pumpWidget(
          _wrapRtl(
            EngineeringFavoritesPage(onNavigate: navigated.add),
            repo,
          ),
        );
        await tester.pumpAndSettle();

        // 1. Service -> /listings/srv-101
        await tester.tap(find.byKey(const Key('eng_favorite_item_srv-101')));
        await tester.pump();
        expect(navigated.last, '/listings/srv-101');

        // 2. Invalid targetId -> shows SnackBar, does not crash or navigate
        final countBeforeInvalid = navigated.length;
        await tester.tap(find.byKey(const Key('eng_favorite_item_')));
        await tester.pumpAndSettle();
        expect(navigated.length, countBeforeInvalid);
        expect(
          find.text('تعذر فتح هذا العنصر لعدم توفر معرّف صالح'),
          findsOneWidget,
        );

        // 3. Engineer -> /sellers/eng-202
        await tester.tap(find.byKey(const Key('eng_favorites_tab_engineers')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('eng_favorite_item_eng-202')));
        await tester.pump();
        expect(navigated.last, '/sellers/eng-202');

        // 4. Office -> /sellers/off-303
        await tester.tap(find.byKey(const Key('eng_favorites_tab_offices')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('eng_favorite_item_off-303')));
        await tester.pump();
        expect(navigated.last, '/sellers/off-303');
      },
    );
  });
}
