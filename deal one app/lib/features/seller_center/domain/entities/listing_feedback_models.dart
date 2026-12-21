class ListingCommentReplyEntity {
  final String id;
  final String authorUserId;
  final String authorDisplayName;
  final String? authorAvatarUrl;
  final String body;
  final bool isSellerReply;
  final DateTime? createdAt;

  const ListingCommentReplyEntity({
    required this.id,
    required this.authorUserId,
    required this.authorDisplayName,
    this.authorAvatarUrl,
    required this.body,
    required this.isSellerReply,
    this.createdAt,
  });

  factory ListingCommentReplyEntity.fromJson(Map<String, dynamic> json) {
    return ListingCommentReplyEntity(
      id: json['id']?.toString() ?? '',
      authorUserId: json['authorUserId']?.toString() ?? '',
      authorDisplayName: json['authorDisplayName']?.toString() ?? 'مستخدم',
      authorAvatarUrl: json['authorAvatarUrl']?.toString(),
      body: json['body']?.toString() ?? '',
      isSellerReply: json['isSellerReply'] == true,
      createdAt: DateTime.tryParse(json['createdAt']?.toString() ?? ''),
    );
  }
}

class ListingCommentEntity {
  final String id;
  final String listingId;
  final String authorUserId;
  final String authorDisplayName;
  final String? authorAvatarUrl;
  final String body;
  final bool isSellerReply;
  final bool isPinned;
  final DateTime? createdAt;
  final List<ListingCommentReplyEntity> replies;

  const ListingCommentEntity({
    required this.id,
    required this.listingId,
    required this.authorUserId,
    required this.authorDisplayName,
    this.authorAvatarUrl,
    required this.body,
    required this.isSellerReply,
    required this.isPinned,
    this.createdAt,
    this.replies = const [],
  });

  factory ListingCommentEntity.fromJson(Map<String, dynamic> json) {
    return ListingCommentEntity(
      id: json['id']?.toString() ?? '',
      listingId: json['listingId']?.toString() ?? '',
      authorUserId: json['authorUserId']?.toString() ?? '',
      authorDisplayName: json['authorDisplayName']?.toString() ?? 'مستخدم',
      authorAvatarUrl: json['authorAvatarUrl']?.toString(),
      body: json['body']?.toString() ?? '',
      isSellerReply: json['isSellerReply'] == true,
      isPinned: json['isPinned'] == true,
      createdAt: DateTime.tryParse(json['createdAt']?.toString() ?? ''),
      replies: (json['replies'] as List? ?? const [])
          .whereType<Map>()
          .map(
            (e) => ListingCommentReplyEntity.fromJson(
              Map<String, dynamic>.from(e),
            ),
          )
          .toList(),
    );
  }
}

class ListingCommentsPageEntity {
  final List<ListingCommentEntity> items;
  final String? nextCursor;
  final bool hasMore;

  const ListingCommentsPageEntity({
    required this.items,
    this.nextCursor,
    required this.hasMore,
  });

  factory ListingCommentsPageEntity.fromJson(Map<String, dynamic> json) {
    return ListingCommentsPageEntity(
      items: (json['items'] as List? ?? const [])
          .whereType<Map>()
          .map((e) => ListingCommentEntity.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
      nextCursor: json['nextCursor']?.toString(),
      hasMore: json['hasMore'] == true,
    );
  }
}

class ReviewEligibilityEntity {
  final bool eligible;
  final String reasonCode;
  final String? eligibilitySource;
  final bool hasExistingReview;
  final String? existingReviewId;

  const ReviewEligibilityEntity({
    required this.eligible,
    required this.reasonCode,
    this.eligibilitySource,
    required this.hasExistingReview,
    this.existingReviewId,
  });

  factory ReviewEligibilityEntity.fromJson(Map<String, dynamic> json) {
    return ReviewEligibilityEntity(
      eligible: json['eligible'] == true,
      reasonCode: json['reasonCode']?.toString() ?? 'no_verified_interaction',
      eligibilitySource: json['eligibilitySource']?.toString(),
      hasExistingReview: json['hasExistingReview'] == true,
      existingReviewId: json['existingReviewId']?.toString(),
    );
  }
}

class ListingReviewEntity {
  final String id;
  final String listingId;
  final String reviewerUserId;
  final String reviewerDisplayName;
  final String? reviewerAvatarUrl;
  final int rating;
  final String? comment;
  final bool isVerified;
  final String? sellerReply;
  final DateTime? createdAt;

  const ListingReviewEntity({
    required this.id,
    required this.listingId,
    required this.reviewerUserId,
    required this.reviewerDisplayName,
    this.reviewerAvatarUrl,
    required this.rating,
    this.comment,
    required this.isVerified,
    this.sellerReply,
    this.createdAt,
  });

  factory ListingReviewEntity.fromJson(Map<String, dynamic> json) {
    return ListingReviewEntity(
      id: json['id']?.toString() ?? '',
      listingId: json['listingId']?.toString() ?? '',
      reviewerUserId: json['reviewerUserId']?.toString() ?? '',
      reviewerDisplayName: json['reviewerDisplayName']?.toString() ?? 'مشتري',
      reviewerAvatarUrl: json['reviewerAvatarUrl']?.toString(),
      rating: (json['rating'] as num?)?.toInt() ?? 5,
      comment: json['comment']?.toString(),
      isVerified: json['isVerified'] == true,
      sellerReply: json['sellerReply']?.toString(),
      createdAt: DateTime.tryParse(json['createdAt']?.toString() ?? ''),
    );
  }
}

class ListingReviewsSummaryEntity {
  final double averageRating;
  final int totalReviews;
  final Map<int, int> distribution;

  const ListingReviewsSummaryEntity({
    required this.averageRating,
    required this.totalReviews,
    required this.distribution,
  });

  factory ListingReviewsSummaryEntity.fromJson(Map<String, dynamic> json) {
    final rawDist = Map<String, dynamic>.from(json['distribution'] as Map? ?? {});
    final dist = <int, int>{1: 0, 2: 0, 3: 0, 4: 0, 5: 0};
    for (final entry in rawDist.entries) {
      final star = int.tryParse(entry.key);
      if (star != null) dist[star] = (entry.value as num?)?.toInt() ?? 0;
    }
    return ListingReviewsSummaryEntity(
      averageRating: (json['averageRating'] as num?)?.toDouble() ?? 0.0,
      totalReviews: (json['totalReviews'] as num?)?.toInt() ?? 0,
      distribution: dist,
    );
  }
}

class ListingReviewsPageEntity {
  final ListingReviewsSummaryEntity summary;
  final List<ListingReviewEntity> items;
  final String? nextCursor;
  final bool hasMore;

  const ListingReviewsPageEntity({
    required this.summary,
    required this.items,
    this.nextCursor,
    required this.hasMore,
  });

  factory ListingReviewsPageEntity.fromJson(Map<String, dynamic> json) {
    return ListingReviewsPageEntity(
      summary: ListingReviewsSummaryEntity.fromJson(
        Map<String, dynamic>.from(json['summary'] as Map? ?? {}),
      ),
      items: (json['items'] as List? ?? const [])
          .whereType<Map>()
          .map((e) => ListingReviewEntity.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
      nextCursor: json['nextCursor']?.toString(),
      hasMore: json['hasMore'] == true,
    );
  }
}
