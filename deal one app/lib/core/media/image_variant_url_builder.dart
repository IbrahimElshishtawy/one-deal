import 'dart:math' as math;

/// Logical image variant tiers aligned with the Deal One backend optimization pipeline.
enum ImageVariantSize {
  /// Avatars, tiny thumbnails, notification icons (<= 160px).
  thumbnail(160, '160w', 72),

  /// Compact list tiles, horizontal carousel cards, grid tiles on small screens (<= 320px).
  smallCard(320, '320w', 76),

  /// Standard product cards, banners, search cards (<= 640px).
  mediumCard(640, '640w', 80),

  /// Product detail gallery, full-bleed welcome/onboarding backgrounds (<= 1080px).
  largeDetails(1080, '1080w', 84),

  /// Full original resolution (only for zoomable lightbox or inspection).
  original(0, '', 90);

  final int maxWidth;
  final String suffix;
  final int quality;

  const ImageVariantSize(this.maxWidth, this.suffix, this.quality);
}

/// Centralized URL optimizer & memory decode dimension calculator.
///
/// Ensures both [AppNetworkImage] and [AppNetworkImage.precache] compute the exact
/// same URL and decode dimensions, guaranteeing cache hits and preventing OOM
/// from decoding oversized originals into small widgets.
class ImageVariantUrlBuilder {
  const ImageVariantUrlBuilder._();

  /// Resolves the best URL for the requested [variantSize] and logical [width].
  ///
  /// - For Unsplash URLs, appends/optimizes `auto=format&fit=crop&w=<target>&q=<q>`.
  /// - For Deal One managed URLs, returns [preferredVariantUrl] when supplied,
  ///   otherwise returns the trimmed original URL safely without guessing missing files.
  static String resolveUrl(
    String rawUrl, {
    double? width,
    ImageVariantSize variantSize = ImageVariantSize.mediumCard,
    String? preferredVariantUrl,
  }) {
    final preferred = preferredVariantUrl?.trim();
    if (preferred != null && preferred.isNotEmpty) {
      return preferred;
    }

    final trimmed = rawUrl.trim();
    if (trimmed.isEmpty) return '';

    if (trimmed.contains('images.unsplash.com') && !trimmed.contains('w=')) {
      final sep = trimmed.contains('?') ? '&' : '?';
      final targetW = _targetPixelWidth(
        logicalWidth: width,
        variantSize: variantSize,
        devicePixelRatio: 2.0,
      );
      return '$trimmed${sep}auto=format&fit=crop&w=$targetW&q=${variantSize.quality}';
    }

    return trimmed;
  }

  /// Derives a deterministic backend WebP variant URL for Deal One storage keys
  /// (`uploads/images/...` or `uploads/cms/...`), returning `null` for external URLs
  /// or when [variantSize] is [ImageVariantSize.original].
  static String? deriveBackendWebpVariantUrl(
    String rawUrl, {
    required ImageVariantSize variantSize,
  }) {
    if (variantSize == ImageVariantSize.original) return null;
    final trimmed = rawUrl.trim();
    if (trimmed.isEmpty) return null;

    final uri = Uri.tryParse(trimmed);
    if (uri == null) return null;

    final path = uri.path;
    final isManagedPath =
        path.contains('/uploads/images/') || path.contains('/uploads/cms/');
    if (!isManagedPath) return null;

    // Already a generated variant (e.g. *_320w.webp)
    if (RegExp(r'_\d+w\.(webp|avif|jpe?g)$', caseSensitive: false)
        .hasMatch(path)) {
      return null;
    }

    final dotIndex = path.lastIndexOf('.');
    if (dotIndex <= 0) return null;

    final basePath = path.substring(0, dotIndex);
    final variantPath = '${basePath}_${variantSize.suffix}.webp';
    return uri.replace(path: variantPath).toString();
  }

  /// Computes memory-safe decode width (`memCacheWidth` / `cacheWidth`) in physical pixels.
  static int? computeMemCacheWidth({
    double? logicalWidth,
    double? logicalHeight,
    required ImageVariantSize variantSize,
    double devicePixelRatio = 2.0,
  }) {
    if (variantSize == ImageVariantSize.original) return null;

    final dpr = devicePixelRatio.clamp(1.0, 3.0);
    if (logicalWidth != null && logicalWidth.isFinite && logicalWidth > 0) {
      final scaled = (logicalWidth * dpr).round();
      final upper = variantSize.maxWidth > 0 ? variantSize.maxWidth : 1080;
      return scaled.clamp(64, math.max(upper, 160));
    }

    // If only height is provided, let Flutter maintain aspect ratio from memCacheHeight.
    if (logicalHeight != null && logicalHeight.isFinite && logicalHeight > 0) {
      return null;
    }

    return variantSize.maxWidth > 0 ? variantSize.maxWidth : 640;
  }

  /// Computes memory-safe decode height (`memCacheHeight` / `cacheHeight`) in physical pixels.
  static int? computeMemCacheHeight({
    double? logicalHeight,
    required ImageVariantSize variantSize,
    double devicePixelRatio = 2.0,
  }) {
    if (variantSize == ImageVariantSize.original) return null;
    if (logicalHeight == null || !logicalHeight.isFinite || logicalHeight <= 0) {
      return null;
    }

    final dpr = devicePixelRatio.clamp(1.0, 3.0);
    final scaled = (logicalHeight * dpr).round();
    final upper = variantSize.maxWidth > 0
        ? (variantSize.maxWidth * 1.5).round()
        : 1440;
    return scaled.clamp(64, math.max(upper, 160));
  }

  static int _targetPixelWidth({
    double? logicalWidth,
    required ImageVariantSize variantSize,
    required double devicePixelRatio,
  }) {
    final maxW = variantSize.maxWidth > 0 ? variantSize.maxWidth : 1080;
    if (logicalWidth != null && logicalWidth.isFinite && logicalWidth > 0) {
      return (logicalWidth * devicePixelRatio).round().clamp(160, maxW);
    }
    return maxW;
  }
}
