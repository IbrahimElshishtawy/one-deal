import 'package:market_space/features/video_tours/domain/entities/video_tour_reel.dart';

class VideoTourReelModel {
  final String id;
  final String listingId;
  final String? videoUrl;
  final String? streamUid;
  final String? posterUrl;
  final String title;
  final String caption;
  final double price;
  final String currency;
  final String categorySlug;
  final String locationLabel;
  final String specsSummary;
  final String createdAtLabel;
  final int durationSeconds;
  final String creatorId;
  final String creatorName;
  final String creatorHandle;
  final String? creatorAvatarUrl;
  final bool creatorVerified;
  final String creatorBadgeSubtitle;
  final bool isFollowingCreator;
  final int likesCount;
  final int commentsCount;
  final int bookmarksCount;
  final int sharesCount;
  final bool isLiked;
  final bool isBookmarked;
  final bool isCertifiedTour;

  const VideoTourReelModel({
    required this.id,
    required this.listingId,
    this.videoUrl,
    this.streamUid,
    this.posterUrl,
    required this.title,
    required this.caption,
    required this.price,
    required this.currency,
    required this.categorySlug,
    required this.locationLabel,
    required this.specsSummary,
    required this.createdAtLabel,
    required this.durationSeconds,
    required this.creatorId,
    required this.creatorName,
    required this.creatorHandle,
    this.creatorAvatarUrl,
    required this.creatorVerified,
    required this.creatorBadgeSubtitle,
    required this.isFollowingCreator,
    required this.likesCount,
    required this.commentsCount,
    required this.bookmarksCount,
    required this.sharesCount,
    required this.isLiked,
    required this.isBookmarked,
    required this.isCertifiedTour,
  });

  factory VideoTourReelModel.fromJson(Map<String, dynamic> json) {
    final linkedListing = json['linkedListing'] is Map
        ? Map<String, dynamic>.from(json['linkedListing'] as Map)
        : const <String, dynamic>{};
    final videoAsset = json['videoAsset'] is Map
        ? Map<String, dynamic>.from(json['videoAsset'] as Map)
        : const <String, dynamic>{};
    final playback = json['playback'] is Map
        ? Map<String, dynamic>.from(json['playback'] as Map)
        : const <String, dynamic>{};
    final account = json['account'] is Map
        ? Map<String, dynamic>.from(json['account'] as Map)
        : const <String, dynamic>{};

    final listingId =
        (linkedListing['id'] ?? json['listingId'] ?? json['id'] ?? '')
            .toString();
    final id = (json['reelId'] ?? json['id'] ?? listingId).toString();
    final seller = json['seller'] is Map
        ? Map<String, dynamic>.from(json['seller'] as Map)
        : const <String, dynamic>{};
    final attributes = json['attributes'] is Map
        ? Map<String, dynamic>.from(json['attributes'] as Map)
        : const <String, dynamic>{};

    final title = (json['title'] ?? linkedListing['title'] ?? '')
        .toString()
        .trim();
    final caption = (json['caption'] ?? json['description'] ?? title)
        .toString()
        .trim();

    final areaName = (json['areaName'] ?? '').toString().trim();
    final cityName = (json['cityName'] ?? '').toString().trim();
    final govName = (json['governorateName'] ?? '').toString().trim();
    final locationParts = [
      if (govName.isNotEmpty) govName,
      if (cityName.isNotEmpty && cityName != govName) cityName,
      if (areaName.isNotEmpty && areaName != cityName) areaName,
    ];
    final locationLabel = locationParts.isNotEmpty
        ? locationParts.take(2).join(' • ')
        : 'القاهرة • التجمع';

    final streamUid =
        (videoAsset['streamUid'] ?? json['videoStreamUid'])?.toString();
    final rawPoster =
        playback['thumbnailUrl']?.toString() ??
        videoAsset['streamThumbnailUrl']?.toString() ??
        json['coverImageUrl']?.toString() ??
        json['posterUrl']?.toString() ??
        json['thumbnailUrl']?.toString() ??
        (streamUid != null && streamUid.isNotEmpty
            ? 'https://videodelivery.net/$streamUid/thumbnails/thumbnail.jpg'
            : null);

    final creatorName =
        (account['displayName'] ??
                seller['fullName'] ??
                seller['name'] ??
                'شريك معتمد')
            .toString()
            .trim();
    final rawHandle = (seller['handle'] ?? '').toString().trim();
    final creatorHandle = rawHandle.isNotEmpty
        ? (rawHandle.startsWith('@') ? rawHandle : '@$rawHandle')
        : '@${creatorName.replaceAll(RegExp(r'\s+'), '_')}';

    final specs = _buildSpecsSummary(attributes, json['specsSummary']);
    final accountVerified =
        account['verificationStatus']?.toString() == 'approved';

    return VideoTourReelModel(
      id: id,
      listingId: listingId,
      videoUrl:
          playback['hlsUrl']?.toString() ??
          json['videoHlsUrl']?.toString() ??
          json['videoUrl']?.toString(),
      streamUid: streamUid,
      posterUrl: rawPoster,
      title: title.isNotEmpty ? title : 'جولة فيديو عقارية',
      caption: caption.isNotEmpty ? caption : title,
      price: _parseDouble(linkedListing['price'] ?? json['price']),
      currency:
          (linkedListing['currency'] ?? json['currency'] ?? 'EGP').toString(),
      categorySlug:
          (json['sectionSlug'] ?? json['categorySlug'] ?? 'real-estate')
              .toString(),
      locationLabel: locationLabel,
      specsSummary: specs,
      createdAtLabel: _formatRelativeTime(
        json['publishedAt'] ?? json['refreshedAt'] ?? json['createdAt'],
      ),
      durationSeconds: _parseInt(
        videoAsset['durationSeconds'] ?? json['durationSeconds'],
        fallback: 45,
      ),
      creatorId: (account['id'] ?? seller['id'] ?? '').toString(),
      creatorName: creatorName,
      creatorHandle: creatorHandle,
      creatorAvatarUrl:
          (account['logoUrl'] ?? seller['avatarUrl'])?.toString(),
      creatorVerified:
          account.isNotEmpty ? accountVerified : seller['isVerified'] != false,
      creatorBadgeSubtitle:
          (seller['badgeSubtitle'] ?? 'شركة معتمدة').toString(),
      isFollowingCreator: seller['isFollowing'] == true,
      likesCount: _parseInt(json['likesCount'], fallback: 0),
      commentsCount: _parseInt(json['commentsCount'], fallback: 0),
      bookmarksCount: _parseInt(
        json['savesCount'] ?? json['bookmarksCount'],
        fallback: 0,
      ),
      sharesCount: _parseInt(json['sharesCount'], fallback: 0),
      isLiked: json['isLiked'] == true,
      isBookmarked: json['isSaved'] == true || json['isBookmarked'] == true,
      isCertifiedTour: json['isCertifiedTour'] != false,
    );
  }

