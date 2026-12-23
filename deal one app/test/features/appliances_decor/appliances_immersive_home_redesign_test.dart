import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:market_space/core/cache/price_freshness_service.dart';
import 'package:market_space/core/marketplace/section_home_controller.dart';
import 'package:market_space/core/marketplace/section_home_models.dart';
import 'package:market_space/core/marketplace/section_home_repository.dart';
import 'package:market_space/core/navigation/domain/account_capabilities.dart';
import 'package:market_space/core/navigation/providers/section_navigation_provider.dart';
import 'package:market_space/core/providers/core_providers.dart';
import 'package:market_space/core/security/session_state.dart';
import 'package:market_space/features/appliances_decor/application/providers/electronics_decor_config_provider.dart';
import 'package:market_space/features/appliances_decor/bundles/application/providers/smart_bundles_providers.dart';
import 'package:market_space/features/appliances_decor/discovery/application/providers/appliances_discovery_providers.dart';
import 'package:market_space/features/appliances_decor/discovery/data/repositories/appliances_discovery_repository.dart';
import 'package:market_space/features/appliances_decor/discovery/domain/models/appliances_discovery_models.dart';
import 'package:market_space/features/appliances_decor/pre_owned/application/providers/pre_owned_providers.dart';
import 'package:market_space/features/appliances_decor/presentation/pages/appliances_decor_home_page.dart';
import 'package:market_space/features/appliances_decor/presentation/widgets/immersive_home/appliances_compact_filter_rail.dart';
import 'package:market_space/features/appliances_decor/presentation/widgets/immersive_home/appliances_store_stories_rail.dart';
import 'package:market_space/features/appliances_decor/rooms/application/providers/rooms_providers.dart';
import 'package:market_space/features/appliances_decor/shop_the_look/application/providers/shop_the_look_providers.dart';
import 'package:market_space/features/listings/domain/entities/listing_entity.dart';
import 'package:market_space/features/locations/presentation/providers/locations_providers.dart';

