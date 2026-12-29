import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:market_space/app/app_localization.dart';
import 'package:market_space/core/providers/core_providers.dart';
import 'package:market_space/core/storage/preferences_service.dart';
import 'package:market_space/core/theme/app_theme_data.dart';
import 'package:market_space/features/activity_hub/application/providers/activity_hub_provider.dart';
import 'package:market_space/features/activity_hub/application/providers/bookings_provider.dart';
import 'package:market_space/features/activity_hub/application/providers/cart_provider.dart';
import 'package:market_space/features/activity_hub/application/providers/rfq_provider.dart';
import 'package:market_space/features/activity_hub/domain/entities/activity_hub_tab.dart';
import 'package:market_space/features/activity_hub/domain/entities/booking_entity.dart';
import 'package:market_space/features/activity_hub/domain/entities/cart_item_entity.dart';
import 'package:market_space/features/activity_hub/domain/entities/rfq_entity.dart';
import 'package:market_space/features/activity_hub/domain/repositories/bookings_repository.dart';
import 'package:market_space/features/activity_hub/domain/repositories/rfq_repository.dart';
import 'package:market_space/features/activity_hub/presentation/pages/activity_hub_page.dart';
import 'package:market_space/features/activity_hub/presentation/widgets/activity_summary_section.dart';
import 'package:market_space/features/activity_hub/presentation/widgets/bookings/booking_card.dart';
import 'package:market_space/features/activity_hub/presentation/widgets/rfq/rfq_request_card.dart';
import 'package:market_space/features/favorites/domain/entities/favorite_entity.dart';
import 'package:market_space/features/favorites/domain/repositories/favorites_repository.dart';
import 'package:market_space/features/favorites/presentation/providers/favorites_providers.dart';
import 'package:market_space/features/purchase_requests/application/providers/purchase_requests_providers.dart';
import 'package:market_space/features/purchase_requests/domain/entities/purchase_request_entity.dart';

class _TestFavoritesRepo implements FavoritesRepository {
  final List<FavoriteItem> items;
  _TestFavoritesRepo(this.items);

  @override
  Future<void> addFavorite(String listingId) async {}

  @override
  Future<List<FavoriteItem>> getMyFavorites() async => items;

  @override
  Future<void> removeFavorite(String listingId) async {
    items.removeWhere((e) => e.listing.id == listingId);
  }

  @override
  Future<FavoriteToggleResult> toggleFavorite(String listingId) async {
    items.removeWhere((e) => e.listing.id == listingId);
    return const FavoriteToggleResult(success: true, isFavorite: false);
  }
}

class _TestBookingsRepo implements BookingsRepository {
  final List<BookingEntity> items;
  @override
  bool get isBackendSupported => true;

  _TestBookingsRepo(this.items);

  @override
  Future<void> cancelBooking(String bookingId) async {}

  @override
  Future<BookingEntity> createBooking(CreateBookingPayload payload) async {
    throw UnimplementedError();
  }

  @override
  Future<List<BookingEntity>> getBookings() async => items;

  @override
  Future<BookingEntity> updateBookingStatus(String bookingId, String status) =>
      throw UnimplementedError();
}

class _TestRfqRepo implements RfqRepository {
  final List<RfqRequestEntity> items;
  @override
  bool get isBackendSupported => true;

  _TestRfqRepo(this.items);

  @override
  Future<void> acceptQuotation(String rfqId, String quotationId) async {}

  @override
  Future<RfqRequestEntity> createRfq(CreateRfqPayload payload) async {
    throw UnimplementedError();
  }

  @override
  Future<RfqRequestEntity> getRfqById(String rfqId) async {
    return items.firstWhere((e) => e.id == rfqId);
  }

  @override
  Future<RfqRequestEntity> updateRfq(
    String rfqId,
    UpdateRfqPayload payload,
  ) async {
    throw UnimplementedError();
  }

  @override
  Future<List<RfqRequestEntity>> getMyRfqs() async => items;

  @override
  Future<void> rejectQuotation(String rfqId, String quotationId) async {}
}

class _StubBuyerPurchaseRequestsNotifier extends BuyerPurchaseRequestsNotifier {
  _StubBuyerPurchaseRequestsNotifier(List<PurchaseRequestEntity> items)
    : super(null) {
    state = AsyncValue.data(items);
  }
}