  VideoTourReel toEntity() {
    return VideoTourReel(
      id: id,
      listingId: listingId,
      videoUrl: videoUrl,
      streamUid: streamUid,
      posterUrl: posterUrl,
      caption: caption,
      createdAtLabel: createdAtLabel,
      durationSeconds: durationSeconds,
      creator: ReelCreator(
        id: creatorId,
        displayName: creatorName,
        handle: creatorHandle,
        avatarUrl: creatorAvatarUrl,
        isVerified: creatorVerified,
        badgeSubtitle: creatorBadgeSubtitle,
        isFollowing: isFollowingCreator,
      ),
      linkedListing: LinkedListingCardData(
        listingId: listingId,
        title: title,
        specsSummary: specsSummary,
        price: price,
        currency: currency,
        thumbnailUrl: posterUrl,
        categorySlug: categorySlug,
        locationLabel: locationLabel,
      ),
      likesCount: likesCount,
      commentsCount: commentsCount,
      bookmarksCount: bookmarksCount,
      sharesCount: sharesCount,
      isLiked: isLiked,
      isBookmarked: isBookmarked,
      isCertifiedTour: isCertifiedTour,
      sectionSlug: categorySlug,
      locationLabel: locationLabel,
    );
  }

  static double _parseDouble(dynamic value) {
    if (value is num) return value.toDouble();
    return double.tryParse(value?.toString() ?? '') ?? 0;
  }

  static int _parseInt(dynamic value, {int fallback = 0}) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '') ?? fallback;
  }

  static String _buildSpecsSummary(
    Map<String, dynamic> attrs,
    dynamic directSummary,
  ) {
    if (directSummary is String && directSummary.trim().isNotEmpty) {
      return directSummary.trim();
    }
    final parts = <String>[];
    final bedrooms = attrs['bedrooms'] ?? attrs['rooms'];
    if (bedrooms != null) parts.add('$bedrooms غرف');
    final bathrooms = attrs['bathrooms'];
    if (bathrooms != null) parts.add('$bathrooms حمام');
    final areaSqm = attrs['area_sqm'] ?? attrs['area'] ?? attrs['areaSqm'];
    if (areaSqm != null) parts.add('$areaSqm م²');
    final modelYear = attrs['year'] ?? attrs['modelYear'];
    if (modelYear != null) parts.add('موديل $modelYear');
    final brand = attrs['brand'];
    if (brand != null && parts.length < 3) parts.add(brand.toString());
    return parts.take(3).join(' • ');
  }

  static String _formatRelativeTime(dynamic raw) {
    if (raw == null) return 'منذ قليل';
    final dt = DateTime.tryParse(raw.toString());
    if (dt == null) return 'منذ قليل';
    final diff = DateTime.now().difference(dt.toLocal());
    if (diff.inMinutes < 1) return 'الآن';
    if (diff.inMinutes < 60) return 'منذ ${diff.inMinutes} دقيقة';
    if (diff.inHours < 24) return 'منذ ${diff.inHours} ساعة';
    if (diff.inDays < 30) return 'منذ ${diff.inDays} يوم';
    return 'منذ ${(diff.inDays / 30).floor()} شهر';
  }
}
