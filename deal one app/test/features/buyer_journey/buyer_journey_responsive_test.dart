import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:market_space/core/design_system/deal_one_brand_mark.dart';
import 'package:market_space/core/navigation/config/deal_one_navigation_routes.dart';
import 'package:market_space/core/navigation/presentation/widgets/deal_one_bottom_navigation.dart';
import 'package:market_space/core/theme/app_theme_data.dart';
import 'package:market_space/features/buyer_journey/application/providers/buyer_journey_provider.dart';
import 'package:market_space/features/buyer_journey/domain/entities/buyer_journey_models.dart';
import 'package:market_space/features/buyer_journey/presentation/pages/buyer_journey_center_page.dart';
import 'fake_buyer_journey_repository.dart';

const _phoneViewports = <({String label, Size size})>[
  (label: '320px small phone', size: Size(320, 568)),
  (label: '360px compact phone', size: Size(360, 740)),
  (label: '375px common phone', size: Size(375, 812)),
  (label: '390px modern phone', size: Size(390, 844)),
  (label: '412px larger phone', size: Size(412, 915)),
  (label: '430px large phone', size: Size(430, 932)),
  (label: '844x390 landscape', size: Size(844, 390)),
];

void main() {
  group('Buyer Journey Center Responsive Layout Matrix (RTL Dark)', () {
    for (final vp in _phoneViewports) {
      testWidgets(
        'renders all 4 sections without overflow at ${vp.label}',
        (tester) async {
          tester.view.physicalSize = vp.size;
          tester.view.devicePixelRatio = 1.0;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);

          final repo = FakeBuyerJourneyRepository();
          final container = ProviderContainer(
            overrides: [
              buyerJourneyProvider.overrideWith(
                (ref) => BuyerJourneyNotifier(repo, autoLoad: true),
              ),
            ],
          );
          addTearDown(container.dispose);

          await tester.pumpWidget(
            UncontrolledProviderScope(
              container: container,
              child: MaterialApp(
                theme: AppThemeData.lightTheme,
                darkTheme: AppThemeData.darkTheme,
                themeMode: ThemeMode.dark,
                home: Directionality(
                  textDirection: TextDirection.rtl,
                  child: Scaffold(
                    extendBody: true,
                    body: const BuyerJourneyCenterPage(),
                    bottomNavigationBar: DealOneBottomNavigation(
                      items: DealOneNavigationRoutes.primaryItems,
                      activeIndex: 0,
                      onTabSelected: (_) {},
                    ),
                  ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();

          // 1. Overview tab + Brand mark nav
          expect(find.byKey(const Key('buyer_overview_tab')), findsOneWidget);
          expect(find.byType(DealOneBrandMark), findsWidgets);
          expect(tester.takeException(), isNull);

          // 2. Saved Listings tab — verify compact card height on portrait
          container
              .read(buyerJourneyProvider.notifier)
              .setSection(BuyerJourneySection.saved);
          await tester.pumpAndSettle();
          expect(
            find.byKey(const Key('buyer_saved_listings_tab')),
            findsOneWidget,
          );
          final firstCard = find.byKey(const Key('buyer_saved_card_bj-101'));
          expect(firstCard, findsOneWidget);
          final cardHeight = tester.getSize(firstCard).height;
          expect(cardHeight, lessThanOrEqualTo(205));
          expect(tester.takeException(), isNull);

          // 3. Collections tab
          container
              .read(buyerJourneyProvider.notifier)
              .setSection(BuyerJourneySection.collections);
          await tester.pumpAndSettle();
          expect(
            find.byKey(const Key('buyer_collections_tab')),
            findsOneWidget,
          );
          expect(tester.takeException(), isNull);

          // 4. Comparison tab
          container
              .read(buyerJourneyProvider.notifier)
              .setSection(BuyerJourneySection.compare);
          await tester.pumpAndSettle();
          expect(
            find.byKey(const Key('buyer_comparison_tab')),
            findsOneWidget,
          );
          expect(tester.takeException(), isNull);
        },
      );
    }
  });
}
