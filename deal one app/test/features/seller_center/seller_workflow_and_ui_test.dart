import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:market_space/core/providers/core_providers.dart';
import 'package:market_space/core/storage/secure_storage_service.dart';
import 'package:market_space/core/theme/app_theme_data.dart';
import 'package:market_space/features/seller_center/application/providers/seller_center_providers.dart';
import 'package:market_space/features/seller_center/domain/entities/my_ads_models.dart';
import 'package:market_space/features/seller_center/domain/entities/seller_center_entities.dart';
import 'package:market_space/features/seller_center/domain/repositories/seller_center_repository.dart';
import 'package:market_space/features/seller_center/presentation/pages/seller_center_page.dart';
import 'package:market_space/features/seller_verification/application/providers/seller_verification_providers.dart';
import 'package:market_space/features/seller_verification/domain/entities/seller_verification_entities.dart';
import 'package:market_space/features/seller_verification/domain/enums/seller_verification_enums.dart';

class _FakeSecureStorageService implements SecureStorageService {
  final Map<String, String> _store = {};

  @override
  Future<bool> containsKey(String key) async => _store.containsKey(key);

  @override
  Future<void> delete(String key) async => _store.remove(key);

  @override
  Future<void> deleteAll() async => _store.clear();

  @override
  Future<String?> read(String key) async => _store[key];

  @override
  Future<void> write(String key, String value) async => _store[key] = value;
}

class _FakeSellerCenterRepository implements SellerCenterRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);

  final String sellerLabel;
  int dashboardCalls = 0;

  _FakeSellerCenterRepository({this.sellerLabel = 'Seller 01'});

  @override
  Future<SellerDashboardEntity> getDashboard({String? categorySlug}) async {
    dashboardCalls++;
    return SellerDashboardEntity.fromJson({
      'summary': {
        'totalAds': 5,
        'activeAds': 3,
        'pendingAds': 1,
        'rejectedAds': 0,
        'totalViews': 420,
        'totalFavorites': 18,
        'pendingInquiries': 2,
        'completedDealsCount': 4,
      },
      'topListings': [
        {
          'id': 'listing-1',
          'title': '$sellerLabel Luxury Villa',
          'price': 4500000,
          'currency': 'EGP',
          'listingKind': 'sale',
          'moderationStatus': 'approved',
          'publicationStatus': 'published',
          'availabilityStatus': 'available',
          'categorySlug': 'real-estate',
          'categoryNameAr': 'العقارات',
          'categoryNameEn': 'Real Estate',
          'viewsCount': 210,
          'favoritesCount': 12,
          'contactRevealsCount': 5,
          'inquiriesCount': 3,
        },
      ],
      'recentConversations': <dynamic>[],
      'recentActivities': <dynamic>[],
    });
  }

  @override
  Future<SellerAnalyticsEntity> getAnalytics({String? categorySlug, String range = '30d'}) async {
    return const SellerAnalyticsEntity(
      range: '30d',
      totalAds: 5,
      activeAds: 3,
      totalViews: 420,
      totalFavorites: 18,
      customerInquiries: 6,
      conversationsCount: 4,
      completedSellerReportedDeals: 4,
      responseRatePercent: 95,
      dailySeries: [
        SellerDailyPoint(date: '2026-11-28', inquiries: 2, deals: 1),
        SellerDailyPoint(date: '2026-11-29', inquiries: 3, deals: 0),
      ],
      topPerformingAds: [],
    );
  }

  @override
  Future<SellerInteractionsResultEntity> getInteractions({String? categorySlug, 
    String? listingId,
    String? type,
    int page = 1,
    int limit = 20,
  }) async {
    return const SellerInteractionsResultEntity(
      views: 420,
      favorites: 18,
      inquiries: 6,
      contactRequests: 4,
      bookings: 1,
      items: [],
      total: 0,
    );
  }

  @override
  Future<List<SellerInboxConversationEntity>> getSellerConversations({String? categorySlug, 
    String? listingId,
    String? search,
    bool unreadOnly = false,
    int page = 1,
    int limit = 20,
  }) async {
    return const [];
  }

  @override
  Future<List<SellerDealEntity>> getDeals({String? categorySlug, 
    SellerDealStatus? status,
    String? search,
    int page = 1,
    int limit = 20,
  }) async {
    return const [];
  }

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
    return (items: const <SellerListingItemEntity>[], total: 0, totalPages: 1);
  }

  @override
  Future<SellerListingDetailEntity> getSellerListingDetail(String listingId) =>
      throw UnimplementedError();

  @override
  Future<MyAdsStatusCounts> getSellerListingsStats({String? categorySlug}) async =>
      const MyAdsStatusCounts();

  @override
  Future<ListingAnalyticsEntity> getListingAnalytics(String listingId) =>
      throw UnimplementedError();

  @override
  Future<String> duplicateListingAsDraft(String listingId) =>
      throw UnimplementedError();

  @override
  Future<void> renewListing(String listingId) => throw UnimplementedError();

  @override
  Future<({int succeeded, int failed})> bulkListingAction({
    required String action,
    required List<String> listingIds,
  }) => throw UnimplementedError();

  @override
  Future<void> updateListingPublicationStatus(
    String listingId,
    String status,
  ) => throw UnimplementedError();

  @override
  Future<void> updateListingAvailability(
    String listingId,
    String availability,
  ) => throw UnimplementedError();

  @override
  Future<void> submitListingForModeration(String listingId) =>
      throw UnimplementedError();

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
  }) => throw UnimplementedError();

  @override
  Future<void> deleteListing(String listingId) => throw UnimplementedError();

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
}

