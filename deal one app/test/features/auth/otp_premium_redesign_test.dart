import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:market_space/features/auth/presentation/widgets/otp/otp_brand_hero_icon.dart';
import 'package:market_space/features/auth/presentation/widgets/otp/otp_delivery_status_pill.dart';
import 'package:market_space/features/auth/presentation/widgets/otp/otp_pin_boxes.dart';
import 'package:market_space/l10n/app_localizations.dart';

Widget _wrapRtlDark(Widget child, {bool disableAnimations = false}) {
  return MaterialApp(
    locale: const Locale('ar', 'EG'),
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    theme: ThemeData.dark(),
    home: Directionality(
      textDirection: TextDirection.rtl,
      child: MediaQuery(
        data: MediaQueryData(disableAnimations: disableAnimations),
        child: Scaffold(body: Center(child: child)),
      ),
    ),
  );
}

void main() {
  group('OtpBrandHeroIcon', () {
    testWidgets('renders prominent 104x104 icon container and transitions to green checkmark on verified', (
      tester,
    ) async {
      await tester.pumpWidget(
        _wrapRtlDark(const OtpBrandHeroIcon(size: 104)),
      );

      final iconBox = find.byKey(const Key('otp_brand_hero_icon'));
      expect(iconBox, findsOneWidget);
      final size = tester.getSize(iconBox);
      expect(size.width, 104);
      expect(size.height, 104);
      expect(find.byKey(const Key('otp_verified_checkmark')), findsNothing);

      // Verifying state shows subtle progress ring
      await tester.pumpWidget(
        _wrapRtlDark(const OtpBrandHeroIcon(size: 104, isVerifying: true)),
      );
      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      // Verified state transitions cleanly to green checkmark
      await tester.pumpWidget(
        _wrapRtlDark(const OtpBrandHeroIcon(size: 104, isVerified: true)),
      );
      expect(find.byKey(const Key('otp_verified_checkmark')), findsOneWidget);
    });
  });

  group('OtpPinBoxes Paste & Arabic RTL', () {
    testWidgets('sanitizes formatted paste with spaces and Arabic numerals without truncating', (
      tester,
    ) async {
      var latestCode = '';
      var completedCount = 0;

      await tester.pumpWidget(
        _wrapRtlDark(
          SizedBox(
            width: 360,
            child: OtpPinBoxes(
              code: latestCode,
              onChanged: (val) => latestCode = val,
              onCompleted: () => completedCount++,
            ),
          ),
        ),
      );

      // Paste formatted code with spaces & Arabic digits: "١٢٣ 456"
      await tester.enterText(find.byKey(const Key('otp_hidden_input')), '١٢٣ 456');
      await tester.pump();

      expect(latestCode, '123456');
      expect(completedCount, 1);
    });

    testWidgets('strips surrounding text on paste (e.g. "Deal One: 987-654")', (
      tester,
    ) async {
      var latestCode = '';

      await tester.pumpWidget(
        _wrapRtlDark(
          SizedBox(
            width: 360,
            child: OtpPinBoxes(
              code: latestCode,
              onChanged: (val) => latestCode = val,
            ),
          ),
        ),
      );

      await tester.enterText(
        find.byKey(const Key('otp_hidden_input')),
        'Deal One: 987-654',
      );
      await tester.pump();

      expect(latestCode, '987654');
    });
  });

  group('OtpDeliveryStatusPill', () {
    testWidgets('renders honest Arabic messages for queued, sending, sent, failed, and verified', (
      tester,
    ) async {
      final expectedArabic = <String, String>{
        'queued': 'تم تجهيز طلب الإرسال...',
        'sending': 'جاري إرسال رمز التحقق...',
        'sent_to_provider': 'تم إرسال الرمز عبر مزود الخدمة',
        'failed': 'تعذر إرسال الرمز حالياً، حاول مرة أخرى.',
        'verified': 'تم التحقق بنجاح',
      };

      for (final entry in expectedArabic.entries) {
        await tester.pumpWidget(
          _wrapRtlDark(
            OtpDeliveryStatusPill(status: entry.key, isArabic: true),
          ),
        );
        expect(find.text(entry.value), findsOneWidget);
      }
    });
  });
}
