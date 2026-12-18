import 'package:material_ui/material_ui.dart';

class HomeWidgetConfigModel {
  final String id;
  final String widgetKey;
  final String titleAr;
  final String titleEn;
  final String? subtitleAr;
  final String? subtitleEn;
  final int sortOrder;
  final String layout;
  final int itemLimit;
  final String audience;
  final Map<String, dynamic> settings;

  const HomeWidgetConfigModel({
    required this.id,
    required this.widgetKey,
    required this.titleAr,
    required this.titleEn,
    this.subtitleAr,
    this.subtitleEn,
    required this.sortOrder,
    this.layout = 'default',
    this.itemLimit = 10,
    this.audience = 'all',
    this.settings = const {},
  });

  String title({required bool isArabic}) =>
      isArabic && titleAr.isNotEmpty ? titleAr : titleEn;

  String? subtitle({required bool isArabic}) =>
      isArabic ? (subtitleAr ?? subtitleEn) : (subtitleEn ?? subtitleAr);

  factory HomeWidgetConfigModel.fromJson(Map<String, dynamic> json) {
    return HomeWidgetConfigModel(
      id: (json['id'] ?? '').toString(),
      widgetKey: (json['widgetKey'] ?? '').toString(),
      titleAr: (json['titleAr'] ?? '').toString(),
      titleEn: (json['titleEn'] ?? '').toString(),
      subtitleAr: json['subtitleAr']?.toString(),
      subtitleEn: json['subtitleEn']?.toString(),
      sortOrder: (json['sortOrder'] as num?)?.toInt() ?? 0,
      layout: (json['layout'] ?? 'default').toString(),
      itemLimit: (json['itemLimit'] as num?)?.toInt() ?? 10,
      audience: (json['audience'] ?? 'all').toString(),
      settings: json['settings'] is Map
          ? Map<String, dynamic>.from(json['settings'] as Map)
          : const {},
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'widgetKey': widgetKey,
        'titleAr': titleAr,
        'titleEn': titleEn,
        'subtitleAr': subtitleAr,
        'subtitleEn': subtitleEn,
        'sortOrder': sortOrder,
        'layout': layout,
        'itemLimit': itemLimit,
        'audience': audience,
        'settings': settings,
      };
}

class HomeShortcutModel {
  final String id;
  final String titleAr;
  final String titleEn;
  final String? subtitleAr;
  final String? subtitleEn;
  final String iconName;
  final String? imageUrl;
  final String backgroundColor;
  final String textColor;
  final String destinationType;
  final String destinationRoute;
  final String? destinationSlug;
  final String size; // small, medium, large
  final int sortOrder;

  const HomeShortcutModel({
    required this.id,
    required this.titleAr,
    required this.titleEn,
    this.subtitleAr,
    this.subtitleEn,
    this.iconName = 'category',
    this.imageUrl,
    this.backgroundColor = '#EEF4FF',
    this.textColor = '#0F2A56',
    this.destinationType = 'route',
    required this.destinationRoute,
    this.destinationSlug,
    this.size = 'medium',
    this.sortOrder = 0,
  });

  String title({required bool isArabic}) =>
      isArabic && titleAr.isNotEmpty ? titleAr : titleEn;

  String? subtitle({required bool isArabic}) =>
      isArabic ? (subtitleAr ?? subtitleEn) : (subtitleEn ?? subtitleAr);

  Color get resolvedBgColor => _parseHex(backgroundColor, const Color(0xFFEEF4FF));
  Color get resolvedTextColor => _parseHex(textColor, const Color(0xFF0F2A56));

