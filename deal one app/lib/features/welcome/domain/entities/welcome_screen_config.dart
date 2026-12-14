enum WelcomeComponentType {
  header('HEADER'),
  heroBanner('HERO_BANNER'),
  announcement('ANNOUNCEMENT'),
  promoCards('PROMO_CARDS'),
  categoriesPreview('CATEGORIES_PREVIEW'),
  featuredItems('FEATURED_ITEMS'),
  ctaButtons('CTA_BUTTONS'),
  footer('FOOTER'),
  customSection('CUSTOM_SECTION'),
  unknown('UNKNOWN');

  final String wireValue;
  const WelcomeComponentType(this.wireValue);

  static WelcomeComponentType fromWire(String? raw) {
    if (raw == null || raw.isEmpty) return WelcomeComponentType.unknown;
    for (final value in WelcomeComponentType.values) {
      if (value.wireValue == raw.toUpperCase()) {
        return value;
      }
    }
    return WelcomeComponentType.unknown;
  }
}

class WelcomeComponentMedia {
  final String id;
  final String slot;
  final String url;
  final String? storageKey;
  final String? altAr;
  final String? altEn;
  final int sortOrder;

  const WelcomeComponentMedia({
    required this.id,
    required this.slot,
    required this.url,
    this.storageKey,
    this.altAr,
    this.altEn,
    this.sortOrder = 0,
  });

  factory WelcomeComponentMedia.fromJson(Map<String, dynamic> json) {
    return WelcomeComponentMedia(
      id: (json['id'] ?? '').toString(),
      slot: (json['slot'] ?? 'primary').toString(),
      url: (json['url'] ?? '').toString(),
      storageKey: json['storageKey']?.toString(),
      altAr: json['altAr']?.toString(),
      altEn: json['altEn']?.toString(),
      sortOrder: (json['sortOrder'] as num?)?.toInt() ?? 0,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'slot': slot,
        'url': url,
        'storageKey': storageKey,
        'altAr': altAr,
        'altEn': altEn,
        'sortOrder': sortOrder,
      };
}

class WelcomeComponent {
  final String id;
  final String stableKey;
  final WelcomeComponentType type;
  final String rawType;
  final int sortOrder;
  final bool isEnabled;
  final bool isVisible;
  final String? titleAr;
  final String? titleEn;
  final String? subtitleAr;
  final String? subtitleEn;
  final String? bodyAr;
  final String? bodyEn;
  final String? ctaLabelAr;
  final String? ctaLabelEn;
  final String? navigationTarget;
  final String navigationType;
  final Map<String, dynamic> styleConfig;
  final Map<String, dynamic> contentConfig;
  final int revision;
  final List<WelcomeComponentMedia> media;

  const WelcomeComponent({
    required this.id,
    required this.stableKey,
    required this.type,
    required this.rawType,
    required this.sortOrder,
    required this.isEnabled,
    required this.isVisible,
    this.titleAr,
    this.titleEn,
    this.subtitleAr,
    this.subtitleEn,
    this.bodyAr,
    this.bodyEn,
    this.ctaLabelAr,
    this.ctaLabelEn,
    this.navigationTarget,
    this.navigationType = 'route',
    this.styleConfig = const {},
    this.contentConfig = const {},
    this.revision = 1,
    this.media = const [],
  });

  String? title({required bool isArabic}) =>
      _pick(isArabic: isArabic, ar: titleAr, en: titleEn);

  String? subtitle({required bool isArabic}) =>
      _pick(isArabic: isArabic, ar: subtitleAr, en: subtitleEn);

  String? body({required bool isArabic}) =>
      _pick(isArabic: isArabic, ar: bodyAr, en: bodyEn);

  String? ctaLabel({required bool isArabic}) =>
      _pick(isArabic: isArabic, ar: ctaLabelAr, en: ctaLabelEn);

  String? get primaryImageUrl {
    for (final m in media) {
      if (m.slot == 'primary' && m.url.isNotEmpty) return m.url;
    }
    return media.isNotEmpty && media.first.url.isNotEmpty
        ? media.first.url
        : null;
  }

  static String? _pick({
    required bool isArabic,
    String? ar,
    String? en,
  }) {
    final first = isArabic ? ar : en;
    final second = isArabic ? en : ar;
    if (first != null && first.trim().isNotEmpty) return first.trim();
    if (second != null && second.trim().isNotEmpty) return second.trim();
    return null;
  }

