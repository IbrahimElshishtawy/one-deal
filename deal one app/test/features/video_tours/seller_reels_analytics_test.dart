import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:market_space/features/video_tours/data/datasources/seller_reels_remote_datasource.dart';
import 'package:market_space/features/video_tours/presentation/pages/seller_reels_analytics_page.dart';

void main() {
  group('SellerReelsAnalytics', () {
    test('parses backend analytics payload accurately', () {
      final parsed = SellerReelsAnalytics.fromJson({
        'periodDays': 30,
        'overview': {
          'totalReels': 4,
          'publishedReels': 2,
          'pendingReviewReels': 1,
          'rejectedReels': 1,
          'views': 500,
          'uniqueViews': 320,
          'likes': 45,
          'comments': 10,
          'saves': 15,
          'shares': 5,
        },
        'engagement': {
          'engagementRatePct': 15.0,
          'avgWatchDurationMs': 18500,
          'completionRatePct': 42.5,
          'trackedViewEvents': 120,
        },
        'topReels': [
          {
            'id': 'r1',
            'title': 'Luxury Villa Tour',
            'sectionSlug': 'real-estate',
            'moderationStatus': 'APPROVED',
            'viewsCount': 300,
            'likesCount': 30,
            'engagementRatePct': 10.0,
          },
        ],
      });

      expect(parsed.periodDays, 30);
      expect(parsed.views, 500);
      expect(parsed.uniqueViews, 320);
      expect(parsed.engagementRatePct, 15.0);
      expect(parsed.avgWatchDurationMs, 18500);
      expect(parsed.completionRatePct, 42.5);
      expect(parsed.topReels.length, 1);
      expect(parsed.topReels.first.title, 'Luxury Villa Tour');
    });

    testWidgets('renders empty state when totalReels == 0', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: SellerReelsAnalyticsPage(
            analytics: const SellerReelsAnalytics(periodDays: 30),
            isLoading: false,
            selectedPeriodDays: 30,
            onPeriodChanged: (_) {},
            onRefresh: () async {},
          ),
        ),
      );
      expect(find.text('لا توجد بيانات تحليلات بعد'), findsOneWidget);
    });

    testWidgets('renders metrics, top reels, and period selector', (
      tester,
    ) async {
      int? changedPeriod;
      await tester.pumpWidget(
        MaterialApp(
          home: SellerReelsAnalyticsPage(
            analytics: const SellerReelsAnalytics(
              periodDays: 30,
              totalReels: 2,
              publishedReels: 2,
              views: 400,
              uniqueViews: 250,
              likes: 40,
              engagementRatePct: 12.5,
              avgWatchDurationMs: 12000,
              completionRatePct: 50.0,
              topReels: [
                SellerReelTopItem(
                  id: 'r-1',
                  title: 'BMW M4 Reel',
                  sectionSlug: 'cars',
                  moderationStatus: 'APPROVED',
                  viewsCount: 250,
                  likesCount: 25,
                  engagementRatePct: 10.0,
                ),
              ],
            ),
            isLoading: false,
            selectedPeriodDays: 30,
            onPeriodChanged: (d) => changedPeriod = d,
            onRefresh: () async {},
          ),
        ),
      );

      expect(find.text('400'), findsOneWidget);
      expect(find.text('250'), findsOneWidget);
      expect(find.text('BMW M4 Reel'), findsOneWidget);
      await tester.tap(find.text('7 أيام'));
      expect(changedPeriod, 7);
    });
  });
}
