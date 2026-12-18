import 'package:flutter/painting.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';

/// Unified disk cache manager for all network images in Deal One.
///
/// Configured for:
/// - 14-day stale period for offline-friendly rendering and low bandwidth reuse.
/// - Bounded 400 cached objects so disk footprint stays predictable on low-end devices.
/// - Single shared instance across the entire app (no competing cache packages).
class DealOneImageCacheManager {
  DealOneImageCacheManager._();

  static const String cacheKey = 'deal_one_image_cache_v1';
  static const Duration stalePeriod = Duration(days: 14);
  static const int maxObjects = 400;

  static CacheManager? _instance;

  /// Returns the singleton [CacheManager] instance.
  static CacheManager get instance {
    return _instance ??= CacheManager(
      Config(
        cacheKey,
        stalePeriod: stalePeriod,
        maxNrOfCacheObjects: maxObjects,
      ),
    );
  }

  /// Returns `true` when running inside a Flutter widget/unit test binding
  /// where native SQLite/path_provider plugins are unavailable.
  static bool get isTestEnvironment {
    final bindingName =
        WidgetsBinding.instance.runtimeType.toString().toLowerCase();
    return bindingName.contains('test') ||
        WidgetsBinding.instance is! WidgetsFlutterBinding;
  }

  /// Tunes Flutter's in-memory decoded bitmap [ImageCache] for smooth scrolling
  /// and safe RAM usage on memory-constrained devices.
  static void configureMemoryImageCache({
    int maximumSize = 150,
    int maximumSizeBytes = 80 * 1024 * 1024, // 80 MB
  }) {
    final cache = PaintingBinding.instance.imageCache;
    cache.maximumSize = maximumSize;
    cache.maximumSizeBytes = maximumSizeBytes;
  }

  /// Clears both in-memory decoded images and on-disk cached image files.
  static Future<void> clearAll() async {
    PaintingBinding.instance.imageCache.clear();
    PaintingBinding.instance.imageCache.clearLiveImages();
    if (!isTestEnvironment) {
      try {
        await instance.emptyCache();
      } catch (_) {
        // Ignore disk cache cleanup errors on unsupported platforms.
      }
    }
  }
}
