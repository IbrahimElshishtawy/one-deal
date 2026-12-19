import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:market_space/features/accounts/presentation/widgets/logout_confirmation_dialog.dart';
import 'package:market_space/features/activity_hub/domain/entities/booking_entity.dart';
import 'package:market_space/features/real_estate/presentation/pages/inspection_request_success_page.dart';
import 'package:market_space/features/real_estate/presentation/pages/request_inspection_page.dart';
import 'package:market_space/features/real_estate/presentation/widgets/inspection_calendar_modal.dart';

void main() {
  testWidgets(
    'RequestInspectionPage renders design sections and opens InspectionCalendarModal',
    (tester) async {
      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(
            home: Directionality(
              textDirection: TextDirection.rtl,
              child: RequestInspectionPage(
                args: RequestInspectionArgs(
                  listingId: 'listing-1',
                  title: 'شقة مودرن بفيو مفتوح على الشارع الرئيسي',
                  location: 'طنطا، شارع النادي',
                  price: 14000,
                  currency: 'EGP',
                  isRent: true,
                  sellerName: 'أ. أحمد سليمان',
                  isVerifiedSeller: true,
                  sellerRoleLabel: 'مالك',
                ),
              ),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('طلب معاينة'), findsOneWidget);
      expect(find.text('اختر اليوم المناسب'), findsOneWidget);
      expect(find.text('اختر الوقت المناسب'), findsOneWidget);
      expect(find.text('تأكيد طلب المعاينة'), findsOneWidget);

      // Open blurred calendar modal via "عرض باقي الأيام المتاحة"
      final moreDaysBtn = find.byKey(
        const Key('request_inspection_more_days_btn'),
      );
      await tester.ensureVisible(moreDaysBtn);
      await tester.tap(moreDaysBtn);
      await tester.pumpAndSettle();

      expect(find.byType(InspectionCalendarModal), findsOneWidget);
      expect(find.text('تأكيد الموعد'), findsOneWidget);
      expect(find.text('متاح للمعاينة'), findsOneWidget);

      final confirmBtn = find.byKey(
        const Key('inspection_calendar_confirm_btn'),
      );
      await tester.ensureVisible(confirmBtn);
      await tester.tap(confirmBtn);
      await tester.pumpAndSettle();
      expect(find.byType(InspectionCalendarModal), findsNothing);
    },
  );

  testWidgets(
    'InspectionRequestSuccessPage displays booking code, date, and CTAs',
    (tester) async {
      final booking = BookingEntity(
        id: 'booking-uuid-1095',
        listingId: 'listing-1',
        title: 'شقة مودرن بفيو مفتوح',
        providerName: 'أ. أحمد سليمان',
        category: BookingCategory.realEstate,
        type: BookingType.propertyViewing,
        bookingDate: DateTime(2026, 12, 10),
        bookingTime: '16:30',
        address: 'طنطا، شارع النادي',
        status: BookingStatus.pending,
        rawStatus: 'pending',
        referenceCode: 'DL-1095',
        price: 14000,
        currency: 'EGP',
        listingKind: 'rent',
        isProviderVerified: true,
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: InspectionRequestSuccessPage(
              args: InspectionSuccessArgs(booking: booking),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('تم إرسال طلب المعاينة بنجاح'), findsOneWidget);
      expect(find.text('رقم الطلب: DL-1095'), findsOneWidget);
      expect(find.text('بانتظار التأكيد'), findsOneWidget);
      expect(find.text('هوية موثقة'), findsOneWidget);
      expect(find.text('عرض المعاينات النشطة'), findsOneWidget);
      expect(find.text('العودة إلى الرئيسية'), findsOneWidget);

      await tester.tap(find.byKey(const Key('copy_booking_code_btn')));
      await tester.pump();
      expect(find.text('تم نسخ رقم الطلب: DL-1095'), findsOneWidget);
    },
  );

  testWidgets(
    'InspectionRequestSuccessPage handles long booking code on narrow screen without overflow',
    (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final booking = BookingEntity(
        id: 'booking-uuid-very-long',
        listingId: 'listing-1',
        title: 'شقة مودرن بفيو مفتوح',
        providerName: 'أ. أحمد سليمان',
        category: BookingCategory.realEstate,
        type: BookingType.propertyViewing,
        bookingDate: DateTime(2026, 12, 10),
        bookingTime: '16:30',
        address: 'طنطا، شارع النادي',
        status: BookingStatus.pending,
        rawStatus: 'pending',
        referenceCode: 'DL-2026-12-19-VERY-LONG-BOOKING-CODE-999999',
        price: 14000,
        currency: 'EGP',
        listingKind: 'rent',
        isProviderVerified: true,
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: InspectionRequestSuccessPage(
              args: InspectionSuccessArgs(booking: booking),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('LogoutConfirmationDialog renders branded confirmation actions', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: Scaffold(body: Center(child: LogoutConfirmationDialog())),
        ),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text('تسجيل الخروج'), findsOneWidget);
    expect(find.text('نعم، تسجيل الخروج'), findsOneWidget);
    expect(find.text('إلغاء والعودة'), findsOneWidget);
    expect(
      find.text('بياناتك وعقودك الاستثمارية محفوظة بأمان'),
      findsOneWidget,
    );
  });
}
