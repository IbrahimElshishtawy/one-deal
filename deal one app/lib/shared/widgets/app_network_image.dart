import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import 'package:material_ui/material_ui.dart';

import 'package:market_space/core/design_system/loading/deal_one_shimmer.dart';
import 'package:market_space/core/media/deal_one_image_cache_manager.dart';
import 'package:market_space/core/media/image_variant_url_builder.dart';
import 'package:market_space/core/theme/app_colors.dart';

export 'package:market_space/core/media/image_variant_url_builder.dart'
    show ImageVariantSize;

/// Unified, production-grade image component for Deal One.
///
/// Capabilities:
/// - Persistent disk + memory caching via [CachedNetworkImage] and
///   [DealOneImageCacheManager] (offline-friendly, single cache layer).
/// - Local asset rendering via [assetPath] with identical framing & fallback.
/// - Variant-aware URL resolution ([variantSize], [preferredVariantUrl]) with
///   automatic fallback to original URL if a variant fails.
/// - Memory-safe decode sizing (`memCacheWidth` / `memCacheHeight`) to prevent
///   decoding oversized originals on small cards or low-RAM devices.
/// - Reduced-motion-aware shimmer skeleton placeholder & smooth fade-in.
/// - Branded error fallback with optional retry (never raw broken-image icons).
/// - [AppNetworkImage.precache] uses the exact same cache key & decode size
///   so preloaded images are guaranteed cache hits.
class AppNetworkImage extends StatefulWidget {
  final String? imageUrl;
  final String? assetPath;
  final String? preferredVariantUrl;
  final ImageVariantSize variantSize;
  final double? width;
  final double? height;
  final BoxFit fit;
  final Alignment alignment;
  final BorderRadius? borderRadius;
  final BoxShape shape;
  final double? aspectRatio;
  final IconData fallbackIcon;
  final Widget? placeholder;
  final Widget? errorWidget;
  final bool enableRetry;
  final VoidCallback? onRetry;
  final String? semanticLabel;
  final Duration fadeInDuration;
  final bool gaplessPlayback;
  final bool enableDiskCache;
  final Color? backgroundColor;
  final BaseCacheManager? cacheManager;

  const AppNetworkImage({
    super.key,
    required this.imageUrl,
    this.assetPath,
    this.preferredVariantUrl,
    this.variantSize = ImageVariantSize.mediumCard,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.alignment = Alignment.center,
    this.borderRadius,
    this.shape = BoxShape.rectangle,
    this.aspectRatio,
    this.fallbackIcon = Icons.image_outlined,
    this.placeholder,
    this.errorWidget,
    this.enableRetry = false,
    this.onRetry,
    this.semanticLabel,
    this.fadeInDuration = const Duration(milliseconds: 220),
    this.gaplessPlayback = true,
    this.enableDiskCache = true,
    this.backgroundColor,
    this.cacheManager,
  });

  /// Convenience constructor for local assets with identical framing & fallback.
  const AppNetworkImage.asset({
    super.key,
    required String path,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.alignment = Alignment.center,
    this.borderRadius,
    this.shape = BoxShape.rectangle,
    this.aspectRatio,
    this.fallbackIcon = Icons.image_outlined,
    this.errorWidget,
    this.semanticLabel,
    this.gaplessPlayback = true,
    this.backgroundColor,
  }) : imageUrl = null,
       assetPath = path,
       preferredVariantUrl = null,
       variantSize = ImageVariantSize.original,
       placeholder = null,
       enableRetry = false,
       onRetry = null,
       fadeInDuration = Duration.zero,
       enableDiskCache = false,
       cacheManager = null;

  /// Preloads a network image into the **exact same** cache key & decode size
  /// used by [AppNetworkImage] so rendering is an instant cache hit.
  static Future<void> precache(
    BuildContext context,
    String? imageUrl, {
    double? width,
    double? height,
    ImageVariantSize variantSize = ImageVariantSize.largeDetails,
    String? preferredVariantUrl,
    BaseCacheManager? cacheManager,
  }) async {
    final raw = imageUrl?.trim();
    if (raw == null || raw.isEmpty) return;

    final dpr = MediaQuery.maybeDevicePixelRatioOf(context) ?? 2.0;
    final resolvedUrl = ImageVariantUrlBuilder.resolveUrl(
      raw,
      width: width,
      variantSize: variantSize,
      preferredVariantUrl: preferredVariantUrl,
    );
    if (resolvedUrl.isEmpty) return;

    final memW = ImageVariantUrlBuilder.computeMemCacheWidth(
      logicalWidth: width,
      logicalHeight: height,
      variantSize: variantSize,
      devicePixelRatio: dpr,
    );
    final memH = ImageVariantUrlBuilder.computeMemCacheHeight(
      logicalHeight: height,
      variantSize: variantSize,
      devicePixelRatio: dpr,
    );

    final ImageProvider provider;
    if (DealOneImageCacheManager.isTestEnvironment) {
      provider = ResizeImage.resizeIfNeeded(
        memW,
        memH,
        NetworkImage(resolvedUrl),
      );
    } else {
      provider = CachedNetworkImageProvider(
        resolvedUrl,
        cacheManager: cacheManager ?? DealOneImageCacheManager.instance,
        maxWidth: memW,
        maxHeight: memH,
      );
    }

    try {
      await precacheImage(
        provider,
        context,
        onError: (_, _) {},
      );
    } catch (_) {
      // Precache failures are non-fatal; UI handles fallback gracefully.
    }
  }

