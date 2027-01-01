import 'package:dio/dio.dart';
import 'package:market_space/core/network/api_client.dart';

class SellerReelSummary {
  const SellerReelSummary({
    required this.id,
    required this.title,
    required this.sectionSlug,
    required this.moderationStatus,
    required this.publicationStatus,
    required this.processingStatus,
    this.thumbnailUrl,
    this.viewsCount = 0,
    this.likesCount = 0,
    this.commentsCount = 0,
    this.savesCount = 0,
    this.sharesCount = 0,
  });

  final String id;
  final String title;
  final String sectionSlug;
  final String moderationStatus;
  final String publicationStatus;
  final String processingStatus;
  final String? thumbnailUrl;
  final int viewsCount;
  final int likesCount;
  final int commentsCount;
  final int savesCount;
  final int sharesCount;

  factory SellerReelSummary.fromJson(Map<String, dynamic> json) {
    final asset = json['videoAsset'];
    return SellerReelSummary(
      id: (json['id'] ?? '').toString(),
      title: (json['title'] ?? '').toString(),
      sectionSlug: (json['sectionSlug'] ?? '').toString(),
      moderationStatus: (json['moderationStatus'] ?? 'DRAFT').toString(),
      publicationStatus: (json['publicationStatus'] ?? 'UNPUBLISHED').toString(),
      processingStatus: (json['processingStatus'] ?? 'UPLOADING').toString(),
      thumbnailUrl: asset is Map
          ? asset['streamThumbnailUrl']?.toString()
          : json['coverImageUrl']?.toString(),
      viewsCount: (json['viewsCount'] as num?)?.toInt() ?? 0,
      likesCount: (json['likesCount'] as num?)?.toInt() ?? 0,
      commentsCount: (json['commentsCount'] as num?)?.toInt() ?? 0,
      savesCount: (json['savesCount'] as num?)?.toInt() ?? 0,
      sharesCount: (json['sharesCount'] as num?)?.toInt() ?? 0,
    );
  }
}

class SellerReelUploadSession {
  const SellerReelUploadSession({
    required this.assetId,
    required this.streamUid,
    required this.uploadUrl,
    required this.maxDurationSeconds,
    required this.expiresAt,
  });

  final String assetId;
  final String streamUid;
  final String uploadUrl;
  final int maxDurationSeconds;
  final DateTime? expiresAt;

  bool get isExpired {
    final exp = expiresAt;
    if (exp == null) return false;
    return !exp.isAfter(DateTime.now());
  }

  factory SellerReelUploadSession.fromJson(Map<String, dynamic> json) {
    return SellerReelUploadSession(
      assetId: (json['assetId'] ?? json['id'] ?? '').toString(),
      streamUid: (json['streamUid'] ?? '').toString(),
      uploadUrl: (json['uploadUrl'] ?? '').toString(),
      maxDurationSeconds: (json['maxDurationSeconds'] as num?)?.toInt() ?? 60,
      expiresAt: json['expiresAt'] != null
          ? DateTime.tryParse(json['expiresAt'].toString())
          : null,
    );
  }
}

/// Real Backend client for `/api/v1/seller/reels/*`.
/// Never contains Cloudflare credentials or mock production data.
class SellerReelsRemoteDataSource {
  const SellerReelsRemoteDataSource({required this.apiClient});

  final ApiClient apiClient;

  Map<String, dynamic> _unwrapMap(dynamic raw) {
    if (raw is Map && raw['data'] is Map) {
      return Map<String, dynamic>.from(raw['data'] as Map);
    }
    if (raw is Map) {
      return Map<String, dynamic>.from(raw);
    }
    return const <String, dynamic>{};
  }

  Future<List<SellerReelSummary>> listSellerReels({
    String? sectionSlug,
    String? moderationStatus,
    int page = 1,
    int limit = 20,
  }) async {
    final response = await apiClient.get(
      '/seller/reels',
      queryParameters: {
        'page': page,
        'limit': limit,
        if (sectionSlug != null && sectionSlug.isNotEmpty)
          'sectionSlug': sectionSlug,
        if (moderationStatus != null && moderationStatus.isNotEmpty)
          'moderationStatus': moderationStatus,
      },
    );
    final data = _unwrapMap(response.data);
    final rawItems = data['items'];
    if (rawItems is! List) return const <SellerReelSummary>[];
    return rawItems
        .whereType<Map>()
        .map((m) => SellerReelSummary.fromJson(Map<String, dynamic>.from(m)))
        .toList(growable: false);
  }

  Future<SellerReelUploadSession> createUploadSession({
    required String sectionSlug,
    int maxDurationSeconds = 60,
  }) async {
    final response = await apiClient.post(
      '/seller/reels/upload-session',
      data: {
        'sectionSlug': sectionSlug,
        'maxDurationSeconds': maxDurationSeconds,
      },
    );
    return SellerReelUploadSession.fromJson(_unwrapMap(response.data));
  }

  Future<SellerReelSummary> createReel({
    required String assetId,
    required String sectionSlug,
    required String title,
    String? caption,
    List<String>? tags,
    String? linkedListingId,
    String language = 'ar',
  }) async {
    final response = await apiClient.post(
      '/seller/reels',
      data: {
        'assetId': assetId,
        'sectionSlug': sectionSlug,
        'title': title,
        if (caption != null && caption.trim().isNotEmpty)
          'caption': caption.trim(),
        if (tags != null && tags.isNotEmpty) 'tags': tags,
        if (linkedListingId != null && linkedListingId.trim().isNotEmpty)
          'linkedListingId': linkedListingId.trim(),
        'language': language,
      },
    );
    return SellerReelSummary.fromJson(_unwrapMap(response.data));
  }

  Future<void> deleteReel(String reelId) async {
    await apiClient.delete('/seller/reels/$reelId');
  }

  /// Direct upload to Cloudflare Stream one-time URL with progress & cancel.
  Future<void> uploadVideoFile({
    required String uploadUrl,
    required String filePath,
    required ProgressCallback onSendProgress,
    CancelToken? cancelToken,
  }) async {
    final dio = Dio();
    final formData = FormData.fromMap({
      'file': await MultipartFile.fromFile(filePath),
    });
    await dio.post(
      uploadUrl,
      data: formData,
      onSendProgress: onSendProgress,
      cancelToken: cancelToken,
    );
  }
}
