import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:market_space/features/appliances_decor/application/providers/electronics_decor_config_provider.dart';
import 'package:market_space/features/appliances_decor/seller_studio/presentation/widgets/studio_components.dart';

void main() {
  group('SellerCommerceDashboardData', () {
    test('parses completedSalesEgp separately from totalSalesEgp', () {
      final data = SellerCommerceDashboardData.fromJson(const {
        'salesTodayEgp': 3000,
        'ordersTodayCount': 2,
        'totalSalesEgp': 15000,
        'totalOrdersCount': 10,
        'completedSalesEgp': 12000,
        'completedOrdersCount': 8,
        'newOrdersCount': 2,
        'inProgressOrdersCount': 1,
        'returnRequestsCount': 0,
        'products': {
          'active': 12,
          'draft': 2,
          'pendingReview': 1,
          'rejected': 0,
          'suspended': 0,
          'lowStock': 2,
          'outOfStock': 1,
        },
      });

      expect(data.completedSalesEgp, 12000);
      expect(data.completedOrdersCount, 8);
      expect(data.totalSalesEgp, 15000);
      expect(data.activeProducts, 12);
      expect(data.lowStockProducts, 2);
      expect(data.outOfStockProducts, 1);
    });
  });

  group('Studio UI Components (RTL + Light & Dark)', () {
    testWidgets('renders StudioMetricTile and StudioStockIndicator in RTL Light & Dark without overflow', (tester) async {
      for (final brightness in [Brightness.light, Brightness.dark]) {
        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData(brightness: brightness),
            home: Directionality(
              textDirection: TextDirection.rtl,
              child: Scaffold(
                body: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const StudioSectionHeader(title: 'ملخص النشاط'),
                      const SizedBox(height: 8),
                      const StudioMetricTile(
                        label: 'المبيعات المكتملة',
                        value: '12000 ج.م',
                        subtitle: '8 طلب مكتمل / مسلّم',
                        icon: Icons.payments_outlined,
                        accent: Colors.green,
                      ),
                      const SizedBox(height: 8),
                      const Wrap(
                        spacing: 8,
                        children: [
                          StudioStockIndicator(quantity: 0),
                          StudioStockIndicator(quantity: 3, lowStockThreshold: 5),
                          StudioStockIndicator(quantity: 14, lowStockThreshold: 5),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );

        expect(find.text('ملخص النشاط'), findsOneWidget);
        expect(find.text('المبيعات المكتملة'), findsOneWidget);
        expect(find.text('12000 ج.م'), findsOneWidget);
        expect(find.text('نفد المخزون'), findsOneWidget);
        expect(find.text('متبقي 3'), findsOneWidget);
        expect(find.text('متاح: 14'), findsOneWidget);
        expect(tester.takeException(), isNull);
      }
    });
  });
}