  /// Creates an [ImageProvider] backed by [DealOneImageCacheManager] for widgets
  /// that require an [ImageProvider] (e.g., [DecorationImage], [CircleAvatar]).
  static ImageProvider provider(
    String imageUrl, {
    double? width,
    double? height,
    ImageVariantSize variantSize = ImageVariantSize.smallCard,
    double devicePixelRatio = 2.0,
    BaseCacheManager? cacheManager,
  }) {
    final resolvedUrl = ImageVariantUrlBuilder.resolveUrl(
      imageUrl,
      width: width,
      variantSize: variantSize,
    );
    final memW = ImageVariantUrlBuilder.computeMemCacheWidth(
      logicalWidth: width,
      logicalHeight: height,
      variantSize: variantSize,
      devicePixelRatio: devicePixelRatio,
    );
    final memH = ImageVariantUrlBuilder.computeMemCacheHeight(
      logicalHeight: height,
      variantSize: variantSize,
      devicePixelRatio: devicePixelRatio,
    );
    if (DealOneImageCacheManager.isTestEnvironment) {
      return ResizeImage.resizeIfNeeded(memW, memH, NetworkImage(resolvedUrl));
    }
    return CachedNetworkImageProvider(
      resolvedUrl,
      cacheManager: cacheManager ?? DealOneImageCacheManager.instance,
      maxWidth: memW,
      maxHeight: memH,
    );
  }

  @override
  State<AppNetworkImage> createState() => _AppNetworkImageState();
}

class _AppNetworkImageState extends State<AppNetworkImage> {
  int _retryKey = 0;
  bool _fallbackToOriginal = false;

