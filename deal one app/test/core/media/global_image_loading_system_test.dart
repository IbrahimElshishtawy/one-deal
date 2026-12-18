import 'package:dio/dio.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:market_space/core/design_system/loading/loading.dart';
import 'package:market_space/core/media/deal_one_image_cache_manager.dart';
import 'package:market_space/core/media/image_variant_url_builder.dart';
import 'package:market_space/core/network/interceptors/retry_interceptor.dart';
import 'package:market_space/shared/widgets/app_network_image.dart';

Widget _wrapRtlDark(Widget child, {bool disableAnimations = false}) {
  return MaterialApp(
    theme: ThemeData.dark(),
    home: Directionality(
      textDirection: TextDirection.rtl,
      child: MediaQuery(
        data: MediaQueryData(disableAnimations: disableAnimations),
        child: Scaffold(body: child),
      ),
    ),
  );
}

void main() {
  group('ImageVariantUrlBuilder', () {
    test('optimizes Unsplash URLs with variant width and quality', () {
      final url = ImageVariantUrlBuilder.resolveUrl(
        'https://images.unsplash.com/photo-12345',
        width: 140,
        variantSize: ImageVariantSize.smallCard,
      );
      expect(url, contains('auto=format'));
      expect(url, contains('w=280'));
      expect(url, contains('q=76'));
    });

    test('prefers explicit preferredVariantUrl when provided', () {
      final url = ImageVariantUrlBuilder.resolveUrl(
        'https://cdn.marketspace.eg/uploads/images/2026-12/u1/a.jpg',
        preferredVariantUrl:
            'https://cdn.marketspace.eg/uploads/images/2026-12/u1/a_320w.webp',
      );
      expect(url, endsWith('_320w.webp'));
    });

    test('derives deterministic backend WebP variant URLs safely', () {
      final derived = ImageVariantUrlBuilder.deriveBackendWebpVariantUrl(
        'https://cdn.marketspace.eg/uploads/images/2026-12/u1/item.jpg',
        variantSize: ImageVariantSize.smallCard,
      );
      expect(
        derived,
        'https://cdn.marketspace.eg/uploads/images/2026-12/u1/item_320w.webp',
      );

      // External non-managed URL returns null
      expect(
        ImageVariantUrlBuilder.deriveBackendWebpVariantUrl(
          'https://example.com/photo.jpg',
          variantSize: ImageVariantSize.smallCard,
        ),
        isNull,
      );

      // Original variant returns null
      expect(
        ImageVariantUrlBuilder.deriveBackendWebpVariantUrl(
          'https://cdn.marketspace.eg/uploads/images/2026-12/u1/item.jpg',
          variantSize: ImageVariantSize.original,
        ),
        isNull,
      );
    });

    test('resolves relative /uploads CMS paths and rewrites localhost for emulator', () {
      ImageVariantUrlBuilder.configureBaseOrigin('http://10.0.2.2:3000/api/v1');
      expect(
        ImageVariantUrlBuilder.resolveUrl('/uploads/cms/welcome/2026-12/hero.jpg'),
        'http://10.0.2.2:3000/uploads/cms/welcome/2026-12/hero.jpg',
      );
      expect(
        ImageVariantUrlBuilder.resolveUrl(
          'http://localhost:3000/uploads/cms/onboarding/2026-12/slide1.png',
        ),
        'http://10.0.2.2:3000/uploads/cms/onboarding/2026-12/slide1.png',
      );
      ImageVariantUrlBuilder.configureBaseOrigin(
        'https://one-deal-cjjt-production.up.railway.app/api/v1',
      );
      expect(
        ImageVariantUrlBuilder.resolveUrl('/uploads/cms/welcome/2026-12/hero.jpg'),
        'https://one-deal-cjjt-production.up.railway.app/uploads/cms/welcome/2026-12/hero.jpg',
      );
    });

    test('computes memory-safe decode widths bounded by variant tier', () {
      final thumbW = ImageVariantUrlBuilder.computeMemCacheWidth(
        logicalWidth: 48,
        variantSize: ImageVariantSize.thumbnail,
        devicePixelRatio: 2.0,
      );
      expect(thumbW, 96);

      // Never decodes oversized bitmap for small cards
      final cappedW = ImageVariantUrlBuilder.computeMemCacheWidth(
        logicalWidth: 500,
        variantSize: ImageVariantSize.smallCard,
        devicePixelRatio: 3.0,
      );
      expect(cappedW, 320);

      // Original returns null (unconstrained)
      expect(
        ImageVariantUrlBuilder.computeMemCacheWidth(
          logicalWidth: 400,
          variantSize: ImageVariantSize.original,
        ),
        isNull,
      );
    });
  });

  group('DealOneImageCacheManager', () {
    test('configures Flutter in-memory image cache bounds', () {
      DealOneImageCacheManager.configureMemoryImageCache(
        maximumSize: 120,
        maximumSizeBytes: 64 * 1024 * 1024,
      );
      expect(PaintingBinding.instance.imageCache.maximumSize, 120);
      expect(
        PaintingBinding.instance.imageCache.maximumSizeBytes,
        64 * 1024 * 1024,
      );
    });
  });

  group('AppNetworkImage Widget', () {
    testWidgets('renders branded fallback and retry action on empty URL', (
      tester,
    ) async {
      var retryCount = 0;
      await tester.pumpWidget(
        _wrapRtlDark(
          Center(
            child: AppNetworkImage(
              imageUrl: '',
              width: 140,
              height: 120,
              enableRetry: true,
              onRetry: () => retryCount++,
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        ),
      );

      expect(find.text('إعادة المحاولة'), findsOneWidget);
      await tester.tap(find.text('إعادة المحاولة'));
      await tester.pump();
      expect(retryCount, 1);
    });

    testWidgets('preserves aspect ratio and supports local asset constructor', (
      tester,
    ) async {
      await tester.pumpWidget(
        _wrapRtlDark(
          const SizedBox(
            width: 200,
            child: AppNetworkImage.asset(
              path: 'assets/image/logo_mark.png',
              aspectRatio: 16 / 9,
            ),
          ),
        ),
      );

      final aspect = tester.widget<AspectRatio>(find.byType(AspectRatio));
      expect(aspect.aspectRatio, closeTo(16 / 9, 0.001));
    });
  });

  group('DealOneLoadingButton', () {
    testWidgets(
      'prevents duplicate taps while loading and preserves exact dimensions',
      (tester) async {
        var taps = 0;

        await tester.pumpWidget(
          _wrapRtlDark(
            Center(
              child: DealOneLoadingButton(
                label: 'تأكيد الطلب',
                loadingLabel: 'جاري التأكيد...',
                isLoading: false,
                onPressed: () => taps++,
              ),
            ),
          ),
        );

        final idleSize = tester.getSize(find.byType(DealOneLoadingButton));
        await tester.tap(find.byType(DealOneLoadingButton));
        await tester.pump();
        expect(taps, 1);

        // Transition to loading state
        await tester.pumpWidget(
          _wrapRtlDark(
            Center(
              child: DealOneLoadingButton(
                label: 'تأكيد الطلب',
                loadingLabel: 'جاري التأكيد...',
                isLoading: true,
                onPressed: () => taps++,
              ),
            ),
          ),
        );

        final loadingSize = tester.getSize(find.byType(DealOneLoadingButton));
        expect(loadingSize, idleSize);
        expect(find.byType(CircularProgressIndicator), findsOneWidget);

        // Tap while loading must NOT invoke callback
        await tester.tap(find.byType(DealOneLoadingButton));
        await tester.pump();
        expect(taps, 1);
      },
    );
  });

  group('Global Loading Skeletons & Reduced Motion', () {
    testWidgets('renders all core skeletons cleanly in RTL dark mode', (
      tester,
    ) async {
      final skeletons = <Widget>[
        const ProductCardSkeleton(),
        const ProductGridSkeleton(itemCount: 4, shrinkWrap: true),
        const ProductDetailSkeleton(),
        const CategoryListSkeleton(scrollDirection: Axis.horizontal),
        const HomeDashboardSkeleton(),
        const WelcomeScreenSkeleton(),
        const SellerProfileSkeleton(),
        const FavoritesSkeleton(),
        const ComparisonSkeleton(),
        const OrdersSkeleton(itemCount: 3),
        const ActivityHubSkeleton(),
        const SearchResultsSkeleton(itemCount: 3),
        const NotificationsSkeleton(itemCount: 3),
        const ProfileSkeleton(),
      ];

      for (final skeleton in skeletons) {
        await tester.pumpWidget(
          _wrapRtlDark(
            SizedBox(width: 390, height: 700, child: skeleton),
            disableAnimations: true,
          ),
        );
        expect(tester.takeException(), isNull);
      }
    });

    testWidgets('DealOneFullScreenLoader renders Arabic message', (
      tester,
    ) async {
      await tester.pumpWidget(
        _wrapRtlDark(
          const DealOneFullScreenLoader(message: 'جاري تحميل البيانات...'),
        ),
      );
      expect(find.text('جاري تحميل البيانات...'), findsOneWidget);
    });
  });

  group('RetryInterceptor Exponential Backoff & Guards', () {
    test('identifies retryable transient status codes vs permanent 4xx', () {
      expect(RetryInterceptor.isRetryableStatusCode(502), isTrue);
      expect(RetryInterceptor.isRetryableStatusCode(503), isTrue);
      expect(RetryInterceptor.isRetryableStatusCode(504), isTrue);
      expect(RetryInterceptor.isRetryableStatusCode(429), isTrue);

      expect(RetryInterceptor.isRetryableStatusCode(400), isFalse);
      expect(RetryInterceptor.isRetryableStatusCode(401), isFalse);
      expect(RetryInterceptor.isRetryableStatusCode(403), isFalse);
      expect(RetryInterceptor.isRetryableStatusCode(404), isFalse);
      expect(RetryInterceptor.isRetryableStatusCode(422), isFalse);
    });

    test('computes bounded exponential backoff durations', () {
      final interceptor = RetryInterceptor(
        dio: Dio(),
        retryDelay: const Duration(milliseconds: 500),
        maxRetryDelay: const Duration(seconds: 4),
      );
      final d0 = interceptor.computeBackoff(0);
      final d1 = interceptor.computeBackoff(1);
      final d2 = interceptor.computeBackoff(2);
      final d5 = interceptor.computeBackoff(5);

      expect(d0.inMilliseconds, greaterThanOrEqualTo(500));
      expect(d1.inMilliseconds, greaterThan(d0.inMilliseconds));
      expect(d2.inMilliseconds, greaterThan(d1.inMilliseconds));
      expect(d5.inMilliseconds, lessThanOrEqualTo(4600));
    });
  });
}
