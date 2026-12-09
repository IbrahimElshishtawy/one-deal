import 'package:material_ui/material_ui.dart';

/// Typed model for a single remotely managed onboarding slide.
class RemoteOnboardingSlide {
  final String id;
  final int sortOrder;
  final String titleAr;
  final String titleEn;
  final String descriptionAr;
  final String descriptionEn;
  final String ctaLabelAr;
  final String ctaLabelEn;
  final String ctaAction; // next, get_started, route, sign_up, login, home
  final String? ctaRoute;
  final bool showSkip;
  final String imageUrl;
  final String imageFit; // cover, contain, fill
  final String imageAlignment; // top, center, bottom
  final String overlayColor;
  final double overlayOpacity;

  const RemoteOnboardingSlide({
    required this.id,
    required this.sortOrder,
    required this.titleAr,
    required this.titleEn,
    required this.descriptionAr,
    required this.descriptionEn,
    required this.ctaLabelAr,
    required this.ctaLabelEn,
    required this.ctaAction,
    this.ctaRoute,
    required this.showSkip,
    required this.imageUrl,
    this.imageFit = 'cover',
    this.imageAlignment = 'center',
    this.overlayColor = '#0B1B34',
    this.overlayOpacity = 0.55,
  });

  String title({required bool isArabic}) =>
      isArabic && titleAr.isNotEmpty ? titleAr : titleEn;

  String description({required bool isArabic}) =>
      isArabic && descriptionAr.isNotEmpty ? descriptionAr : descriptionEn;

  String ctaLabel({required bool isArabic}) =>
      isArabic && ctaLabelAr.isNotEmpty ? ctaLabelAr : ctaLabelEn;

  BoxFit get resolvedBoxFit {
    switch (imageFit) {
      case 'contain':
        return BoxFit.contain;
      case 'fill':
        return BoxFit.fill;
      default:
        return BoxFit.cover;
    }
  }

  Alignment get resolvedAlignment {
    switch (imageAlignment) {
      case 'top':
        return Alignment.topCenter;
      case 'bottom':
        return Alignment.bottomCenter;
      default:
        return Alignment.center;
    }
  }

  Color get resolvedOverlayColor {
    final hex = overlayColor.replaceFirst('#', '').trim();
    if (hex.length == 6) {
      final parsed = int.tryParse('FF$hex', radix: 16);
      if (parsed != null) return Color(parsed);
    }
    return const Color(0xFF0B1B34);
  }

  factory RemoteOnboardingSlide.fromJson(Map<String, dynamic> json) {
    return RemoteOnboardingSlide(
      id: (json['id'] ?? '').toString(),
      sortOrder: (json['sortOrder'] as num?)?.toInt() ?? 0,
      titleAr: (json['titleAr'] ?? '').toString(),
      titleEn: (json['titleEn'] ?? '').toString(),
      descriptionAr: (json['descriptionAr'] ?? '').toString(),
      descriptionEn: (json['descriptionEn'] ?? '').toString(),
      ctaLabelAr: (json['ctaLabelAr'] ?? 'التالي').toString(),
      ctaLabelEn: (json['ctaLabelEn'] ?? 'Next').toString(),
      ctaAction: (json['ctaAction'] ?? 'next').toString(),
      ctaRoute: json['ctaRoute']?.toString(),
      showSkip: json['showSkip'] as bool? ?? true,
      imageUrl: (json['imageUrl'] ?? '').toString(),
      imageFit: (json['imageFit'] ?? 'cover').toString(),
      imageAlignment: (json['imageAlignment'] ?? 'center').toString(),
      overlayColor: (json['overlayColor'] ?? '#0B1B34').toString(),
      overlayOpacity:
          ((json['overlayOpacity'] as num?)?.toDouble() ?? 0.55).clamp(0.0, 0.95),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'sortOrder': sortOrder,
        'titleAr': titleAr,
        'titleEn': titleEn,
        'descriptionAr': descriptionAr,
        'descriptionEn': descriptionEn,
        'ctaLabelAr': ctaLabelAr,
        'ctaLabelEn': ctaLabelEn,
        'ctaAction': ctaAction,
        'ctaRoute': ctaRoute,
        'showSkip': showSkip,
        'imageUrl': imageUrl,
        'imageFit': imageFit,
        'imageAlignment': imageAlignment,
        'overlayColor': overlayColor,
        'overlayOpacity': overlayOpacity,
      };
}

class RemoteOnboardingConfig {
  final int version;
  final String etag;
  final List<RemoteOnboardingSlide> slides;

  const RemoteOnboardingConfig({
    required this.version,
    required this.etag,
    required this.slides,
  });

  factory RemoteOnboardingConfig.fromJson(Map<String, dynamic> json) {
    final rawSlides = json['slides'] is List ? json['slides'] as List : const [];
    return RemoteOnboardingConfig(
      version: (json['version'] as num?)?.toInt() ?? 0,
      etag: (json['etag'] ?? '').toString(),
      slides: rawSlides
          .whereType<Map>()
          .map((m) => RemoteOnboardingSlide.fromJson(Map<String, dynamic>.from(m)))
          .toList()
        ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder)),
    );
  }

  Map<String, dynamic> toJson() => {
        'version': version,
        'etag': etag,
        'slides': slides.map((s) => s.toJson()).toList(),
      };
}
