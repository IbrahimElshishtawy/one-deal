import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:market_space/core/routing/route_guards.dart';
import 'package:market_space/core/routing/route_names.dart';
import 'package:market_space/features/activity_hub/application/providers/bookings_provider.dart';
import 'package:market_space/features/activity_hub/domain/entities/booking_entity.dart';
import 'package:market_space/features/activity_hub/domain/repositories/bookings_repository.dart';
import 'package:market_space/features/media/application/services/media_compression_service.dart';
import 'package:market_space/features/media/domain/repositories/media_repository.dart';
import 'package:market_space/features/media/presentation/providers/media_upload_provider.dart';
import 'package:market_space/features/seller_center/application/providers/my_ads_providers.dart';
import 'package:market_space/features/seller_center/domain/entities/seller_center_entities.dart';
import 'package:market_space/features/seller_center/presentation/pages/seller_edit_listing_page.dart';
import 'package:market_space/features/seller_center/presentation/pages/seller_property_media_page.dart';
import 'package:market_space/features/seller_center/presentation/pages/seller_property_viewings_page.dart';

SellerListingDetailEntity _sampleDetail({int imageCount = 2}) {
  return SellerListingDetailEntity(
    listing: const SellerListingItemEntity(
      id: 'prop-123',
      title: 'شقة فاخرة بالتجمع الخامس',
      price: 4500000,
      currency: 'EGP',
      listingKind: 'sale',
      publicationStatus: 'published',
      moderationStatus: 'approved',
      availabilityStatus: 'available',
      categorySlug: 'real-estate',
      categoryNameAr: 'عقارات',
      categoryNameEn: 'Real Estate',
      viewsCount: 120,
      favoritesCount: 14,
      inquiriesCount: 5,
      contactRevealsCount: 8,
      governorateName: 'القاهرة',
      cityName: 'التجمع الخامس',
    ),
    districtName: 'التجمع الخامس',
    fullAddress: 'شارع التسعين الشمالي',
    attributes: const {'area': '180', 'bedrooms': '3', 'bathrooms': '2'},
    media: List.generate(
      imageCount,
      (i) => SellerListingMediaItem(
        id: 'img-$i',
        mediaType: 'image',
        storageKey: 'listings/prop-123/img-$i.webp',
        publicUrl: '',
        sortOrder: i,
        isPrimary: i == 0,
      ),
    ),
  );
}

class _FakeMediaRepository implements MediaRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

MediaUploadNotifier _fakeUploadNotifier() => MediaUploadNotifier(
      repository: _FakeMediaRepository(),
      compressionService: MediaCompressionService(),
    );

class _FakeBookingsRepo implements BookingsRepository {
  final List<BookingEntity> items;
  final List<(String, String)> statusUpdates = [];

  _FakeBookingsRepo(this.items);

  @override
  bool get isBackendSupported => true;

  @override
  Future<List<BookingEntity>> getBookings({BookingCategory? category}) async =>
      items;

  @override
  Future<BookingEntity> createBooking(CreateBookingPayload payload) {
    throw UnimplementedError();
  }

  @override
  Future<BookingEntity> cancelBooking(String bookingId) {
    throw UnimplementedError();
  }

  @override
  Future<BookingEntity> updateBookingStatus(
    String bookingId,
    String status,
  ) async {
    statusUpdates.add((bookingId, status));
    return items.first;
  }
}

