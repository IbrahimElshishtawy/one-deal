import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'package:market_space/core/design_system/deal_one_logo.dart';
import 'package:market_space/features/auth/presentation/pages/login/login_page.dart';
import 'package:market_space/features/auth/presentation/widgets/common/auth_background.dart';
import 'package:market_space/features/auth/presentation/widgets/common/auth_state_widgets.dart';

void main() {
  group('Phase 3 Auth UI Redesign & Responsive Layout', () {
    Widget buildLoginHarness({
      Size size = const Size(393, 852),
      double textScale = 1.0,
      Brightness brightness = Brightness.light,
    }) {
      final router = GoRouter(
        routes: [
          GoRoute(
            path: '/',
            builder: (context, state) => MediaQuery(
              data: MediaQueryData(
                size: size,
                textScaler: TextScaler.linear(textScale),
              ),
              child: const LoginPage(),
            ),
          ),
        ],
      );
      return ProviderScope(
        child: MaterialApp.router(
          theme: ThemeData(brightness: brightness),
          routerConfig: router,
        ),
      );
    }

    testWidgets(
      'LoginPage uses full-screen AuthBackground and removes foreground DealOneLogo',
      (tester) async {
        await tester.pumpWidget(buildLoginHarness());
        await tester.pumpAndSettle();

        expect(find.byType(AuthBackground), findsOneWidget);
        expect(find.byType(DealOneLogo), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );

    final viewports = <String, Size>{
      'iPhone SE (320x568)': const Size(320, 568),
      'Small Android (360x640)': const Size(360, 640),
      'Modern iPhone (393x852)': const Size(393, 852),
      'Landscape (844x390)': const Size(844, 390),
      'Tablet (800x1280)': const Size(800, 1280),
    };

    for (final entry in viewports.entries) {
      testWidgets('LoginPage renders without overflow on ${entry.key}', (
        tester,
      ) async {
        tester.view.physicalSize = entry.value;
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        await tester.pumpWidget(buildLoginHarness(size: entry.value));
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('LoginPage handles large system font scale (1.4x) cleanly', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        buildLoginHarness(size: const Size(360, 640), textScale: 1.4),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
    });

    testWidgets('Reusable auth state widgets render and handle retry', (
      tester,
    ) async {
      var retried = false;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Column(
              children: [
                const AuthValidationMessage(message: 'Invalid phone'),
                const AuthLoadingState(label: 'Verifying...'),
                AuthErrorState(
                  message: 'Network timeout',
                  onRetry: () => retried = true,
                ),
              ],
            ),
          ),
        ),
      );

      expect(find.text('Invalid phone'), findsOneWidget);
      expect(find.text('Verifying...'), findsOneWidget);
      expect(find.text('Network timeout'), findsOneWidget);

      await tester.tap(find.text('Retry'));
      expect(retried, isTrue);
    });
  });
}
