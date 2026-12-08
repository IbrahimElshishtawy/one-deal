import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:market_space/features/live_viewings/application/providers/live_viewings_providers.dart';
import 'package:market_space/features/live_viewings/data/repositories/live_viewings_repository.dart';
import 'package:market_space/features/live_viewings/domain/models/property_viewing_models.dart';
import 'package:market_space/features/live_viewings/presentation/widgets/viewing_card_widget.dart';
import 'package:market_space/features/live_viewings/presentation/widgets/viewing_category_tabs_widget.dart';
import 'package:market_space/features/live_viewings/presentation/widgets/viewing_status_badge_widget.dart';

class _FakeLiveViewingsRepository implements LiveViewingsRepository {
  final List<PropertyViewingEntity> items;
  final bool shouldThrow;

  _FakeLiveViewingsRepository({this.items = const [], this.shouldThrow = false});

  @override
  Future<PaginatedViewingsResponse> listViewings(
    ViewingFilterState filter, {
    int page = 1,
    int limit = 20,
  }) async {
    if (shouldThrow) throw Exception('Network error');
    return PaginatedViewingsResponse(
      items: items,
      pagination: ViewingsPagination(
        total: items.length,
        page: page,
        limit: limit,
        totalPages: 1,
      ),
    );
  }

  @override
  Future<PropertyViewingEntity> getViewingById(String id) async => items.first;

  @override
  Future<PropertyViewingEntity> createViewing(CreateViewingRequest request) async =>
      items.first;

  @override
  Future<PropertyViewingEntity> updateViewing(
    String id,
    UpdateViewingRequest request,
  ) async =>
      items.first;

  @override
  Future<PropertyViewingEntity> cancelViewing(String id, {String? reason}) async =>
      items.first;

  @override
  Future<Map<String, dynamic>> bookViewing(String id, {String? notes}) async =>
      {'availableSlots': 4};

  @override
  Future<Map<String, dynamic>> cancelBooking(String id, {String? reason}) async =>
      {'availableSlots': 5};

  @override
  Future<ViewingBookingsListResponse> getViewingBookings(String id) async =>
      const ViewingBookingsListResponse(
        viewingId: 'v-1',
        propertyId: 'p-1',
        title: 'Test',
        capacity: 5,
        availableSlots: 4,
        status: PropertyViewingStatus.scheduled,
        items: [],
      );

  @override
  Future<SellerViewingsResponse> getSellerViewings({
    int page = 1,
    int limit = 20,
    String? status,
    String? searchQuery,
  }) async =>
      SellerViewingsResponse(
        items: items,
        pagination: const ViewingsPagination(total: 1, page: 1, limit: 20, totalPages: 1),
        summary: const SellerViewingsSummary(
          totalViewings: 1,
          upcomingCount: 1,
          todayCount: 0,
          totalConfirmedBookings: 2,
        ),
      );

  @override
  Future<List<MyBookedViewingItem>> getMyBookedViewings({
    int page = 1,
    int limit = 20,
  }) async =>
      const [];

  @override
  Future<void> reportViewing(
    String id, {
    required String reason,
    String? details,
  }) async {}
}

PropertyViewingEntity _sampleViewing() {
  final futureStart = DateTime.now().add(const Duration(days: 2));
  final futureEnd = futureStart.add(const Duration(hours: 2));
  return PropertyViewingEntity(
    id: 'v-100',
    propertyId: 'prop-999',
    sellerId: 'seller-1',
    sellerAccountId: 'acc-1',
    title: 'معاينة مفتوحة لشقة بالتجمع الخامس',
    description: 'معاينة حية مع البائع',
    viewingType: PropertyViewingType.physical,
    scheduledDate: '2027-06-15',
    startTime: '14:00',
    endTime: '16:00',
    startsAt: futureStart,
    endsAt: futureEnd,
    location: 'التجمع الخامس، القاهرة الجديدة',
    capacity: 10,
    availableSlots: 4,
    bookedCount: 6,
    status: PropertyViewingStatus.scheduled,
    createdAt: DateTime.now(),
    updatedAt: DateTime.now(),
    property: const ViewingPropertySummary(
      id: 'prop-999',
      title: 'شقة 180م بالتجمع الخامس',
      price: 4500000,
      currency: 'EGP',
      listingKind: 'sale',
      location: 'التجمع الخامس',
    ),
    seller: const ViewingSellerSummary(
      id: 'seller-1',
      accountId: 'acc-1',
      name: 'شركة ديل وان العقارية',
      isVerified: true,
    ),
  );
}

