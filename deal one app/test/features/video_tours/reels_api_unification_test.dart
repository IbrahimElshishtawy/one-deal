import 'package:flutter_test/flutter_test.dart';
import 'package:market_space/features/video_tours/data/models/video_tour_reel_model.dart';

void main() {
  group('VideoTourReelModel API Unification', () {
    test('parses canonical /api/v1/reels/feed response shape', () {
      final model = VideoTourReelModel.fromJson({
        'id': 'reel-101',
        'sectionSlug': 'cars',
        'title': 'Mercedes C200 2025',
        'caption': 'Full inspection walkthrough',
        'publishedAt': '2027-01-01T10:00:00.000Z',
        'likesCount': 12,
        'commentsCount': 3,
        'savesCount': 7,
        'sharesCount': 2,
        'isLiked': true,
        'isSaved': true,
        'videoAsset': {
          'streamUid': 'cf-uid-abc',
          'durationSeconds': 32,
          'streamThumbnailUrl': 'https://cdn.example/asset-thumb.jpg',
        },
        'playback': {
          'hlsUrl': 'https://videodelivery.net/cf-uid-abc/manifest/video.m3u8',
          'thumbnailUrl':
              'https://videodelivery.net/cf-uid-abc/thumbnails/thumbnail.jpg',
        },
        'account': {
          'id': 'acc-1',
          'displayName': 'Elite Motors',
          'logoUrl': 'https://cdn.example/logo.png',
          'verificationStatus': 'approved',
        },
        'linkedListing': {
          'id': 'listing-55',
          'title': 'Mercedes C200 AMG',
          'price': 2850000,
          'currency': 'EGP',
        },
      });

      expect(model.id, 'reel-101');
      expect(model.listingId, 'listing-55');
      expect(model.categorySlug, 'cars');
      expect(model.streamUid, 'cf-uid-abc');
      expect(
        model.videoUrl,
        'https://videodelivery.net/cf-uid-abc/manifest/video.m3u8',
      );
      expect(
        model.posterUrl,
        'https://videodelivery.net/cf-uid-abc/thumbnails/thumbnail.jpg',
      );
      expect(model.durationSeconds, 32);
      expect(model.creatorId, 'acc-1');
      expect(model.creatorName, 'Elite Motors');
      expect(model.creatorAvatarUrl, 'https://cdn.example/logo.png');
      expect(model.creatorVerified, isTrue);
      expect(model.price, 2850000);
      expect(model.bookmarksCount, 7);
      expect(model.isLiked, isTrue);
      expect(model.isBookmarked, isTrue);
    });

    test('preserves backward compatibility with legacy /video-feed shape', () {
      final model = VideoTourReelModel.fromJson({
        'reelId': 'legacy-1',
        'listingId': 'listing-99',
        'categorySlug': 'real-estate',
        'title': 'Villa in New Cairo',
        'videoHlsUrl': 'https://stream.example/legacy.m3u8',
        'videoStreamUid': 'legacy-uid',
        'price': '9500000',
        'currency': 'EGP',
        'bookmarksCount': 4,
        'isBookmarked': false,
        'seller': {
          'id': 'seller-1',
          'fullName': 'Cairo Homes',
          'isVerified': true,
        },
      });

      expect(model.id, 'legacy-1');
      expect(model.listingId, 'listing-99');
      expect(model.categorySlug, 'real-estate');
      expect(model.videoUrl, 'https://stream.example/legacy.m3u8');
      expect(model.creatorName, 'Cairo Homes');
      expect(model.bookmarksCount, 4);
      expect(model.price, 9500000);
    });

    test('handles missing optional nested objects safely', () {
      final model = VideoTourReelModel.fromJson({'id': 'minimal-1'});
      expect(model.id, 'minimal-1');
      expect(model.videoUrl, isNull);
      expect(model.posterUrl, isNull);
      expect(model.likesCount, 0);
      expect(model.isLiked, isFalse);
      expect(model.isBookmarked, isFalse);
    });
  });
}
