import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:market_space/core/network/api_endpoints.dart';
import 'package:market_space/core/providers/core_providers.dart';
import 'package:market_space/features/seller_center/domain/entities/listing_feedback_models.dart';

Map<String, dynamic> _unwrap(dynamic raw) {
  if (raw is Map<String, dynamic>) {
    if (raw['data'] is Map<String, dynamic>) {
      return raw['data'] as Map<String, dynamic>;
    }
    return raw;
  }
  return <String, dynamic>{};
}

class ListingFeedbackActions {
  final Ref ref;
  ListingFeedbackActions(this.ref);

  Future<void> addComment(String listingId, String body) async {
    final client = ref.read(apiClientProvider);
    await client.post(ApiEndpoints.listingComments(listingId), data: {'body': body});
    ref.invalidate(listingCommentsProvider(listingId));
  }

  Future<void> replyToComment(
    String listingId,
    String commentId,
    String body,
  ) async {
    final client = ref.read(apiClientProvider);
    await client.post(
      ApiEndpoints.listingCommentReply(listingId, commentId),
      data: {'body': body},
    );
    ref.invalidate(listingCommentsProvider(listingId));
  }

  Future<void> pinComment(
    String listingId,
    String commentId,
    bool pinned,
  ) async {
    final client = ref.read(apiClientProvider);
    await client.patch(
      ApiEndpoints.listingCommentPin(listingId, commentId),
      data: {'pinned': pinned},
    );
    ref.invalidate(listingCommentsProvider(listingId));
  }

  Future<void> submitReview(
    String listingId, {
    required int rating,
    String? comment,
  }) async {
    final client = ref.read(apiClientProvider);
    await client.post(
      ApiEndpoints.listingReviews(listingId),
      data: {
        'rating': rating,
        if (comment != null && comment.trim().isNotEmpty)
          'comment': comment.trim(),
      },
    );
    ref.invalidate(listingReviewsProvider(listingId));
    ref.invalidate(listingReviewEligibilityProvider(listingId));
  }

  Future<void> replyToReview(
    String listingId,
    String reviewId,
    String reply,
  ) async {
    final client = ref.read(apiClientProvider);
    await client.post(
      ApiEndpoints.listingReviewReply(listingId, reviewId),
      data: {'reply': reply},
    );
    ref.invalidate(listingReviewsProvider(listingId));
  }
}

final listingFeedbackActionsProvider = Provider<ListingFeedbackActions>(
  (ref) => ListingFeedbackActions(ref),
);

final listingCommentsProvider =
    FutureProvider.autoDispose.family<ListingCommentsPageEntity, String>(
  (ref, listingId) async {
    final client = ref.watch(apiClientProvider);
    final res = await client.get(ApiEndpoints.listingComments(listingId));
    return ListingCommentsPageEntity.fromJson(_unwrap(res.data));
  },
);

final listingReviewsProvider =
    FutureProvider.autoDispose.family<ListingReviewsPageEntity, String>(
  (ref, listingId) async {
    final client = ref.watch(apiClientProvider);
    final res = await client.get(ApiEndpoints.listingReviews(listingId));
    return ListingReviewsPageEntity.fromJson(_unwrap(res.data));
  },
);

final listingReviewEligibilityProvider =
    FutureProvider.autoDispose.family<ReviewEligibilityEntity, String>(
  (ref, listingId) async {
    final client = ref.watch(apiClientProvider);
    final res = await client.get(ApiEndpoints.listingReviewEligibility(listingId));
    return ReviewEligibilityEntity.fromJson(_unwrap(res.data));
  },
);