void main() {
  group('LiveViewingsController & Models', () {
    test('loads viewings and transitions through loading -> success', () async {
      final repo = _FakeLiveViewingsRepository(items: [_sampleViewing()]);
      final container = ProviderContainer(
        overrides: [liveViewingsRepositoryProvider.overrideWithValue(repo)],
      );
      addTearDown(container.dispose);

      final ctrl = container.read(liveViewingsControllerProvider.notifier);
      expect(
        container.read(liveViewingsControllerProvider).status,
        LiveViewingsLoadStatus.initial,
      );

      await ctrl.loadInitial();
      final state = container.read(liveViewingsControllerProvider);
      expect(state.status, LiveViewingsLoadStatus.success);
      expect(state.items.length, 1);
      expect(state.items.first.propertyId, 'prop-999');
    });

    test('transitions to empty state when no viewings returned', () async {
      final repo = _FakeLiveViewingsRepository(items: const []);
      final container = ProviderContainer(
        overrides: [liveViewingsRepositoryProvider.overrideWithValue(repo)],
      );
      addTearDown(container.dispose);

      await container.read(liveViewingsControllerProvider.notifier).loadInitial();
      expect(
        container.read(liveViewingsControllerProvider).status,
        LiveViewingsLoadStatus.empty,
      );
    });

    test('transitions to error state when backend fails', () async {
      final repo = _FakeLiveViewingsRepository(shouldThrow: true);
      final container = ProviderContainer(
        overrides: [liveViewingsRepositoryProvider.overrideWithValue(repo)],
      );
      addTearDown(container.dispose);

      await container.read(liveViewingsControllerProvider.notifier).loadInitial();
      expect(
        container.read(liveViewingsControllerProvider).status,
        LiveViewingsLoadStatus.error,
      );
    });
  });

  group('Reusable Live Viewings Widgets', () {
    testWidgets('ViewingCardWidget renders title, property, slots, and callbacks',
        (tester) async {
      var tapped = false;
      var openedProperty = false;
      final viewing = _sampleViewing();

      await tester.pumpWidget(
        MaterialApp(
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: Scaffold(
              body: SingleChildScrollView(
                child: ViewingCardWidget(
                  viewing: viewing,
                  isArabic: true,
                  onTap: () => tapped = true,
                  onOpenProperty: () => openedProperty = true,
                ),
              ),
            ),
          ),
        ),
      );

      expect(find.text('معاينة مفتوحة لشقة بالتجمع الخامس'), findsOneWidget);
      expect(find.text('شقة 180م بالتجمع الخامس'), findsOneWidget);
      expect(find.text('متبقي 4 من 10'), findsOneWidget);

      await tester.tap(find.text('عرض العقار'));
      expect(openedProperty, isTrue);

      await tester.tap(find.text('تفاصيل المعاينة'));
      expect(tapped, isTrue);
    });

    testWidgets('ViewingCategoryTabsWidget switches timeframe tab',
        (tester) async {
      ViewingTimeframeTab selected = ViewingTimeframeTab.upcoming;
      await tester.pumpWidget(
        MaterialApp(
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: Scaffold(
              body: ViewingCategoryTabsWidget(
                selectedTab: selected,
                isArabic: true,
                onSelectTab: (tab) => selected = tab,
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('اليوم'));
      expect(selected, ViewingTimeframeTab.today);
    });

    testWidgets('ViewingStatusBadgeWidget renders Arabic label', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: ViewingStatusBadgeWidget(
              status: PropertyViewingStatus.live,
              isArabic: true,
            ),
          ),
        ),
      );

      expect(find.text('مباشر الآن'), findsOneWidget);
    });
  });
}