class _DummySectionHomeRepository implements SectionHomeRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _DummyLivePricesNotifier
    extends StateNotifier<Map<String, LivePriceSnapshot>>
    implements LivePricesNotifier {
  _DummyLivePricesNotifier() : super(const {});

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _FakeSectionHomeController extends SectionHomeController {
  SectionFilterState? lastAppliedFilter;

  _FakeSectionHomeController(SectionHomeState initialState)
    : super(
        sectionSlug: AppliancesDecorHomePage.sectionSlug,
        repository: _DummySectionHomeRepository(),
        livePrices: _DummyLivePricesNotifier(),
      ) {
    state = initialState;
  }

  @override
  Future<void> loadInitial({bool forceRefresh = false}) async {}

  @override
  Future<void> applyFilters(SectionFilterState newFilters) async {
    lastAppliedFilter = newFilters;
    state = state.copyWith(filters: newFilters, isFiltering: false);
  }

  @override
  Future<void> loadMore() async {}
}

class _FakeDiscoveryRepository implements AppliancesDiscoveryRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _FakeDiscoveryController extends AppliancesDiscoveryController {
  _FakeDiscoveryController(List<ListingItem> listings)
    : super(repository: _FakeDiscoveryRepository()) {
    state = AppliancesDiscoveryState(
      items: listings.map((l) => DiscoveryProductItem(listing: l)).toList(),
      isInitialLoading: false,
      hasMore: false,
    );
  }

  @override
  Future<void> loadInitial({bool forceRefresh = false}) async {}

  @override
  Future<void> applyFilter(AppliancesDiscoveryFilter nextFilter) async {
    state = state.copyWith(filter: nextFilter, isFiltering: false);
  }

  @override
  Future<void> loadMore() async {}
}

class _FakeSessionNotifier extends SessionNotifier {
  @override
  SessionState build() => const SessionState.unauthenticated();
}

ListingItem _makeListing(String id, String title, double price) {
  return ListingItem(
    id: id,
    title: title,
    description: 'High quality appliance',
    price: price,
    currency: 'EGP',
    condition: 'NEW',
    categoryId: 'cat-1',
    categoryNameAr: 'أجهزة كهربائية',
    categoryNameEn: 'Appliances',
    categorySlug: 'home-appliances',
    areaNameAr: 'المعادي',
    cityNameAr: 'القاهرة',
    governorateNameAr: 'القاهرة',
    sellerName: 'معرض المستقبل',
    accountId: 'store-1',
    availabilityStatus: 'available',
  );
}

void main() {
  group('AppliancesStoreStoriesRail', () {
    final providers = [
      const SectionProviderItem(
        id: 'store-verified',
        displayName: 'معرض النخبة للأجهزة',
        slug: 'elite-appliances',
        accountType: 'store',
        isVerified: true,
        specialtyAr: 'أجهزة منزلية',
        specialtyEn: 'Home Appliances',
        listingsCount: 14,
      ),
      const SectionProviderItem(
        id: 'store-unverified',
        displayName: 'بيت الديكور العصري',
        slug: 'modern-decor',
        accountType: 'store',
        isVerified: false,
        specialtyAr: 'ديكور وإضاءة',
        specialtyEn: 'Decor & Lighting',
        listingsCount: 3,
      ),
    ];

    testWidgets(
      'renders verified badge ONLY for verified stores, handles tap, zero overflow at 1.3x scale',
      (tester) async {
        SectionProviderItem? tapped;
        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData.dark(useMaterial3: true),
            home: MediaQuery(
              data: const MediaQueryData(
                size: Size(360, 800),
                textScaler: TextScaler.linear(1.3),
              ),
              child: Directionality(
                textDirection: TextDirection.rtl,
                child: Scaffold(
                  body: AppliancesStoreStoriesRail(
                    providers: providers,
                    onStoreTap: (p) => tapped = p,
                  ),
                ),
              ),
            ),
          ),
        );

        expect(find.text('اكتشف المتاجر'), findsOneWidget);
        expect(find.text('معرض النخبة للأجهزة'), findsOneWidget);
        expect(find.text('بيت الديكور العصري'), findsOneWidget);
        expect(
          find.byKey(const Key('store_story_verified_store-verified')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('store_story_verified_store-unverified')),
          findsNothing,
        );

        await tester.tap(find.byKey(const Key('store_story_item_store-verified')));
        await tester.pump();
        expect(tapped?.id, 'store-verified');
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets('renders loading, empty, and error+retry states cleanly', (
      tester,
    ) async {
      var retried = false;

      // Loading
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.dark(useMaterial3: true),
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: Scaffold(
              body: AppliancesStoreStoriesRail(
                providers: const [],
                isLoading: true,
                onStoreTap: (_) {},
              ),
            ),
          ),
        ),
      );
      expect(
        find.byKey(const Key('appliances_store_stories_loading')),
        findsOneWidget,
      );

      // Empty
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.dark(useMaterial3: true),
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: Scaffold(
              body: AppliancesStoreStoriesRail(
                providers: const [],
                onStoreTap: (_) {},
              ),
            ),
          ),
        ),
      );
      expect(
        find.byKey(const Key('appliances_store_stories_empty')),
        findsOneWidget,
      );

      // Error + Retry
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.dark(useMaterial3: true),
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: Scaffold(
              body: AppliancesStoreStoriesRail(
                providers: const [],
                error: 'Network error',
                onRetry: () => retried = true,
                onStoreTap: (_) {},
              ),
            ),
          ),
        ),
      );
      expect(
        find.byKey(const Key('appliances_store_stories_error')),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const Key('appliances_store_stories_retry')));
      await tester.pump();
      expect(retried, isTrue);
    });
  });

  group('AppliancesCompactFilterRail', () {
    testWidgets(
      'deduplicates categories, highlights active in orange, triggers search and filter callbacks',
      (tester) async {
        var searchTapped = false;
        var filterTapped = false;
        QuickCategoryItemConfig? selectedCat;

        const categories = [
          QuickCategoryItemConfig(
            id: 'all',
            slug: 'home-appliances',
            titleAr: 'الكل',
            titleEn: 'All',
            icon: 'apps',
            sortOrder: 0,
            enabled: true,
          ),
          QuickCategoryItemConfig(
            id: 'kitchen',
            slug: 'kitchen-appliances',
            titleAr: 'أجهزة المطبخ',
            titleEn: 'Kitchen',
            icon: 'kitchen',
            sortOrder: 1,
            enabled: true,
          ),
          QuickCategoryItemConfig(
            id: 'kitchen_dup',
            slug: 'kitchen-appliances',
            titleAr: 'أجهزة المطبخ مكرر',
            titleEn: 'Kitchen Dup',
            icon: 'kitchen',
            sortOrder: 2,
            enabled: true,
          ),
        ];

        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData.dark(useMaterial3: true),
            home: Directionality(
              textDirection: TextDirection.rtl,
              child: Scaffold(
                body: AppliancesCompactFilterRail(
                  filters: const SectionFilterState(
                    subcategorySlug: 'kitchen-appliances',
                    condition: 'NEW',
                  ),
                  categories: categories,
                  isCategorySelected: (f, c) => f.subcategorySlug == c.slug,
                  onSearchTap: () => searchTapped = true,
                  onFilterTap: () => filterTapped = true,
                  onCategoryTap: (c) => selectedCat = c,
                  onConditionToggle: (_) {},
                  onDynamicFilterToggle: (_) {},
                ),
              ),
            ),
          ),
        );

        expect(
          find.byKey(const Key('appliances_selected_category_label')),
          findsOneWidget,
        );
        expect(find.text('أجهزة المطبخ'), findsOneWidget);
        expect(
          find.byKey(const Key('appliances_filter_count_badge')),
          findsOneWidget,
        );

        await tester.tap(
          find.byKey(const Key('appliances_compact_search_field')),
        );
        await tester.tap(
          find.byKey(const Key('appliances_compact_filter_button')),
        );
        // Open Unified Category Selector popup menu
        await tester.tap(find.byKey(const Key('appliances_category_selector')));
        await tester.pumpAndSettle();
        // Deduplicated: duplicate slug item should not appear
        expect(find.text('أجهزة المطبخ مكرر'), findsNothing);
        await tester.tap(
          find.byKey(const Key('appliances_category_option_kitchen')),
        );
        await tester.pumpAndSettle();

        expect(searchTapped, isTrue);
        expect(filterTapped, isTrue);
        expect(selectedCat?.id, 'kitchen');
      },
    );
  });

  group('AppliancesDecorHomePage — Immersive Redesign Integration', () {
    testWidgets(
      'renders Immersive Hero, Store Stories, Compact Filter Rail, Masonry Feed and collapses smoothly on scroll',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        final listings = [
          _makeListing('p1', 'ثلاجة إنفرتر سمارت 500 لتر', 32000),
          _makeListing('p2', 'نجفة مودرن ليد للريسبشن', 4500),
        ];
        final feed = SectionHomeFeed(
          section: const SectionInfo(
            id: 'sec-1',
            slug: 'home-appliances',
            canonicalSlug: 'home-appliances',
            nameAr: 'الأجهزة والديكور',
            nameEn: 'Appliances & Decor',
          ),
          latest: listings,
          providers: const [
            SectionProviderItem(
              id: 's1',
              displayName: 'معرض المستقبل',
              slug: 'future-showroom',
              accountType: 'store',
              isVerified: true,
              specialtyAr: 'أجهزة كهربائية',
              specialtyEn: 'Appliances',
              listingsCount: 12,
            ),
          ],
          filterConfig: const SectionFilterConfig(
            sectionSlug: 'home-appliances',
            supportsPriceRange: true,
            supportsCondition: true,
          ),
        );

        final fakeController = _FakeSectionHomeController(
          SectionHomeState(
            feed: feed,
            listings: listings,
            isInitialLoading: false,
          ),
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              sessionProvider.overrideWith(_FakeSessionNotifier.new),
              accountCapabilitiesProvider.overrideWithValue(
                const AccountCapabilities.guest(),
              ),
              appliancesModeOverrideProvider.overrideWith((ref) => null),
              isOfflineProvider.overrideWith((ref) => Stream.value(false)),
              selectedGovernorateProvider.overrideWith((ref) => null),
              selectedCityProvider.overrideWith((ref) => null),
              electronicsDecorConfigProvider.overrideWith(
                (ref) async => ElectronicsDecorRemoteConfig.fallback,
              ),
              sectionHomeControllerProvider(
                AppliancesDecorHomePage.sectionSlug,
              ).overrideWith((ref) => fakeController),
              appliancesDiscoveryControllerProvider.overrideWith(
                (ref) => _FakeDiscoveryController(listings),
              ),
              editorialCollectionsProvider.overrideWith((ref) async => const []),
              dailyHighlightsProvider.overrideWith(
                (ref) async => const DailyHighlightsModel(),
              ),
              activeRoomsProvider.overrideWith((ref) async => const []),
              publishedLooksProvider(null).overrideWith((ref) async => const []),
              publishedBundlesProvider(null).overrideWith(
                (ref) async => const [],
              ),
              preOwnedProductsProvider.overrideWith((ref) async => const []),
            ],
            child: MaterialApp(
              theme: ThemeData.dark(useMaterial3: true),
              home: const Directionality(
                textDirection: TextDirection.rtl,
                child: AppliancesDecorHomePage(),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // 1. Compact Immersive Hero Header present; NO large CTA; compact discovery icon present
        expect(
          find.byKey(const Key('appliances_immersive_hero_sliver')),
          findsOneWidget,
        );
        expect(find.byKey(const Key('appliances_hero_cta')), findsNothing);
        expect(
          find.byKey(const Key('appliances_discovery_button')),
          findsOneWidget,
        );

        // 2. Store Stories Rail present
        expect(
          find.byKey(const Key('appliances_store_stories_rail')),
          findsOneWidget,
        );
        expect(find.text('اكتشف المتاجر'), findsOneWidget);

        // 3. Compact Filter Rail present
        expect(
          find.byKey(const Key('appliances_compact_filter_rail')),
          findsOneWidget,
        );

        // 4. Scroll down to collapse Hero & reveal Masonry Discovery Feed
        await tester.drag(
          find.byType(CustomScrollView),
          const Offset(0, -320),
        );
        await tester.pumpAndSettle();

        // AppBar stays pinned after collapse
        expect(find.byKey(const Key('appliances_home_app_bar')), findsOneWidget);
        expect(find.text('اكتشف منتجات تستاهل تشوفها'), findsOneWidget);
        expect(
          find.byKey(const Key('discovery_masonry_grid')),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
      },
    );
  });
}