  factory HomeShortcutModel.fromJson(Map<String, dynamic> json) {
    return HomeShortcutModel(
      id: (json['id'] ?? '').toString(),
      titleAr: (json['titleAr'] ?? '').toString(),
      titleEn: (json['titleEn'] ?? '').toString(),
      subtitleAr: json['subtitleAr']?.toString(),
      subtitleEn: json['subtitleEn']?.toString(),
      iconName: (json['iconName'] ?? 'category').toString(),
      imageUrl: json['imageUrl']?.toString(),
      backgroundColor: (json['backgroundColor'] ?? '#EEF4FF').toString(),
      textColor: (json['textColor'] ?? '#0F2A56').toString(),
      destinationType: (json['destinationType'] ?? 'route').toString(),
      destinationRoute: (json['destinationRoute'] ?? '/search').toString(),
      destinationSlug: json['destinationSlug']?.toString(),
      size: (json['size'] ?? 'medium').toString(),
      sortOrder: (json['sortOrder'] as num?)?.toInt() ?? 0,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'titleAr': titleAr,
        'titleEn': titleEn,
        'subtitleAr': subtitleAr,
        'subtitleEn': subtitleEn,
        'iconName': iconName,
        'imageUrl': imageUrl,
        'backgroundColor': backgroundColor,
        'textColor': textColor,
        'destinationType': destinationType,
        'destinationRoute': destinationRoute,
        'destinationSlug': destinationSlug,
        'size': size,
        'sortOrder': sortOrder,
      };
}

class HomeBannerStyleConfig {
  final String template; // hero_overlay, split_card, glass_card, minimal_card, image_only
  final double borderRadius;
  final String heightPreset; // compact, standard, tall
  final String secondaryColor;
  final String gradientDirection; // horizontal, vertical, diagonal
  final double overlayOpacity;
  final String textColor;
  final String textAlign; // start, center, end
  final String? badgeAr;
  final String? badgeEn;
  final String badgeColor;
  final String ctaStyle; // pill, rounded, outline, none
  final String ctaBgColor;
  final String ctaTextColor;

  const HomeBannerStyleConfig({
    this.template = 'hero_overlay',
    this.borderRadius = 20,
    this.heightPreset = 'standard',
    this.secondaryColor = '#1E3A8A',
    this.gradientDirection = 'horizontal',
    this.overlayOpacity = 0.72,
    this.textColor = '#FFFFFF',
    this.textAlign = 'start',
    this.badgeAr,
    this.badgeEn,
    this.badgeColor = '#1E3A8A',
    this.ctaStyle = 'pill',
    this.ctaBgColor = '#FFFFFF',
    this.ctaTextColor = '#0F2A56',
  });

  String? badge({required bool isArabic}) {
    final val = isArabic ? (badgeAr ?? badgeEn) : (badgeEn ?? badgeAr);
    return (val != null && val.trim().isNotEmpty) ? val.trim() : null;
  }

  Color get resolvedSecondaryColor =>
      _parseHex(secondaryColor, const Color(0xFF1E3A8A));
  Color get resolvedTextColor => _parseHex(textColor, Colors.white);
  Color get resolvedBadgeColor =>
      _parseHex(badgeColor, const Color(0xFF1E3A8A));
  Color get resolvedCtaBgColor => _parseHex(ctaBgColor, Colors.white);
  Color get resolvedCtaTextColor =>
      _parseHex(ctaTextColor, const Color(0xFF0F2A56));

  factory HomeBannerStyleConfig.fromJson(Map<String, dynamic>? json) {
    if (json == null || json.isEmpty) return const HomeBannerStyleConfig();
    return HomeBannerStyleConfig(
      template: (json['template'] ?? 'hero_overlay').toString(),
      borderRadius: ((json['borderRadius'] as num?)?.toDouble() ?? 20.0)
          .clamp(0.0, 40.0),
      heightPreset: (json['heightPreset'] ?? 'standard').toString(),
      secondaryColor: (json['secondaryColor'] ?? '#1E3A8A').toString(),
      gradientDirection: (json['gradientDirection'] ?? 'horizontal').toString(),
      overlayOpacity: ((json['overlayOpacity'] as num?)?.toDouble() ?? 0.72)
          .clamp(0.0, 1.0),
      textColor: (json['textColor'] ?? '#FFFFFF').toString(),
      textAlign: (json['textAlign'] ?? 'start').toString(),
      badgeAr: json['badgeAr']?.toString(),
      badgeEn: json['badgeEn']?.toString(),
      badgeColor: (json['badgeColor'] ?? '#1E3A8A').toString(),
      ctaStyle: (json['ctaStyle'] ?? 'pill').toString(),
      ctaBgColor: (json['ctaBgColor'] ?? '#FFFFFF').toString(),
      ctaTextColor: (json['ctaTextColor'] ?? '#0F2A56').toString(),
    );
  }

