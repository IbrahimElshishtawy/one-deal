import 'package:flutter_test/flutter_test.dart';
import 'package:market_space/features/seller_center/domain/entities/listing_feedback_models.dart';

void main() {
  test('ListingCommentsPageEntity parses comments, pinned flag, and seller replies', () {
    final page = ListingCommentsPageEntity.fromJson({
      'items': [
        {
          'id': 'c1',
          'listingId': 'l1',
          'authorUserId': 'u1',
          'authorDisplayName': 'محمد',
          'body': 'هل الشقة قريبة من المترو؟',
          'isSellerReply': false,
          'isPinned': true,
          'replies': [
            {
              'id': 'r1',
              'authorUserId': 's1',
              'authorDisplayName': 'البائع',
              'body': 'نعم، على بعد 5 دقائق سيراً',
              'isSellerReply': true,
            },
          ],
        },
      ],
      'nextCursor': null,
      'hasMore': false,
    });

    expect(page.items.length, 1);
    expect(page.items.first.isPinned, true);
    expect(page.items.first.replies.first.isSellerReply, true);
  });

  test('ListingReviewsPageEntity parses summary, star distribution, and verified indicator', () {
    final page = ListingReviewsPageEntity.fromJson({
      'summary': {
        'averageRating': 4.5,
        'totalReviews': 2,
        'distribution': {'5': 1, '4': 1, '3': 0, '2': 0, '1': 0},
      },
      'items': [
        {
          'id': 'rev1',
          'listingId': 'l1',
          'reviewerUserId': 'u2',
          'reviewerDisplayName': 'سارة',
          'rating': 5,
          'comment': 'معاينة ممتازة',
          'isVerified': true,
        },
      ],
      'hasMore': false,
    });

    expect(page.summary.averageRating, 4.5);
    expect(page.summary.distribution[5], 1);
    expect(page.items.first.isVerified, true);
  });

  test('ReviewEligibilityEntity parses server-side eligibility response', () {
    final elig = ReviewEligibilityEntity.fromJson({
      'eligible': false,
      'reasonCode': 'no_verified_interaction',
      'hasExistingReview': false,
    });
    expect(elig.eligible, false);
    expect(elig.reasonCode, 'no_verified_interaction');
  });
}
