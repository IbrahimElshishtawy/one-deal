import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:market_space/core/providers/core_providers.dart';
import 'package:market_space/core/security/session_state.dart';
import 'package:market_space/features/activity_hub/application/providers/bookings_provider.dart';
import 'package:market_space/features/activity_hub/domain/entities/booking_entity.dart';
import 'package:market_space/features/activity_hub/domain/repositories/bookings_repository.dart';
import 'package:market_space/features/services_engineering/domain/entities/services_home_entities.dart';
import 'package:market_space/features/services_engineering/presentation/pages/buyer/urgent_home_service_flow_page.dart';
import 'package:market_space/features/services_engineering/presentation/providers/services_home_providers.dart';

class _FakeBookingsRepo implements BookingsRepository {
  final bool shouldFail;
  final Completer<BookingEntity>? pendingCompleter;
  final List<CreateBookingPayload> capturedPayloads = [];

  _FakeBookingsRepo({this.shouldFail = false, this.pendingCompleter});

  @override
  bool get isBackendSupported => true;

  @override
  Future<List<BookingEntity>> getBookings() async => const [];

  @override
  Future<BookingEntity> createBooking(CreateBookingPayload payload) async {
    capturedPayloads.add(payload);
    if (pendingCompleter != null) return pendingCompleter!.future;
    if (shouldFail) throw Exception('Server 500 error');
    return BookingEntity(
      id: 'bk-real-9001',
      title: payload.title,
      providerName: payload.providerName,
      category: payload.category,
      type: payload.type,
      status: BookingStatus.pending,
      rawStatus: 'PENDING',
      bookingDate: payload.date,
      bookingTime: payload.timeSlot,
      address: payload.address,
      notes: payload.notes,
    );
  }

  @override
  Future<void> cancelBooking(String bookingId) async {}

  @override
  Future<BookingEntity> updateBookingStatus(
    String bookingId,
    String status,
  ) async =>
      throw UnimplementedError();
}