  @override
  void didUpdateWidget(covariant AppNetworkImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.imageUrl != widget.imageUrl ||
        oldWidget.preferredVariantUrl != widget.preferredVariantUrl) {
      _fallbackToOriginal = false;
      _retryKey = 0;
    }
  }

  void _handleRetry() {
    setState(() {
      _fallbackToOriginal = false;
      _retryKey++;
    });
    widget.onRetry?.call();
  }

  void _triggerOriginalFallback() {
    if (_fallbackToOriginal) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && !_fallbackToOriginal) {
        setState(() => _fallbackToOriginal = true);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    Widget content;

    final assetPath = widget.assetPath?.trim();
    if (assetPath != null && assetPath.isNotEmpty) {
      content = Image.asset(
        assetPath,
        width: widget.width,
        height: widget.height,
        fit: widget.fit,
        alignment: widget.alignment,
        gaplessPlayback: widget.gaplessPlayback,
        semanticLabel: widget.semanticLabel,
        errorBuilder: (_, _, _) => widget.errorWidget ?? _buildErrorFallback(),
      );
    } else {
      final rawUrl = widget.imageUrl?.trim();
      if (rawUrl == null || rawUrl.isEmpty) {
        content = widget.errorWidget ?? _buildErrorFallback();
      } else {
        content = _buildNetworkImage(context, rawUrl);
      }
    }

    if (widget.backgroundColor != null) {
      content = ColoredBox(color: widget.backgroundColor!, child: content);
    }

    if (widget.shape == BoxShape.circle) {
      content = ClipOval(child: content);
    } else if (widget.borderRadius != null) {
      content = ClipRRect(borderRadius: widget.borderRadius!, child: content);
    }

    if (widget.aspectRatio != null) {
      content = AspectRatio(aspectRatio: widget.aspectRatio!, child: content);
    }

    if (widget.semanticLabel != null && widget.semanticLabel!.isNotEmpty) {
      content = Semantics(
        image: true,
        label: widget.semanticLabel,
        child: content,
      );
    }

    return content;
  }

  Widget _buildNetworkImage(BuildContext context, String rawUrl) {
    final dpr = MediaQuery.maybeDevicePixelRatioOf(context) ?? 2.0;
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    final effectiveFade =
        disableAnimations ? Duration.zero : widget.fadeInDuration;

    final hasDistinctPreferred =
        !_fallbackToOriginal &&
        widget.preferredVariantUrl != null &&
        widget.preferredVariantUrl!.trim().isNotEmpty &&
        widget.preferredVariantUrl!.trim() != rawUrl;

    final resolvedUrl = ImageVariantUrlBuilder.resolveUrl(
      rawUrl,
      width: widget.width,
      variantSize: widget.variantSize,
      preferredVariantUrl: _fallbackToOriginal ? null : widget.preferredVariantUrl,
    );

    final memW = ImageVariantUrlBuilder.computeMemCacheWidth(
      logicalWidth: widget.width,
      logicalHeight: widget.height,
      variantSize: widget.variantSize,
      devicePixelRatio: dpr,
    );
    final memH = ImageVariantUrlBuilder.computeMemCacheHeight(
      logicalHeight: widget.height,
      variantSize: widget.variantSize,
      devicePixelRatio: dpr,
    );

    final useDiskCache =
        widget.enableDiskCache && !DealOneImageCacheManager.isTestEnvironment;

    if (!useDiskCache) {
      return Image.network(
        resolvedUrl,
        key: ValueKey('${resolvedUrl}_$_retryKey'),
        width: widget.width,
        height: widget.height,
        cacheWidth: memW,
        cacheHeight: memH,
        fit: widget.fit,
        alignment: widget.alignment,
        gaplessPlayback: widget.gaplessPlayback,
        semanticLabel: widget.semanticLabel,
        frameBuilder: (context, child, frame, wasSynchronouslyLoaded) {
          if (wasSynchronouslyLoaded || frame != null) {
            if (effectiveFade == Duration.zero || wasSynchronouslyLoaded) {
              return child;
            }
            return TweenAnimationBuilder<double>(
              tween: Tween(begin: 0.0, end: 1.0),
              duration: effectiveFade,
              curve: Curves.easeOut,
              builder: (_, value, c) => Opacity(opacity: value, child: c),
              child: child,
            );
          }
          return widget.placeholder ?? _buildShimmerSkeleton();
        },
        errorBuilder: (context, error, stackTrace) {
          if (hasDistinctPreferred) {
            _triggerOriginalFallback();
            return widget.placeholder ?? _buildShimmerSkeleton();
          }
          return widget.errorWidget ?? _buildErrorFallback();
        },
      );
    }

    return CachedNetworkImage(
      key: ValueKey('${resolvedUrl}_$_retryKey'),
      imageUrl: resolvedUrl,
      cacheManager: widget.cacheManager ?? DealOneImageCacheManager.instance,
      width: widget.width,
      height: widget.height,
      memCacheWidth: memW,
      memCacheHeight: memH,
      fit: widget.fit,
      alignment: widget.alignment,
      fadeInDuration: effectiveFade,
      fadeOutDuration: const Duration(milliseconds: 120),
      useOldImageOnUrlChange: widget.gaplessPlayback,
      placeholder: (context, url) =>
          widget.placeholder ?? _buildShimmerSkeleton(),
      errorWidget: (context, url, error) {
        if (hasDistinctPreferred) {
          _triggerOriginalFallback();
          return widget.placeholder ?? _buildShimmerSkeleton();
        }
        return widget.errorWidget ?? _buildErrorFallback();
      },
    );
  }

  Widget _buildShimmerSkeleton() {
    return DealOneShimmer(
      child: DealOneShimmerBox(
        width: widget.width,
        height: widget.height,
        borderRadius: BorderRadius.zero,
      ),
    );
  }

  Widget _buildErrorFallback() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    return Container(
      width: widget.width,
      height: widget.height,
      color: isDark
          ? AppColors.darkSurfaceSecondary
          : AppColors.surfaceSecondary,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final maxDim = constraints.biggest.shortestSide;
          if (maxDim.isFinite && maxDim < 28.0) {
            return Center(
              child: Icon(
                widget.fallbackIcon,
                size: (maxDim * 0.75).clamp(8.0, 16.0),
                color: isDark
                    ? AppColors.darkIconSecondary
                    : AppColors.iconSecondary,
              ),
            );
          }
          final isSmall =
              (widget.height != null && widget.height! < 60) ||
              (maxDim.isFinite && maxDim < 60);
          return Center(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Padding(
                padding: const EdgeInsets.all(6.0),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      widget.fallbackIcon,
                      size: isSmall ? 18.0 : 28.0,
                      color: isDark
                          ? AppColors.darkIconSecondary
                          : AppColors.iconSecondary,
                    ),
                    if (widget.enableRetry &&
                        (!maxDim.isFinite || maxDim >= 60)) ...[
                      const SizedBox(height: 6.0),
                      InkWell(
                        onTap: _handleRetry,
                        borderRadius: BorderRadius.circular(16.0),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8.0,
                            vertical: 4.0,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.refresh_rounded,
                                size: 14.0,
                                color: isDark
                                    ? AppColors.darkTextSecondary
                                    : AppColors.textSecondary,
                              ),
                              const SizedBox(width: 4.0),
                              Text(
                                isArabic ? 'إعادة المحاولة' : 'Retry',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: isDark
                                      ? AppColors.darkTextSecondary
                                      : AppColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
