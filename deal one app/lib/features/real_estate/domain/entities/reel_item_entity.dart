class ReelItemEntity {
  final String listingId;
  final String title;
  final double price;
  final String currency;
  final String cityName;
  final String governorateName;
  final String areaName;
  final String? listingKind;
  final String? categorySlug;
  final String? categoryNameAr;
  final String? categoryNameEn;
  final String? videoHlsUrl;
  final String? videoStreamUid;
  final String? posterImageUrl;
  final String sellerName;
  final String? sellerAvatarUrl;
  final DateTime? refreshedAt;
  final int favoritesCount;
  final Map<String, dynamic> attributes;

  const ReelItemEntity({
    required this.listingId,
    required this.title,
    required this.price,
    this.currency = 'EGP',
    required this.cityName,
    required this.governorateName,
    this.areaName = '',
    this.listingKind,
    this.categorySlug,
    this.categoryNameAr,
    this.categoryNameEn,
    this.videoHlsUrl,
    this.videoStreamUid,
    this.posterImageUrl,
    required this.sellerName,
    this.sellerAvatarUrl,
    this.refreshedAt,
    this.favoritesCount = 0,
    this.attributes = const {},
  });

  String get locationDisplay {
    final parts = <String>[
      if (areaName.trim().isNotEmpty) areaName.trim(),
      if (cityName.trim().isNotEmpty && cityName.trim() != areaName.trim())
        cityName.trim(),
      if (governorateName.trim().isNotEmpty &&
          governorateName.trim() != cityName.trim())
        governorateName.trim(),
    ];
    return parts.join('، ');
  }

  /// Real operation type (`sale` / `rent`) only when backend returned it.
  bool? get isRent {
    final kind = listingKind?.toLowerCase();
    if (kind == 'rent') return true;
    if (kind == 'sale') return false;
    if (categorySlug != null && categorySlug!.contains('rent')) return true;
    if (categorySlug != null && categorySlug!.contains('sale')) return false;
    return null;
  }

  /// Real area (m²) only when present in listing attributes.
  num? get areaSqm {
    final raw =
        attributes['area_sqm'] ??
        attributes['land_area_sqm'] ??
        attributes['area'];
    if (raw is num && raw > 0) return raw;
    final parsed = num.tryParse(raw?.toString() ?? '');
    return parsed != null && parsed > 0 ? parsed : null;
  }

  /// Derives a Cloudflare Stream thumbnail URL when streamUid is available
  /// and no explicit posterImageUrl was returned.
  String? get effectivePosterUrl {
    if (posterImageUrl != null && posterImageUrl!.isNotEmpty) {
      return posterImageUrl;
    }
    if (videoHlsUrl != null &&
        videoHlsUrl!.isNotEmpty &&
        !videoHlsUrl!.endsWith('.m3u8')) {
      return videoHlsUrl;
    }
    final uid = streamUid;
    if (uid != null) {
      return 'https://videodelivery.net/$uid/thumbnails/thumbnail.jpg';
    }
    return null;
  }

  /// Normalized Cloudflare Stream UID (storage keys may be `cloudflare-stream/<uid>`).
  String? get streamUid {
    final raw = videoStreamUid?.trim();
    if (raw == null || raw.isEmpty) return null;
    final slash = raw.lastIndexOf('/');
    final uid = slash >= 0 ? raw.substring(slash + 1) : raw;
    return uid.isEmpty ? null : uid;
  }
}

class ReelsFeedPageResult {
  final List<ReelItemEntity> items;
  final String? nextCursor;

  const ReelsFeedPageResult({
    required this.items,
    this.nextCursor,
  });

  bool get hasMore => nextCursor != null && nextCursor!.isNotEmpty;
}