void main() {
  const providerId = '11111111-1111-1111-1111-111111111111';
  const fakeFeed = ServicesHomeFeed(
    banners: [],
    urgentOptions: [],
    providers: [
      VerifiedServiceProvider(
        id: providerId,
        name: 'مهندس أحمد للسباكة',
        slug: 'eng-ahmed',
        specialtyAr: 'سباكة',
        rating: 4.9,
        completedJobs: 24,
        isVerified: true,
      ),
    ],
    categories: [],
    popularServices: [],
  );

  List<Override> buildOverrides(
    _FakeBookingsRepo repo, {
    ServicesHomeFeed feed = fakeFeed,
  }) =>
      [
        servicesHomeFeedProvider.overrideWith((ref) async => feed),
        bookingsRepositoryProvider.overrideWithValue(repo),
        sessionProvider.overrideWith(_AuthedSessionNotifier.new),
      ];

  testWidgets('1. Supports all 3 services (plumbing, electrical, ac) and exact BookingType + providerAccountId submission', (tester) async {
    final repo = _FakeBookingsRepo();

    await tester.pumpWidget(
      ProviderScope(
        overrides: buildOverrides(repo),
        child: const MaterialApp(
          home: UrgentHomeServiceFlowPage(initialServiceType: 'electrical'),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Electrical problems shown initially
    expect(find.text('انقطاع الكهرباء'), findsOneWidget);

    // Switch to AC
    await tester.tap(find.text('صيانة تكييف'));
    await tester.pumpAndSettle();
    expect(find.text('التكييف لا يبرد'), findsOneWidget);

    // Step 1 -> Step 2
    await tester.tap(find.text('التالي'));
    await tester.pumpAndSettle();

    // Fill address & pick provider
    await tester.enterText(find.byType(TextField).first, 'المعادي، القاهرة');
    await tester.tap(find.text('مهندس أحمد للسباكة'));
    await tester.pumpAndSettle();

    // Step 2 -> Step 3
    await tester.tap(find.text('التالي'));
    await tester.pumpAndSettle();
    expect(find.text('مراجعة وتأكيد الطلب'), findsOneWidget);

    // Confirm booking -> calls real BookingsRepository with airConditioning & providerAccountId
    await tester.tap(find.text('تأكيد الحجز'));
    await tester.pumpAndSettle();

    expect(repo.capturedPayloads, hasLength(1));
    expect(repo.capturedPayloads.first.type, BookingType.airConditioning);
    expect(repo.capturedPayloads.first.providerAccountId, providerId);
    expect(find.text('bk-real-9001'), findsOneWidget);
    expect(find.text('متابعة الطلب'), findsOneWidget);
    expect(find.text('محادثة مقدم الخدمة'), findsOneWidget);
  });

  testWidgets('2. Surfaces API failure cleanly without showing success screen', (tester) async {
    final repo = _FakeBookingsRepo(shouldFail: true);

    await tester.pumpWidget(
      ProviderScope(
        overrides: buildOverrides(repo),
        child: const MaterialApp(
          home: UrgentHomeServiceFlowPage(initialServiceType: 'plumbing'),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('التالي'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'مدينة نصر');
    await tester.tap(find.text('مهندس أحمد للسباكة'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('التالي'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('تأكيد الحجز'));
    await tester.pumpAndSettle();

    expect(find.textContaining('تعذر تأكيد الحجز'), findsOneWidget);
    expect(find.text('bk-real-9001'), findsNothing);
  });

  testWidgets('3. Handles empty providers list and blocks progression without provider', (tester) async {
    final repo = _FakeBookingsRepo();
    const emptyFeed = ServicesHomeFeed(
      banners: [],
      urgentOptions: [],
      providers: [],
      categories: [],
      popularServices: [],
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: buildOverrides(repo, feed: emptyFeed),
        child: const MaterialApp(
          home: UrgentHomeServiceFlowPage(initialServiceType: 'plumbing'),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('التالي'));
    await tester.pumpAndSettle();
    expect(find.text('لا يوجد مقدمو خدمة متاحون حالياً في منطقتك.'), findsOneWidget);

    await tester.enterText(find.byType(TextField).first, 'المعادي');
    await tester.tap(find.text('التالي'));
    await tester.pumpAndSettle();
    expect(find.text('يرجى اختيار مقدم خدمة من القائمة.'), findsOneWidget);
  });

  testWidgets('4. Prevents duplicate submissions while booking request is in flight', (tester) async {
    final completer = Completer<BookingEntity>();
    final repo = _FakeBookingsRepo(pendingCompleter: completer);

    await tester.pumpWidget(
      ProviderScope(
        overrides: buildOverrides(repo),
        child: const MaterialApp(
          home: UrgentHomeServiceFlowPage(initialServiceType: 'plumbing'),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('التالي'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'المعادي');
    await tester.tap(find.text('مهندس أحمد للسباكة'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('التالي'));
    await tester.pumpAndSettle();

    // Rapid double tap on confirm button
    await tester.tap(find.text('تأكيد الحجز'));
    await tester.pump();
    await tester.tap(find.text('جاري تأكيد الحجز...'));
    await tester.pump();

    expect(repo.capturedPayloads, hasLength(1));

    completer.complete(
      BookingEntity(
        id: 'bk-real-9002',
        title: 'سباك فوري',
        providerName: 'مهندس أحمد للسباكة',
        category: BookingCategory.servicesEngineering,
        type: BookingType.plumbing,
        status: BookingStatus.pending,
        rawStatus: 'PENDING',
        bookingDate: DateTime.now().add(const Duration(days: 1)),
        bookingTime: '12:00',
        address: 'المعادي',
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('bk-real-9002'), findsOneWidget);
  });
}

class _AuthedSessionNotifier extends SessionNotifier {
  @override
  SessionState build() => const SessionState(
        status: SessionStatus.authenticated,
        userId: 'user-1',
      );
}
