import 'package:dio/dio.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:market_space/core/design_system/deal_one_logo.dart';
import 'package:market_space/features/auth/data/mappers/auth_error_mapper.dart';
import 'package:market_space/features/auth/domain/entities/onboarding_config.dart';
import 'package:market_space/features/auth/presentation/pages/account_blocked/account_blocked_page.dart';
import 'package:market_space/features/auth/presentation/pages/verification_success/verification_success_page.dart';
import 'package:market_space/features/main_hub/domain/entities/home_cms_config.dart';
import 'package:market_space/features/main_hub/presentation/widgets/home_widgets/home_quick_shortcuts_widget.dart';
import 'package:market_space/l10n/generated/app_localizations.dart';
import 'package:market_space/shared/widgets/animated_status_badge.dart';

Widget _wrapApp(Widget child, {Locale locale = const Locale('en')}) {
  return ProviderScope(
    child: MaterialApp(
      locale: locale,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: child,
    ),
  );
}

void main() {
  group('Phase 2: AnimatedStatusBadge & Auth Feedback Screens', () {
    testWidgets('AnimatedStatusBadge.success runs animation and completes', (
      tester,
    ) async {
      var completed = false;
      await tester.pumpWidget(
        _wrapApp(
          Scaffold(
            body: Center(
              child: AnimatedStatusBadge.success(
                onCompleted: () => completed = true,
              ),
            ),
          ),
        ),
      );
      expect(completed, isFalse);
      await tester.pumpAndSettle();
      expect(completed, isTrue);
    });

    testWidgets('AnimatedStatusBadge.blocked runs X animation and completes', (
      tester,
    ) async {
      var completed = false;
      await tester.pumpWidget(
        _wrapApp(
          Scaffold(
            body: Center(
              child: AnimatedStatusBadge.blocked(
                onCompleted: () => completed = true,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(completed, isTrue);
    });

    testWidgets(
      'VerificationSuccessPage displays animated checkmark WITHOUT DealOneLogo',
      (tester) async {
        await tester.pumpWidget(_wrapApp(const VerificationSuccessPage()));
        await tester.pump(const Duration(milliseconds: 500));

        expect(
          find.byKey(const Key('verification_success_animated_checkmark')),
          findsOneWidget,
        );
        expect(find.byType(DealOneLogo), findsNothing);
        // Drain auto-navigation timer cleanly before widget tree tears down
        await tester.pumpWidget(const SizedBox.shrink());
      },
    );

    testWidgets(
      'AccountBlockedPage displays animated X, status, authorized reason, and support button',
      (tester) async {
        await tester.pumpWidget(
          _wrapApp(
            const AccountBlockedPage(
              args: AccountBlockedArgs(
                status: BlockedAccountStatus.banned,
                reason: 'Repeated policy violations',
                supportEmail: 'support@dealone.eg',
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('account_blocked_x_animation')),
          findsOneWidget,
        );
        expect(find.byType(DealOneLogo), findsNothing);
        expect(find.text('Repeated policy violations'), findsOneWidget);
        expect(find.text('Account Permanently Banned'), findsOneWidget);
        expect(
          find.byKey(const Key('account_blocked_support_button')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('account_blocked_back_to_login_button')),
          findsOneWidget,
        );
      },
    );

    test('AuthErrorMapper distinguishes banned, suspended, locked, invalid credentials, and pending verification', () {
      DioException makeDioError(
        int status,
        String code, {
        Map<String, dynamic>? details,
      }) {
        return DioException(
          requestOptions: RequestOptions(path: '/auth/login'),
          type: DioExceptionType.badResponse,
          response: Response(
            requestOptions: RequestOptions(path: '/auth/login'),
            statusCode: status,
            data: {
              'success': false,
              'error': {
                'code': code,
                'message': 'Error $code',
                'details': ?details,
              },
            },
          ),
        );
      }

      final banned = AuthErrorMapper.map(
        makeDioError(
          403,
          'ACCOUNT_BANNED',
          details: {
            'reason': 'Fraud detected',
            'supportContact': {'email': 'support@dealone.eg'},
          },
        ),
      );
      expect(banned.kind, AuthErrorKind.accountBanned);
      expect(banned.isAccountBlocked, isTrue);
      expect(banned.blockDetails?.reason, 'Fraud detected');
      expect(banned.blockDetails?.supportEmail, 'support@dealone.eg');

      final suspended = AuthErrorMapper.map(
        makeDioError(
          403,
          'ACCOUNT_SUSPENDED',
          details: {
            'reason': 'Temporary review',
            'suspendedUntil': '2026-12-31T00:00:00Z',
          },
        ),
      );
      expect(suspended.kind, AuthErrorKind.accountSuspended);
      expect(suspended.isAccountBlocked, isTrue);
      expect(suspended.blockDetails?.suspendedUntil, '2026-12-31T00:00:00Z');

      final locked = AuthErrorMapper.map(
        makeDioError(
          429,
          'ACCOUNT_LOCKED',
          details: {'retryAfterSeconds': 300},
        ),
      );
      expect(locked.kind, AuthErrorKind.accountLocked);
      expect(locked.isAccountBlocked, isFalse);

      final invalid = AuthErrorMapper.map(
        makeDioError(401, 'INVALID_CREDENTIALS'),
      );
      expect(invalid.kind, AuthErrorKind.invalidCredentials);

      final pending = AuthErrorMapper.map(
        makeDioError(403, 'ACCOUNT_PENDING_VERIFICATION'),
      );
      expect(pending.kind, AuthErrorKind.pendingVerification);
    });
  });

  group('Phase 3: Dynamic Onboarding Config', () {
    test('RemoteOnboardingConfig parses backend slides in sortOrder', () {
      final cfg = RemoteOnboardingConfig.fromJson({
        'version': 3,
        'etag': 'etag-3',
        'slides': [
          {
            'id': 's2',
            'sortOrder': 1,
            'titleAr': 'ثاني',
            'titleEn': 'Second',
            'descriptionAr': 'وصف 2',
            'descriptionEn': 'Desc 2',
            'ctaLabelAr': 'ابدأ',
            'ctaLabelEn': 'Get Started',
            'ctaAction': 'get_started',
            'showSkip': false,
            'imageUrl': 'https://cdn.example/2.jpg',
            'overlayColor': '#0F2A56',
            'overlayOpacity': 0.6,
          },
          {
            'id': 's1',
            'sortOrder': 0,
            'titleAr': 'أول',
            'titleEn': 'First',
            'descriptionAr': 'وصف 1',
            'descriptionEn': 'Desc 1',
            'ctaLabelAr': 'التالي',
            'ctaLabelEn': 'Next',
            'ctaAction': 'next',
            'showSkip': true,
            'imageUrl': 'https://cdn.example/1.jpg',
          },
        ],
      });

      expect(cfg.version, 3);
      expect(cfg.slides.map((s) => s.id).toList(), ['s1', 's2']);
      expect(cfg.slides.first.title(isArabic: false), 'First');
      expect(cfg.slides.first.title(isArabic: true), 'أول');
    });
  });

  group('Phases 5 & 6: Independent Home Widgets & Admin Promo Banners', () {
    test(
      'Fallback HomeCmsConfigModel excludes reservations and quick_shortcuts',
      () {
        final fallback = HomeCmsConfigModel.fallbackDefault();
        final keys = fallback.widgets.map((w) => w.widgetKey).toList();
        expect(keys, isNot(contains('quick_shortcuts')));
        expect(keys, contains('promo_banners'));
        expect(keys, contains('featured_listings'));
        expect(
          keys.any((k) => k.contains('reservation') || k.contains('booking')),
          isFalse,
        );
      },
    );

    test('HomePromoBannerModel parses styleConfig templates and colors', () {
      final banner = HomePromoBannerModel.fromJson({
        'id': 'b1',
        'titleAr': 'ابن بيتك على أساس متين',
        'titleEn': 'Build Strong',
        'descriptionAr': 'حديد وإسمنت بأعلى جودة',
        'imageUrl': 'https://cdn.example/banner.jpg',
        'ctaLabelAr': 'تصفح المواد',
        'ctaRoute': '/section/building-materials',
        'backgroundColor': '#0F2A56',
        'styleConfig': {
          'template': 'split_card',
          'borderRadius': 24,
          'heightPreset': 'tall',
          'badgeAr': 'خامات التأسيس',
          'ctaStyle': 'pill',
          'overlayOpacity': 0.6,
        },
      });

      expect(banner.styleConfig.template, 'split_card');
      expect(banner.styleConfig.borderRadius, 24.0);
      expect(banner.styleConfig.heightPreset, 'tall');
      expect(banner.styleConfig.badge(isArabic: true), 'خامات التأسيس');
      expect(banner.styleConfig.ctaStyle, 'pill');
      expect(banner.styleConfig.overlayOpacity, 0.6);
    });

    testWidgets('HomeQuickShortcutsWidget renders shortcuts and handles taps', (
      tester,
    ) async {
      HomeShortcutModel? tapped;
      final shortcuts = const [
        HomeShortcutModel(
          id: 'sc1',
          titleAr: 'العقارات',
          titleEn: 'Real Estate',
          iconName: 'home_work',
          destinationRoute: '/real-estate',
          destinationSlug: 'real-estate',
        ),
        HomeShortcutModel(
          id: 'sc2',
          titleAr: 'السيارات',
          titleEn: 'Cars',
          iconName: 'directions_car',
          destinationRoute: '/cars',
          destinationSlug: 'cars',
        ),
      ];

      await tester.pumpWidget(
        _wrapApp(
          Scaffold(
            body: HomeQuickShortcutsWidget(
              config: const HomeWidgetConfigModel(
                id: 'w-sc',
                widgetKey: 'quick_shortcuts',
                titleAr: 'اختصارات سريعة',
                titleEn: 'Quick Shortcuts',
                sortOrder: 0,
                layout: 'grid',
                itemLimit: 4,
              ),
              shortcuts: shortcuts,
              isArabic: false,
              onShortcutTap: (sc) => tapped = sc,
            ),
          ),
        ),
      );

      expect(find.text('Quick Shortcuts'), findsOneWidget);
      expect(find.text('Real Estate'), findsOneWidget);
      expect(find.text('Cars'), findsOneWidget);

      await tester.tap(find.byKey(const Key('home_shortcut_sc2')));
      await tester.pump();
      expect(tapped?.id, 'sc2');
      expect(tapped?.destinationRoute, '/cars');
    });
  });
}