  factory WelcomeComponent.fromJson(Map<String, dynamic> json) {
    final rawType = (json['type'] ?? '').toString();
    final rawMedia = json['media'];
    final mediaList = <WelcomeComponentMedia>[];
    if (rawMedia is List) {
      for (final item in rawMedia) {
        if (item is Map<String, dynamic>) {
          mediaList.add(WelcomeComponentMedia.fromJson(item));
        } else if (item is Map) {
          mediaList.add(
            WelcomeComponentMedia.fromJson(Map<String, dynamic>.from(item)),
          );
        }
      }
    }

    return WelcomeComponent(
      id: (json['id'] ?? '').toString(),
      stableKey: (json['stableKey'] ?? '').toString(),
      type: WelcomeComponentType.fromWire(rawType),
      rawType: rawType,
      sortOrder: (json['sortOrder'] as num?)?.toInt() ?? 0,
      isEnabled: json['isEnabled'] as bool? ?? true,
      isVisible: json['isVisible'] as bool? ?? true,
      titleAr: json['titleAr']?.toString(),
      titleEn: json['titleEn']?.toString(),
      subtitleAr: json['subtitleAr']?.toString(),
      subtitleEn: json['subtitleEn']?.toString(),
      bodyAr: json['bodyAr']?.toString(),
      bodyEn: json['bodyEn']?.toString(),
      ctaLabelAr: json['ctaLabelAr']?.toString(),
      ctaLabelEn: json['ctaLabelEn']?.toString(),
      navigationTarget: json['navigationTarget']?.toString(),
      navigationType: (json['navigationType'] ?? 'route').toString(),
      styleConfig: json['styleConfig'] is Map
          ? Map<String, dynamic>.from(json['styleConfig'] as Map)
          : const {},
      contentConfig: json['contentConfig'] is Map
          ? Map<String, dynamic>.from(json['contentConfig'] as Map)
          : const {},
      revision: (json['revision'] as num?)?.toInt() ?? 1,
      media: mediaList,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'stableKey': stableKey,
        'type': rawType,
        'sortOrder': sortOrder,
        'isEnabled': isEnabled,
        'isVisible': isVisible,
        'titleAr': titleAr,
        'titleEn': titleEn,
        'subtitleAr': subtitleAr,
        'subtitleEn': subtitleEn,
        'bodyAr': bodyAr,
        'bodyEn': bodyEn,
        'ctaLabelAr': ctaLabelAr,
        'ctaLabelEn': ctaLabelEn,
        'navigationTarget': navigationTarget,
        'navigationType': navigationType,
        'styleConfig': styleConfig,
        'contentConfig': contentConfig,
        'revision': revision,
        'media': media.map((m) => m.toJson()).toList(),
      };
}

class WelcomeScreenConfig {
  final String screenId;
  final String slug;
  final String? tenantId;
  final int version;
  final String etag;
  final DateTime? publishedAt;
  final List<WelcomeComponent> components;
  final bool isFromCache;

  const WelcomeScreenConfig({
    required this.screenId,
    required this.slug,
    this.tenantId,
    required this.version,
    required this.etag,
    this.publishedAt,
    required this.components,
    this.isFromCache = false,
  });

  WelcomeScreenConfig copyWith({bool? isFromCache}) => WelcomeScreenConfig(
        screenId: screenId,
        slug: slug,
        tenantId: tenantId,
        version: version,
        etag: etag,
        publishedAt: publishedAt,
        components: components,
        isFromCache: isFromCache ?? this.isFromCache,
      );

  factory WelcomeScreenConfig.fromJson(
    Map<String, dynamic> json, {
    bool isFromCache = false,
  }) {
    final rawComponents = json['components'];
    final parsed = <WelcomeComponent>[];
    if (rawComponents is List) {
      for (final item in rawComponents) {
        if (item is Map<String, dynamic>) {
          parsed.add(WelcomeComponent.fromJson(item));
        } else if (item is Map) {
          parsed.add(
            WelcomeComponent.fromJson(Map<String, dynamic>.from(item)),
          );
        }
      }
    }
    parsed.sort((a, b) => a.sortOrder.compareTo(b.sortOrder));

    DateTime? publishedAt;
    if (json['publishedAt'] != null) {
      publishedAt = DateTime.tryParse(json['publishedAt'].toString());
    }

    return WelcomeScreenConfig(
      screenId: (json['screenId'] ?? '').toString(),
      slug: (json['slug'] ?? 'default').toString(),
      tenantId: json['tenantId']?.toString(),
      version: (json['version'] as num?)?.toInt() ?? 0,
      etag: (json['etag'] ?? '').toString(),
      publishedAt: publishedAt,
      components: parsed,
      isFromCache: isFromCache,
    );
  }

  Map<String, dynamic> toJson() => {
        'screenId': screenId,
        'slug': slug,
        'tenantId': tenantId,
        'version': version,
        'etag': etag,
        'publishedAt': publishedAt?.toIso8601String(),
        'components': components.map((c) => c.toJson()).toList(),
      };
}
