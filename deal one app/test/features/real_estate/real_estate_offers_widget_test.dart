import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:market_space/features/real_estate/offers/presentation/pages/submit_purchase_offer_page.dart';
import 'package:market_space/features/real_estate/offers/presentation/pages/submit_rental_offer_page.dart';

void main() {
  testWidgets('SubmitPurchaseOfferPage renders RTL form and review step', (
    tester,
  ) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(
          home: SubmitPurchaseOfferPage(
            listingId: '11111111-1111-1111-1111-111111111111',
            listingTitle: 'شقة بالتجمع الخامس',
            listedPrice: 3000000,
          ),
        ),
      ),
    );

    expect(find.text('تقديم عرض شراء عقار'), findsOneWidget);
    expect(find.text('شقة بالتجمع الخامس'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('مراجعة العرض قبل الإرسال'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('مراجعة العرض قبل الإرسال'), findsOneWidget);

    await tester.tap(find.text('مراجعة العرض قبل الإرسال'));
    await tester.pumpAndSettle();

    expect(find.text('ملخص عرض الشراء'), findsOneWidget);
    expect(find.text('تأكيد وإرسال العرض'), findsOneWidget);
  });

  testWidgets('SubmitRentalOfferPage renders RTL form and review step', (
    tester,
  ) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(
          home: SubmitRentalOfferPage(
            listingId: '22222222-2222-2222-2222-222222222222',
            listingTitle: 'فيلا للإيجار بالشيخ زايد',
            listedRent: 25000,
          ),
        ),
      ),
    );

    expect(find.text('تقديم عرض إيجار عقار'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('مراجعة عرض الإيجار'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('مراجعة عرض الإيجار'), findsOneWidget);

    await tester.tap(find.text('مراجعة عرض الإيجار'));
    await tester.pumpAndSettle();

    expect(find.text('تأكيد وإرسال عرض الإيجار'), findsOneWidget);
  });
}