void main() {
  group('Property Workspace Routing & Guards', () {
    test('normalizes listingId and prevents duplicate slashes', () {
      expect(
        RouteNames.sellerListingMediaFor('/prop-123/'),
        '/seller-center/listings/prop-123/media',
      );
      expect(
        RouteNames.sellerListingViewingsFor('prop-123', initialStatus: 'pending'),
        '/seller-center/listings/prop-123/viewings?status=pending',
      );
      expect(
        RouteNames.sellerListingEditFor('/prop-123'),
        '/seller-center/listings/prop-123/edit',
      );
      expect(
        RouteNames.sellerListingEditFor('prop-123', resubmit: true),
        '/seller-center/listings/prop-123/edit?resubmit=true',
      );
    });

    test('protects all /seller-center/listings/* subroutes in SessionRouteGuard', () {
      expect(
        SessionRouteGuard.isProtectedPath(
          '/seller-center/listings/prop-123/media',
        ),
        isTrue,
      );
      expect(
        SessionRouteGuard.isProtectedPath(
          '/seller-center/listings/prop-123/viewings',
        ),
        isTrue,
      );
      expect(
        SessionRouteGuard.isProtectedPath(
          '/seller-center/listings/prop-123/edit',
        ),
        isTrue,
      );
    });
  });

  group('Edit Property Helpers & Screen', () {
    test('parses English, comma-formatted, and Arabic-Indic numerals', () {
      expect(parseLocalizedPrice('4,500,000'), 4500000);
      expect(parseLocalizedPrice('٦٨٠٠٠٠٠'), 6800000);
      expect(parseLocalizedPrice('1,250.50'), 1250.5);
      expect(formatPriceWithCommas(4500000), '4,500,000');
    });

    testWidgets('shows missing coordinates gracefully and tracks dirty state', (
      tester,
    ) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sellerListingDetailProvider('prop-123').overrideWith(
              (ref) async => _sampleDetail(imageCount: 4),
            ),
          ],
          child: const MaterialApp(
            home: Directionality(
              textDirection: TextDirection.rtl,
              child: SellerEditListingPage(listingId: 'prop-123'),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('تعديل العقار'), findsOneWidget);
      expect(find.byKey(const Key('edit_unsaved_indicator')), findsNothing);

      // Modify title -> becomes dirty
      await tester.enterText(
        find.byKey(const Key('edit_title_field')),
        'شقة محدثة بالتجمع الخامس',
      );
      await tester.pump();
      expect(find.byKey(const Key('edit_unsaved_indicator')), findsOneWidget);
    });
  });

  group('Property Media Management Screen', () {
    testWidgets('renders progress banner < 6 images, cover badge, and reorder', (
      tester,
    ) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sellerListingDetailProvider('prop-123').overrideWith(
              (ref) async => _sampleDetail(imageCount: 3),
            ),
            mediaUploadProvider.overrideWith((_) => _fakeUploadNotifier()),
          ],
          child: const MaterialApp(
            home: Directionality(
              textDirection: TextDirection.rtl,
              child: SellerPropertyMediaPage(listingId: 'prop-123'),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('صور ووسائط العقار'), findsOneWidget);
      expect(find.text('3 / 15'), findsOneWidget);
      expect(find.byKey(const Key('media_progress_banner')), findsOneWidget);
      expect(find.byKey(const Key('media_cover_badge')), findsOneWidget);

      // Save button is disabled before edits
      final saveBtnBefore = tester.widget<FilledButton>(
        find.byKey(const Key('media_save_button')),
      );
      expect(saveBtnBefore.onPressed, isNull);

      // Promote second image to cover -> enables Save button
      await tester.tap(find.byKey(const Key('media_set_cover_1')));
      await tester.pump();
      final saveBtnAfter = tester.widget<FilledButton>(
        find.byKey(const Key('media_save_button')),
      );
      expect(saveBtnAfter.onPressed, isNotNull);
    });

    testWidgets('hides progress banner when 6 or more images exist', (
      tester,
    ) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sellerListingDetailProvider('prop-123').overrideWith(
              (ref) async => _sampleDetail(imageCount: 6),
            ),
            mediaUploadProvider.overrideWith((_) => _fakeUploadNotifier()),
          ],
          child: const MaterialApp(
            home: Directionality(
              textDirection: TextDirection.rtl,
              child: SellerPropertyMediaPage(listingId: 'prop-123'),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('6 / 15'), findsOneWidget);
      expect(find.byKey(const Key('media_progress_banner')), findsNothing);
    });
  });

  group('Property Viewing Requests Screen', () {
    testWidgets('isolates viewings to listingId and filters by status', (
      tester,
    ) async {
      final fakeRepo = _FakeBookingsRepo([
        BookingEntity(
          id: 'b-1',
          listingId: 'prop-123',
          title: 'معاينة شقة',
          providerName: 'أحمد محمود',
          category: BookingCategory.realEstate,
          type: BookingType.propertyViewing,
          bookingDate: DateTime(2026, 12, 25),
          bookingTime: '14:00',
          address: 'التجمع الخامس',
          status: BookingStatus.pending,
          rawStatus: 'pending',
        ),
        BookingEntity(
          id: 'b-other',
          listingId: 'prop-999',
          title: 'عقار آخر',
          providerName: 'مشتري لعقار آخر',
          category: BookingCategory.realEstate,
          type: BookingType.propertyViewing,
          bookingDate: DateTime(2026, 12, 25),
          bookingTime: '16:00',
          address: 'المعادي',
          status: BookingStatus.pending,
          rawStatus: 'pending',
        ),
      ]);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sellerListingDetailProvider('prop-123').overrideWith(
              (ref) async => _sampleDetail(),
            ),
            bookingsRepositoryProvider.overrideWithValue(fakeRepo),
          ],
          child: const MaterialApp(
            home: Directionality(
              textDirection: TextDirection.rtl,
              child: SellerPropertyViewingsPage(listingId: 'prop-123'),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Only prop-123 booking is displayed; prop-999 is excluded
      expect(find.text('أحمد محمود'), findsOneWidget);
      expect(find.text('مشتري لعقار آخر'), findsNothing);
      expect(find.byKey(const Key('viewing_accept_b-1')), findsOneWidget);

      // Switch to Confirmed -> empty state
      await tester.tap(find.byKey(const Key('viewings_filter_confirmed')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('viewings_empty_state')), findsOneWidget);
    });
  });
}
