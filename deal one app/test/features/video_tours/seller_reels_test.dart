import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:market_space/features/video_tours/data/datasources/seller_reels_remote_datasource.dart';
import 'package:market_space/features/video_tours/presentation/pages/create_reel_page.dart';
import 'package:market_space/features/video_tours/presentation/pages/seller_reels_dashboard_page.dart';

void main() {
  group('SellerReels models', () {
    test('SellerReelUploadSession parses backend contract and checks expiry', () {
      final future = DateTime.now().add(const Duration(minutes: 30));
      final validSession = SellerReelUploadSession.fromJson({
        'assetId': 'asset-1',
        'streamUid': 'uid-1',
        'uploadUrl': 'https://upload.videodelivery.net/uid-1',
        'maxDurationSeconds': 60,
        'expiresAt': future.toIso8601String(),
      });
      expect(validSession.assetId, 'asset-1');
      expect(validSession.streamUid, 'uid-1');
      expect(validSession.isExpired, isFalse);

      final past = DateTime.now().subtract(const Duration(minutes: 5));
      final expiredSession = SellerReelUploadSession.fromJson({
        'assetId': 'asset-2',
        'streamUid': 'uid-2',
        'uploadUrl': 'https://upload.videodelivery.net/uid-2',
        'maxDurationSeconds': 60,
        'expiresAt': past.toIso8601String(),
      });
      expect(expiredSession.isExpired, isTrue);
    });

    test('SellerReelSummary parses videoAsset thumbnail and metrics', () {
      final summary = SellerReelSummary.fromJson({
        'id': 'reel-1',
        'title': 'BMW X5 Tour',
        'sectionSlug': 'cars',
        'moderationStatus': 'APPROVED',
        'publicationStatus': 'PUBLISHED',
        'processingStatus': 'READY',
        'videoAsset': {'streamThumbnailUrl': 'https://cdn.example/thumb.jpg'},
        'viewsCount': 120,
        'likesCount': 14,
      });
      expect(summary.id, 'reel-1');
      expect(summary.thumbnailUrl, 'https://cdn.example/thumb.jpg');
      expect(summary.viewsCount, 120);
      expect(summary.likesCount, 14);
    });
  });

  group('SellerReelsDashboardPage', () {
    testWidgets('shows empty state when list is empty', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: SellerReelsDashboardPage(
            reels: const [],
            isLoading: false,
            onRefresh: () async {},
          ),
        ),
      );
      expect(find.text('لا توجد فيديوهات ريلز حتى الآن'), findsOneWidget);
    });

    testWidgets('shows error state and triggers retry', (tester) async {
      var retried = false;
      await tester.pumpWidget(
        MaterialApp(
          home: SellerReelsDashboardPage(
            reels: const [],
            isLoading: false,
            errorMessage: 'حدث خطأ في الخادم',
            onRefresh: () async => retried = true,
          ),
        ),
      );
      expect(find.text('حدث خطأ في الخادم'), findsOneWidget);
      await tester.tap(find.text('إعادة المحاولة'));
      expect(retried, isTrue);
    });

    testWidgets('renders reel cards and invokes delete & status callbacks', (
      tester,
    ) async {
      String? deletedId;
      String? selectedStatus;
      await tester.pumpWidget(
        MaterialApp(
          home: SellerReelsDashboardPage(
            reels: const [
              SellerReelSummary(
                id: 'reel-42',
                title: 'Toyota Corolla 2024',
                sectionSlug: 'cars',
                moderationStatus: 'APPROVED',
                publicationStatus: 'PUBLISHED',
                processingStatus: 'READY',
                viewsCount: 250,
                likesCount: 30,
              ),
            ],
            isLoading: false,
            onRefresh: () async {},
            onDeleteReel: (id) => deletedId = id,
            onStatusChanged: (status) => selectedStatus = status,
          ),
        ),
      );
      expect(find.text('Toyota Corolla 2024'), findsOneWidget);
      await tester.tap(find.byTooltip('حذف'));
      expect(deletedId, 'reel-42');

      await tester.tap(find.text('قيد المراجعة'));
      expect(selectedStatus, 'PENDING_REVIEW');
    });
  });

  group('CreateReelPage validation', () {
    testWidgets('validates title length and missing video', (tester) async {
      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(
            home: CreateReelPage(initialSectionSlug: 'cars'),
          ),
        ),
      );

      await tester.tap(find.text('رفع وإرسال للمراجعة'));
      await tester.pump();
      expect(
        find.text('العنوان يجب أن يكون 3 أحرف على الأقل'),
        findsOneWidget,
      );

      await tester.enterText(
        find.widgetWithText(TextFormField, 'عنوان الريل'),
        'جولة سيارة',
      );
      await tester.tap(find.text('رفع وإرسال للمراجعة'));
      await tester.pump();
      expect(find.text('يرجى اختيار فيديو أولاً.'), findsOneWidget);
    });
  });
}