VerificationStatusSnapshot _approvedSnapshot(String userId) {
  return VerificationStatusSnapshot(
    userId: userId,
    sellerStatus: VerificationStatus.approved,
    sellerType: SellerType.individual,
    verificationTier: VerificationTier.identityVerified,
    capabilities: const SellerCapabilitiesEntity(
      canBuy: true,
      canCreateListing: true,
      canManageListing: true,
      canAccessSellerDashboard: true,
      canSubmitSellerApplication: false,
      canUpgradeToBusiness: true,
    ),
  );
}

VerificationStatusSnapshot _buyerSnapshot(String userId) {
  return VerificationStatusSnapshot(
    userId: userId,
    sellerStatus: VerificationStatus.notSubmitted,
    capabilities: const SellerCapabilitiesEntity(
      canBuy: true,
      canCreateListing: false,
      canManageListing: false,
      canAccessSellerDashboard: false,
      canSubmitSellerApplication: true,
      canUpgradeToBusiness: false,
    ),
  );
}

void main() {
  group('Seller Center Workflow & UI Tests', () {
    testWidgets(
      'Test A & B: Approved seller opens Seller Center in Arabic RTL + Dark & Light themes with no overflow or conversion loop',
      (tester) async {
        final repo = _FakeSellerCenterRepository(sellerLabel: 'Seller 01');
        var statusFetchCount = 0;

        for (final brightness in [Brightness.light, Brightness.dark]) {
          await tester.pumpWidget(
            ProviderScope(
              key: ValueKey(brightness),
              overrides: [
                sellerCenterRepositoryProvider.overrideWithValue(repo),
                sellerVerificationBadgeProvider.overrideWith((ref) async {
                  statusFetchCount++;
                  return _approvedSnapshot('seller-01');
                }),
              ],
              child: MaterialApp(
                theme: AppThemeData.lightTheme,
                darkTheme: AppThemeData.darkTheme,
                themeMode: brightness == Brightness.dark
                    ? ThemeMode.dark
                    : ThemeMode.light,
                home: const Directionality(
                  textDirection: TextDirection.rtl,
                  child: SellerCenterPage(),
                ),
              ),
            ),
          );

          await tester.pumpAndSettle();

          expect(find.text('مركز البائع'), findsOneWidget);
          expect(find.text('لوحة التحكم'), findsOneWidget);
          expect(find.text('إعلاناتي'), findsOneWidget);
          expect(find.text('3 / 5'), findsOneWidget);
          await tester.scrollUntilVisible(
            find.text('Seller 01 Luxury Villa'),
            150,
            scrollable: find.byType(Scrollable).last,
          );
          expect(find.text('Seller 01 Luxury Villa'), findsOneWidget);

          // Navigate to Sales CRM & Analytics tabs without crashes or overflow
          final crmTab = find.descendant(
            of: find.byType(TabBar),
            matching: find.text('سجل المبيعات'),
          );
          await tester.ensureVisible(crmTab);
          await tester.pumpAndSettle();
          await tester.tap(crmTab);
          await tester.pumpAndSettle();
          expect(
            find.textContaining('سجل المبيعات (CRM) يُدار يدوياً'),
            findsOneWidget,
          );

          final analyticsTab = find.descendant(
            of: find.byType(TabBar),
            matching: find.text('التحليلات'),
          );
          await tester.ensureVisible(analyticsTab);
          await tester.pumpAndSettle();
          await tester.tap(analyticsTab);
          await tester.pumpAndSettle();
          expect(find.text('نشاط الاستفسارات والصفقات اليومي'), findsOneWidget);
        }

        expect(statusFetchCount, 2); // 1 per mount, zero loops
      },
    );

    test(
      'Test D: Account switching isolates seller data and gates Buyer 01',
      () async {
        final sellerRepo = _FakeSellerCenterRepository(
          sellerLabel: 'Seller 01',
        );
        final container = ProviderContainer(
          overrides: [
            secureStorageServiceProvider.overrideWithValue(
              _FakeSecureStorageService(),
            ),
            sellerCenterRepositoryProvider.overrideWithValue(sellerRepo),
            sellerVerificationBadgeProvider.overrideWith((ref) async {
              final s = ref.watch(sessionProvider);
              if (!s.isAuthenticated) return null;
              if (s.userId == 'seller-01') {
                return _approvedSnapshot('seller-01');
              }
              return _buyerSnapshot(s.userId ?? 'buyer-01');
            }),
          ],
        );
        addTearDown(container.dispose);

        // 1. Login as Seller 01
        container
            .read(sessionProvider.notifier)
            .setAuthenticated(userId: 'seller-01', displayName: 'Seller 01');
        await container.read(sellerVerificationBadgeProvider.future);
        expect(container.read(hasSellerCenterAccessProvider), isTrue);

        // 2. Logout & Login as Buyer 01
        container
            .read(sessionProvider.notifier)
            .setAuthenticated(userId: 'buyer-01', displayName: 'Buyer 01');
        await container.read(sellerVerificationBadgeProvider.future);
        expect(container.read(hasSellerCenterAccessProvider), isFalse);

        // 3. Login again as Seller 01
        container
            .read(sessionProvider.notifier)
            .setAuthenticated(userId: 'seller-01', displayName: 'Seller 01');
        await container.read(sellerVerificationBadgeProvider.future);
        expect(container.read(hasSellerCenterAccessProvider), isTrue);
      },
    );

    testWidgets(
      'Test E: Network failure shows error state with Retry and does NOT revert role to Buyer',
      (tester) async {
        var shouldFail = true;

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              sellerCenterRepositoryProvider.overrideWithValue(
                _FakeSellerCenterRepository(),
              ),
              sellerVerificationBadgeProvider.overrideWith((ref) async {
                if (shouldFail) {
                  throw Exception('Network timeout');
                }
                return _approvedSnapshot('seller-01');
              }),
            ],
            child: const MaterialApp(
              home: Directionality(
                textDirection: TextDirection.rtl,
                child: SellerCenterPage(),
              ),
            ),
          ),
        );

        await tester.pumpAndSettle();

        // Must show error state — NOT the "Become a Verified Seller" buyer gate!
        expect(find.text('توثيق حساب البائع'), findsNothing);
        expect(find.byIcon(Icons.refresh_rounded), findsWidgets);

        // Recover network & tap retry
        shouldFail = false;
        await tester.tap(find.byType(ElevatedButton).first);
        await tester.pumpAndSettle();

        expect(find.text('لوحة التحكم'), findsOneWidget);
        expect(find.text('Seller 01 Luxury Villa'), findsOneWidget);
      },
    );
  });
}