  Map<String, dynamic> toJson() => {
        'template': template,
        'borderRadius': borderRadius,
        'heightPreset': heightPreset,
        'secondaryColor': secondaryColor,
        'gradientDirection': gradientDirection,
        'overlayOpacity': overlayOpacity,
        'textColor': textColor,
        'textAlign': textAlign,
        'badgeAr': badgeAr,
        'badgeEn': badgeEn,
        'badgeColor': badgeColor,
        'ctaStyle': ctaStyle,
        'ctaBgColor': ctaBgColor,
        'ctaTextColor': ctaTextColor,
      };
}

class HomePromoBannerModel {
  final String id;
  final String titleAr;
  final String titleEn;
  final String? descriptionAr;
  final String? descriptionEn;
  final String imageUrl;
  final String? ctaLabelAr;
  final String? ctaLabelEn;
  final String ctaRoute;
  final String? ctaCategorySlug;
  final String backgroundColor;
  final HomeBannerStyleConfig styleConfig;
  final int sortOrder;

  const HomePromoBannerModel({
    required this.id,
    required this.titleAr,
    required this.titleEn,
    this.descriptionAr,
    this.descriptionEn,
    required this.imageUrl,
    this.ctaLabelAr,
    this.ctaLabelEn,
    this.ctaRoute = '/search',
    this.ctaCategorySlug,
    this.backgroundColor = '#0F2A56',
    this.styleConfig = const HomeBannerStyleConfig(),
    this.sortOrder = 0,
  });

  String title({required bool isArabic}) =>
      isArabic && titleAr.isNotEmpty ? titleAr : titleEn;

  String? description({required bool isArabic}) =>
      isArabic ? (descriptionAr ?? descriptionEn) : (descriptionEn ?? descriptionAr);

  String? ctaLabel({required bool isArabic}) =>
      isArabic ? (ctaLabelAr ?? ctaLabelEn) : (ctaLabelEn ?? ctaLabelAr);

  Color get resolvedBgColor => _parseHex(backgroundColor, const Color(0xFF0F2A56));

  factory HomePromoBannerModel.fromJson(Map<String, dynamic> json) {
    return HomePromoBannerModel(
      id: (json['id'] ?? '').toString(),
      titleAr: (json['titleAr'] ?? '').toString(),
      titleEn: (json['titleEn'] ?? '').toString(),
      descriptionAr: json['descriptionAr']?.toString(),
      descriptionEn: json['descriptionEn']?.toString(),
      imageUrl: (json['imageUrl'] ?? '').toString(),
      ctaLabelAr: json['ctaLabelAr']?.toString(),
      ctaLabelEn: json['ctaLabelEn']?.toString(),
      ctaRoute: (json['ctaRoute'] ?? '/search').toString(),
      ctaCategorySlug: json['ctaCategorySlug']?.toString(),
      backgroundColor: (json['backgroundColor'] ?? '#0F2A56').toString(),
      styleConfig: HomeBannerStyleConfig.fromJson(
        json['styleConfig'] is Map
            ? Map<String, dynamic>.from(json['styleConfig'] as Map)
            : null,
      ),
      sortOrder: (json['sortOrder'] as num?)?.toInt() ?? 0,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'titleAr': titleAr,
        'titleEn': titleEn,
        'descriptionAr': descriptionAr,
        'descriptionEn': descriptionEn,
        'imageUrl': imageUrl,
        'ctaLabelAr': ctaLabelAr,
        'ctaLabelEn': ctaLabelEn,
        'ctaRoute': ctaRoute,
        'ctaCategorySlug': ctaCategorySlug,
        'backgroundColor': backgroundColor,
        'styleConfig': styleConfig.toJson(),
        'sortOrder': sortOrder,
      };
}

class HomeCmsConfigModel {
  final int version;
  final String etag;
  final List<HomeWidgetConfigModel> widgets;
  final List<HomeShortcutModel> shortcuts;
  final List<HomePromoBannerModel> banners;

  const HomeCmsConfigModel({
    required this.version,
    required this.etag,
    required this.widgets,
    required this.shortcuts,
    required this.banners,
  });