class _StubSellerPurchaseRequestsNotifier
    extends SellerPurchaseRequestsNotifier {
  _StubSellerPurchaseRequestsNotifier(List<PurchaseRequestEntity> items)
    : super(null) {
    state = AsyncValue.data(items);
  }
}

Widget _wrapApp({
  required Widget child,
  required InMemoryPreferencesService prefs,
  Locale locale = const Locale('en'),
  ThemeMode themeMode = ThemeMode.dark,
  List<Override> overrides = const [],
}) {
  return ProviderScope(
    overrides: [
      preferencesServiceProvider.overrideWithValue(prefs),
      ...overrides,
    ],
    child: MaterialApp(
      locale: locale,
      themeMode: themeMode,
      theme: AppThemeData.lightTheme,
      darkTheme: AppThemeData.darkTheme,
      localizationsDelegates: AppLocalization.localizationsDelegates,
      supportedLocales: AppLocalization.supportedLocales,
      home: child,
    ),
  );
}

void main() {
  testWidgets(
    'ActivityHubPage switches 4 unified tabs & renders Arabic RTL + Dark Mode without duplicated summary row',
    (tester) async {
      final prefs = InMemoryPreferencesService();
      final favRepo = _TestFavoritesRepo([]);
      final bookingsRepo = _TestBookingsRepo([]);
      final rfqRepo = _TestRfqRepo([]);

      await tester.pumpWidget(
        _wrapApp(
          prefs: prefs,
          locale: const Locale('ar'),
          themeMode: ThemeMode.dark,
          overrides: [
            favoritesRepositoryProvider.overrideWithValue(favRepo),
            bookingsRepositoryProvider.overrideWithValue(bookingsRepo),
            rfqRepositoryProvider.overrideWithValue(rfqRepo),
          ],
          child: const ActivityHubPage(initialTab: ActivityHubTab.cart),
        ),
      );
      await tester.pumpAndSettle();

      // Compact title, no duplicated summary stats row, no Buyer/Seller switch for non-seller
      expect(find.text('مركز النشاط'), findsOneWidget);
      expect(find.byType(ActivitySummarySection), findsNothing);
      expect(find.byKey(const Key('activity_hub_role_switch')), findsNothing);
      expect(find.text('السلة فارغة'), findsOneWidget);
      expect(find.text('تصفح المنتجات'), findsOneWidget);

      // Switch to Price Requests (RFQ) tab
      await tester.tap(find.byKey(const Key('activity_tab_rfq')));
      await tester.pumpAndSettle();
      expect(find.text('لا توجد طلبات تسعير حالياً'), findsOneWidget);
      expect(find.text('اطلب عرض سعر'), findsOneWidget);

      // Switch to Reservations (Bookings) tab
      await tester.tap(find.byKey(const Key('activity_tab_bookings')));
      await tester.pumpAndSettle();
      expect(find.text('لا توجد حجوزات حالياً'), findsOneWidget);
      expect(find.text('استكشف الخدمات'), findsOneWidget);

      // Switch to Negotiations tab
      await tester.tap(find.byKey(const Key('activity_tab_purchaseRequests')));
      await tester.pumpAndSettle();
      expect(find.text('لا توجد مفاوضات حالياً'), findsOneWidget);
      expect(find.text('تصفح العروض'), findsOneWidget);
    },
  );

  testWidgets(
    'Buyer/Seller switch is shown for sellers and changes real displayed data',
    (tester) async {
      final prefs = InMemoryPreferencesService();
      final favRepo = _TestFavoritesRepo([]);
      final buyerBookingsRepo = _TestBookingsRepo([
        BookingEntity(
          id: 'b-buyer-1',
          listingId: 'l1',
          title: 'Buyer Villa Viewing',
          providerName: 'Nile Realty',
          category: BookingCategory.realEstate,
          type: BookingType.propertyViewing,
          address: 'New Cairo',
          status: BookingStatus.pending,
          rawStatus: 'pending',
          referenceCode: 'BK-100',
        ),
      ]);
      final sellerBookingsRepo = _TestBookingsRepo([
        BookingEntity(
          id: 'b-seller-1',
          listingId: 'l2',
          title: 'Incoming Customer AC Service',
          providerName: 'Customer Ahmed',
          category: BookingCategory.servicesEngineering,
          type: BookingType.airConditioning,
          address: 'Maadi',
          status: BookingStatus.confirmed,
          rawStatus: 'confirmed',
          referenceCode: 'BK-900',
        ),
      ]);

      await tester.pumpWidget(
        _wrapApp(
          prefs: prefs,
          locale: const Locale('en'),
          themeMode: ThemeMode.dark,
          overrides: [
            canAccessSellerActivityProvider.overrideWithValue(true),
            favoritesRepositoryProvider.overrideWithValue(favRepo),
            bookingsRepositoryProvider.overrideWithValue(buyerBookingsRepo),
            sellerBookingsProvider.overrideWith(
              (ref) => BookingsNotifier(sellerBookingsRepo, role: 'provider'),
            ),
            rfqRepositoryProvider.overrideWithValue(_TestRfqRepo([])),
            sellerRfqProvider.overrideWith(
              (ref) => RfqNotifier(_TestRfqRepo([]), scope: 'open_for_suppliers'),
            ),
          ],
          child: const ActivityHubPage(initialTab: ActivityHubTab.bookings),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('activity_hub_role_switch')), findsOneWidget);
      expect(find.text('Buyer Villa Viewing'), findsOneWidget);
      expect(find.text('Incoming Customer AC Service'), findsNothing);

      // Switch to Seller mode
      await tester.tap(find.byKey(const Key('activity_role_seller')));
      await tester.pumpAndSettle();

      expect(find.text('Incoming Customer AC Service'), findsOneWidget);
      expect(find.text('Buyer Villa Viewing'), findsNothing);
    },
  );

  testWidgets('Search and Status Filter filter loaded records accurately', (
    tester,
  ) async {
    final prefs = InMemoryPreferencesService();
    final bookingsRepo = _TestBookingsRepo([
      BookingEntity(
        id: 'b1',
        listingId: 'l1',
        title: 'AC Maintenance',
        providerName: 'CoolTech',
        category: BookingCategory.servicesEngineering,
        type: BookingType.airConditioning,
        address: 'Nasr City',
        status: BookingStatus.pending,
        rawStatus: 'pending',
        referenceCode: '4021',
      ),
      BookingEntity(
        id: 'b2',
        listingId: 'l2',
        title: 'Villa Viewing',
        providerName: 'Nile Realty',
        category: BookingCategory.realEstate,
        type: BookingType.propertyViewing,
        address: 'New Cairo',
        status: BookingStatus.completed,
        rawStatus: 'completed',
        referenceCode: '4099',
      ),
    ]);

    await tester.pumpWidget(
      _wrapApp(
        prefs: prefs,
        locale: const Locale('en'),
        themeMode: ThemeMode.dark,
        overrides: [
          favoritesRepositoryProvider.overrideWithValue(_TestFavoritesRepo([])),
          bookingsRepositoryProvider.overrideWithValue(bookingsRepo),
          rfqRepositoryProvider.overrideWithValue(_TestRfqRepo([])),
        ],
        child: const ActivityHubPage(initialTab: ActivityHubTab.bookings),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('AC Maintenance'), findsOneWidget);
    expect(find.text('Villa Viewing'), findsOneWidget);
    // Badge count on Reservations tab reflects 2 bookings
    expect(find.byKey(const Key('activity_tab_badge_bookings')), findsOneWidget);

    // Search by reference number
    await tester.enterText(
      find.byKey(const Key('activity_hub_search_field')),
      '4021',
    );
    await tester.pumpAndSettle();
    expect(find.text('AC Maintenance'), findsOneWidget);
    expect(find.text('Villa Viewing'), findsNothing);

    // Clear search
    await tester.tap(find.byKey(const Key('activity_hub_search_clear')));
    await tester.pumpAndSettle();
    expect(find.text('Villa Viewing'), findsOneWidget);

    // Filter by status: Completed
    await tester.tap(find.byKey(const Key('activity_hub_filter_button')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('status_filter_option_completed')));
    await tester.pumpAndSettle();

    expect(find.text('Villa Viewing'), findsOneWidget);
    expect(find.text('AC Maintenance'), findsNothing);
  });

  testWidgets('CartTabView renders item, category chips, increments qty, and confirms remove', (
    tester,
  ) async {
    final prefs = InMemoryPreferencesService();
    final favRepo = _TestFavoritesRepo([]);

    await tester.pumpWidget(
      _wrapApp(
        prefs: prefs,
        locale: const Locale('en'),
        overrides: [favoritesRepositoryProvider.overrideWithValue(favRepo)],
        child: const ActivityHubPage(initialTab: ActivityHubTab.cart),
      ),
    );
    await tester.pumpAndSettle();

    // Add item via CartNotifier
    final element = tester.element(find.byType(ActivityHubPage));
    final container = ProviderScope.containerOf(element);
    await container
        .read(cartProvider.notifier)
        .addItem(
          CartItemEntity(
            id: 'c1',
            listingId: 'l-10',
            title: 'Bosch Washing Machine',
            sellerName: 'Cairo Appliances',
            unitPrice: 12000,
            quantity: 1,
            categorySlug: 'home-appliances',
            sector: MarketplaceSectorCategory.homeAppliances,
            addedAt: DateTime(2026, 11, 20),
          ),
        );
    await tester.pumpAndSettle();

    expect(find.text('Bosch Washing Machine'), findsOneWidget);
    expect(find.text('Seller: Cairo Appliances'), findsOneWidget);
    // Only relevant category chip ("Home Appliances") is shown, not empty categories like "Real Estate"
    expect(find.text('Appliances'), findsOneWidget);
    expect(find.text('Real Estate'), findsNothing);

    // Increment quantity
    await tester.tap(find.byIcon(Icons.add_rounded));
    await tester.pumpAndSettle();
    expect(container.read(cartSummaryProvider).totalQuantity, 2);

    // Tap Remove -> confirm dialog
    await tester.ensureVisible(find.text('Remove'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Remove'));
    await tester.pumpAndSettle();
    expect(find.text('Remove Item'), findsOneWidget);

    await tester.tap(find.widgetWithText(ElevatedButton, 'Remove'));
    await tester.pumpAndSettle();
    expect(find.text('Your cart is empty'), findsOneWidget);
  });

  testWidgets('BookingCard renders compact header, reference, and status badge cleanly', (
    tester,
  ) async {
    final prefs = InMemoryPreferencesService();
    final booking = BookingEntity(
      id: 'b1',
      listingId: 'l1',
      title: 'AC Maintenance',
      providerName: 'CoolTech',
      category: BookingCategory.servicesEngineering,
      type: BookingType.airConditioning,
      bookingDate: DateTime(2026, 12, 5),
      bookingTime: '02:00 PM',
      address: 'Nasr City, Cairo',
      status: BookingStatus.confirmed,
      rawStatus: 'confirmed',
      referenceCode: 'BK-202',
      canCancel: true,
    );

    await tester.pumpWidget(
      _wrapApp(
        prefs: prefs,
        child: Scaffold(body: BookingCard(booking: booking)),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('AC Maintenance'), findsOneWidget);
    expect(find.text('Confirmed'), findsOneWidget);
    expect(find.textContaining('#BK-202'), findsOneWidget);
    expect(find.text('Nasr City, Cairo'), findsOneWidget);
  });

  testWidgets('RfqRequestCard shows lowest quote and expands to compare quotations', (
    tester,
  ) async {
    final prefs = InMemoryPreferencesService();
    final rfq = RfqRequestEntity(
      id: 'r1',
      title: 'Villa Cement Supply',
      referenceNumber: 'RFQ-99',
      submittedAt: DateTime(2026, 11, 15),
      requestedItemsCount: 3,
      materialsSummary: 'Portland Cement',
      quantitySummary: '20 Tons',
      deliveryLocation: 'Sheikh Zayed',
      status: RfqStatus.quoted,
      rawStatus: 'quoted',
      quotations: [
        const RfqQuotationEntity(
          id: 'q1',
          rfqId: 'r1',
          supplierName: 'Delta Materials',
          totalPrice: 68000,
          rawStatus: 'pending',
          canAccept: true,
          canReject: true,
        ),
        const RfqQuotationEntity(
          id: 'q2',
          rfqId: 'r1',
          supplierName: 'Nile Steel',
          totalPrice: 62500,
          rawStatus: 'pending',
          canAccept: true,
          canReject: true,
        ),
      ],
    );

    await tester.pumpWidget(
      _wrapApp(
        prefs: prefs,
        child: Scaffold(
          body: RfqRequestCard(
            rfq: rfq,
            onAcceptQuotation: (_) {},
            onRejectQuotation: (_) {},
            onChatTap: () {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Villa Cement Supply'), findsOneWidget);
    expect(find.text('Quoted'), findsOneWidget);
    expect(find.textContaining('#RFQ-99'), findsOneWidget);
    expect(find.textContaining('62,500'), findsOneWidget);
    expect(find.text('Chat'), findsOneWidget);

    await tester.tap(find.text('Compare Quotations'));
    await tester.pumpAndSettle();

    expect(find.text('Delta Materials'), findsOneWidget);
    expect(find.text('Accept'), findsWidgets);
    expect(find.text('Reject'), findsWidgets);
  });

  testWidgets('Negotiations tab renders real purchase request cards in Buyer & Seller modes', (
    tester,
  ) async {
    final prefs = InMemoryPreferencesService();
    final buyerReq = PurchaseRequestEntity(
      id: 'pr-1',
      reference: 'PR-4021',
      listingId: 'l-1',
      buyerUserId: 'u-1',
      sellerAccountId: 'a-1',
      quantity: 2,
      unitPrice: 7500,
      totalAmount: 15000,
      currency: 'EGP',
      status: PurchaseRequestStatus.pendingSeller,
      listingTitle: 'Samsung Split AC 1.5HP',
      sellerAccountName: 'Cairo Cooling',
      createdAt: DateTime(2026, 12, 1),
    );
    final sellerReq = PurchaseRequestEntity(
      id: 'pr-2',
      reference: 'PR-8800',
      listingId: 'l-2',
      buyerUserId: 'u-2',
      sellerAccountId: 'a-1',
      quantity: 1,
      unitPrice: 12000,
      totalAmount: 12000,
      currency: 'EGP',
      status: PurchaseRequestStatus.pendingSeller,
      listingTitle: 'Bosch Dishwasher',
      buyerName: 'Mohamed Ali',
      createdAt: DateTime(2026, 12, 2),
    );

    await tester.pumpWidget(
      _wrapApp(
        prefs: prefs,
        locale: const Locale('en'),
        themeMode: ThemeMode.dark,
        overrides: [
          canAccessSellerActivityProvider.overrideWithValue(true),
          favoritesRepositoryProvider.overrideWithValue(_TestFavoritesRepo([])),
          bookingsRepositoryProvider.overrideWithValue(_TestBookingsRepo([])),
          sellerBookingsProvider.overrideWith(
            (ref) => BookingsNotifier(_TestBookingsRepo([]), role: 'provider'),
          ),
          rfqRepositoryProvider.overrideWithValue(_TestRfqRepo([])),
          sellerRfqProvider.overrideWith(
            (ref) => RfqNotifier(_TestRfqRepo([]), scope: 'open_for_suppliers'),
          ),
          buyerPurchaseRequestsProvider.overrideWith(
            (ref) => _StubBuyerPurchaseRequestsNotifier([buyerReq]),
          ),
          sellerPurchaseRequestsProvider.overrideWith(
            (ref) => _StubSellerPurchaseRequestsNotifier([sellerReq]),
          ),
        ],
        child: const ActivityHubPage(
          initialTab: ActivityHubTab.purchaseRequests,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Samsung Split AC 1.5HP'), findsOneWidget);
    expect(find.textContaining('#PR-4021'), findsOneWidget);

    await tester.tap(find.byKey(const Key('activity_role_seller')));
    await tester.pumpAndSettle();

    expect(find.text('Bosch Dishwasher'), findsOneWidget);
    expect(find.textContaining('#PR-8800'), findsOneWidget);
    expect(find.text('Accept'), findsOneWidget);
  });

  testWidgets(
    'Responsive & RTL check across 320x568, 360x780, 412x915, and 1024x1366',
    (tester) async {
      final prefs = InMemoryPreferencesService();
      final favRepo = _TestFavoritesRepo([]);
      final bookingsRepo = _TestBookingsRepo([]);
      final rfqRepo = _TestRfqRepo([]);

      for (final size in [
        const Size(320, 568),
        const Size(360, 780),
        const Size(412, 915),
        const Size(1024, 1366),
      ]) {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1.0;

        await tester.pumpWidget(
          _wrapApp(
            prefs: prefs,
            locale: const Locale('ar'),
            themeMode: ThemeMode.dark,
            overrides: [
              canAccessSellerActivityProvider.overrideWithValue(true),
              favoritesRepositoryProvider.overrideWithValue(favRepo),
              bookingsRepositoryProvider.overrideWithValue(bookingsRepo),
              rfqRepositoryProvider.overrideWithValue(rfqRepo),
            ],
            child: const ActivityHubPage(),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      }

      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    },
  );
}