  factory HomeCmsConfigModel.fromJson(Map<String, dynamic> json) {
    final rawWidgets =
        json['widgets'] is List ? json['widgets'] as List : const [];
    final rawShortcuts =
        json['shortcuts'] is List ? json['shortcuts'] as List : const [];
    final rawBanners =
        json['banners'] is List ? json['banners'] as List : const [];

    return HomeCmsConfigModel(
      version: (json['version'] as num?)?.toInt() ?? 0,
      etag: (json['etag'] ?? '').toString(),
      widgets: rawWidgets
          .whereType<Map>()
          .map(
            (m) => HomeWidgetConfigModel.fromJson(Map<String, dynamic>.from(m)),
          )
          .toList()
        ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder)),
      shortcuts: rawShortcuts
          .whereType<Map>()
          .map((m) => HomeShortcutModel.fromJson(Map<String, dynamic>.from(m)))
          .toList()
        ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder)),
      banners: rawBanners
          .whereType<Map>()
          .map(
            (m) => HomePromoBannerModel.fromJson(Map<String, dynamic>.from(m)),
          )
          .toList()
        ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder)),
    );
  }

  Map<String, dynamic> toJson() => {
        'version': version,
        'etag': etag,
        'widgets': widgets.map((w) => w.toJson()).toList(),
        'shortcuts': shortcuts.map((s) => s.toJson()).toList(),
        'banners': banners.map((b) => b.toJson()).toList(),
      };

  /// Returns widgets in Deal One's commercial priority order:
  /// Header -> Search -> Main Categories -> Featured Offers ->
  /// Most Requested Services -> Most Requested Offers -> Remaining sections.
  ///
  /// Preserves all enabled CMS sections, titles, layouts, and limits while
  /// ensuring legacy cached/DB configs upgrade seamlessly without duplication.
  List<HomeWidgetConfigModel> get orderedWidgets {
    const priorityOrder = <String>[
      'header',
      'search',
      'categories',
      'featured_listings',
      'most_requested_services',
      'most_requested_offers',
    ];

    final defaultsByKey = <String, HomeWidgetConfigModel>{
      for (final w in HomeCmsConfigModel.fallbackDefault().widgets)
        w.widgetKey: w,
    };

    final byKey = <String, HomeWidgetConfigModel>{};
    final remaining = <HomeWidgetConfigModel>[];

    for (final w in widgets) {
      if (w.widgetKey == 'recommended_listings') {
        // Replaced by distinct `most_requested_services` & `most_requested_offers`
        // sections so products and services are never mixed or duplicated.
        continue;
      }
      if (priorityOrder.contains(w.widgetKey)) {
        byKey.putIfAbsent(w.widgetKey, () => w);
      } else {
        remaining.add(w);
      }
    }

    final result = <HomeWidgetConfigModel>[];
    for (final key in priorityOrder) {
      final resolved = byKey[key] ?? defaultsByKey[key];
      if (resolved != null) {
        result.add(resolved);
      }
    }
    result.addAll(remaining);
    return result;
  }

  /// Safe offline fallback layout matching Deal One's modular Home structure
  /// (never includes reservations).
  factory HomeCmsConfigModel.fallbackDefault() {
    return const HomeCmsConfigModel(
      version: 0,
      etag: 'fallback',
      widgets: [
        HomeWidgetConfigModel(
          id: 'default-header',
          widgetKey: 'header',
          titleAr: 'رأس الصفحة الرئيسية',
          titleEn: 'Home Header',
          sortOrder: 0,
        ),
        HomeWidgetConfigModel(
          id: 'default-search',
          widgetKey: 'search',
          titleAr: 'ابحث في ديل ون',
          titleEn: 'Search Deal One',
          sortOrder: 1,
        ),
        HomeWidgetConfigModel(
          id: 'default-categories',
          widgetKey: 'categories',
          titleAr: 'الأقسام الرئيسية',
          titleEn: 'Main Categories',
          sortOrder: 2,
          layout: 'grid_2x3',
          itemLimit: 6,
        ),
        HomeWidgetConfigModel(
          id: 'default-featured',
          widgetKey: 'featured_listings',
          titleAr: 'العروض المميزة',
          titleEn: 'Featured Offers',
          sortOrder: 3,
          layout: 'horizontal',
          itemLimit: 8,
        ),
        HomeWidgetConfigModel(
          id: 'default-most-requested-services',
          widgetKey: 'most_requested_services',
          titleAr: 'الخدمات الأكثر طلبًا',
          titleEn: 'Most Requested Services',
          sortOrder: 4,
          layout: 'grid',
          itemLimit: 4,
        ),
        HomeWidgetConfigModel(
          id: 'default-most-requested-offers',
          widgetKey: 'most_requested_offers',
          titleAr: 'العروض الأكثر طلبًا',
          titleEn: 'Most Requested Offers',
          sortOrder: 5,
          layout: 'horizontal',
          itemLimit: 8,
        ),
        HomeWidgetConfigModel(
          id: 'default-promo',
          widgetKey: 'promo_banners',
          titleAr: 'العروض الترويجية',
          titleEn: 'Promotional Offers',
          sortOrder: 6,
          layout: 'carousel',
          itemLimit: 5,
        ),
        HomeWidgetConfigModel(
          id: 'default-showcase',
          widgetKey: 'showcase_categories',
          titleAr: 'أقسام مميزة',
          titleEn: 'Featured Showcases',
          sortOrder: 7,
          itemLimit: 4,
        ),
        HomeWidgetConfigModel(
          id: 'default-trust',
          widgetKey: 'trust_verification',
          titleAr: 'تداول بأمان مع بائعين موثقين',
          titleEn: 'Trade Safely with Verified Sellers',
          sortOrder: 8,
          layout: 'card',
        ),
        HomeWidgetConfigModel(
          id: 'default-latest',
          widgetKey: 'latest_listings',
          titleAr: 'أحدث الإعلانات',
          titleEn: 'Latest Listings',
          sortOrder: 9,
          layout: 'grid',
          itemLimit: 12,
        ),
      ],
      shortcuts: [
        HomeShortcutModel(
          id: 'sc-re',
          titleAr: 'العقارات',
          titleEn: 'Real Estate',
          iconName: 'home_work',
          backgroundColor: '#EEF4FF',
          textColor: '#0F2A56',
          destinationType: 'section',
          destinationRoute: '/real-estate',
          destinationSlug: 'real-estate',
          sortOrder: 0,
        ),
        HomeShortcutModel(
          id: 'sc-cars',
          titleAr: 'السيارات',
          titleEn: 'Cars',
          iconName: 'directions_car',
          backgroundColor: '#FFF4ED',
          textColor: '#9A3412',
          destinationType: 'section',
          destinationRoute: '/cars',
          destinationSlug: 'cars',
          sortOrder: 1,
        ),
        HomeShortcutModel(
          id: 'sc-services',
          titleAr: 'الخدمات',
          titleEn: 'Services',
          iconName: 'handyman',
          backgroundColor: '#ECFDF5',
          textColor: '#065F46',
          destinationType: 'section',
          destinationRoute: '/home-services',
          destinationSlug: 'home-services',
          sortOrder: 2,
        ),
        HomeShortcutModel(
          id: 'sc-bm',
          titleAr: 'مواد البناء',
          titleEn: 'Building Materials',
          iconName: 'construction',
          backgroundColor: '#FEF3C7',
          textColor: '#92400E',
          destinationType: 'section',
          destinationRoute: '/building-materials',
          destinationSlug: 'building-materials',
          sortOrder: 3,
        ),
        HomeShortcutModel(
          id: 'sc-app',
          titleAr: 'الأجهزة والأثاث',
          titleEn: 'Appliances',
          iconName: 'chair',
          backgroundColor: '#F3E8FF',
          textColor: '#6B21A8',
          destinationType: 'section',
          destinationRoute: '/home-appliances',
          destinationSlug: 'home-appliances',
          sortOrder: 4,
        ),
        HomeShortcutModel(
          id: 'sc-fashion',
          titleAr: 'الأزياء',
          titleEn: 'Fashion',
          iconName: 'checkroom',
          backgroundColor: '#FCE7F3',
          textColor: '#9D174D',
          destinationType: 'section',
          destinationRoute: '/fashion',
          destinationSlug: 'fashion',
          sortOrder: 5,
        ),
        HomeShortcutModel(
          id: 'sc-fav',
          titleAr: 'المفضلة',
          titleEn: 'Favorites',
          iconName: 'favorite',
          backgroundColor: '#FEF2F2',
          textColor: '#991B1B',
          destinationType: 'route',
          destinationRoute: '/favorites',
          sortOrder: 6,
        ),
      ],
      banners: [],
    );
  }
}

Color _parseHex(String hex, Color fallback) {
  final clean = hex.replaceFirst('#', '').trim();
  if (clean.length == 6) {
    final val = int.tryParse('FF$clean', radix: 16);
    if (val != null) return Color(val);
  }
  return fallback;
}
