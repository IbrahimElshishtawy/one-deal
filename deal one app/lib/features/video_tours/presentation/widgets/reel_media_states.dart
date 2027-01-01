import 'package:cached_network_image/cached_network_image.dart';
import 'package:material_ui/material_ui.dart';

/// Placeholder shimmer-style skeleton for an initializing Reel video.
class ReelVideoSkeleton extends StatelessWidget {
  const ReelVideoSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return const DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color(0xFF14141A),
            Color(0xFF0D0D12),
            Color(0xFF181822),
          ],
        ),
      ),
      child: Center(
        child: Icon(
          Icons.play_circle_outline_rounded,
          color: Colors.white24,
          size: 56,
        ),
      ),
    );
  }
}

/// Subtle buffering indicator that keeps the underlying poster/video visible.
class ReelBufferingIndicator extends StatelessWidget {
  const ReelBufferingIndicator({super.key});

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: SizedBox(
        width: 36,
        height: 36,
        child: CircularProgressIndicator(
          strokeWidth: 2.5,
          valueColor: AlwaysStoppedAnimation<Color>(Colors.white70),
        ),
      ),
    );
  }
}

/// Cached thumbnail/poster shown immediately before video playback starts.
class ReelPoster extends StatelessWidget {
  const ReelPoster({
    super.key,
    required this.thumbnailUrl,
    this.fit = BoxFit.cover,
  });

  final String? thumbnailUrl;
  final BoxFit fit;

  @override
  Widget build(BuildContext context) {
    final url = thumbnailUrl?.trim() ?? '';
    if (url.isEmpty) {
      return const ReelVideoSkeleton();
    }

    return CachedNetworkImage(
      imageUrl: url,
      fit: fit,
      placeholder: (_, _) => const ReelVideoSkeleton(),
      errorWidget: (_, _, _) => const ReelVideoSkeleton(),
      fadeInDuration: const Duration(milliseconds: 180),
      fadeOutDuration: const Duration(milliseconds: 120),
    );
  }
}

/// Arabic RTL error overlay with retry button for failed Reel playback.
class ReelPlaybackError extends StatelessWidget {
  const ReelPlaybackError({
    super.key,
    required this.onRetry,
    this.message = 'تعذّر تشغيل الفيديو. يرجى التحقق من الاتصال والمحاولة مرة أخرى.',
  });

  final VoidCallback onRetry;
  final String message;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: const Color(0xCC0D0D12),
      child: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.wifi_off_rounded,
                color: Colors.white70,
                size: 40,
              ),
              const SizedBox(height: 12),
              Text(
                message,
                textAlign: TextAlign.center,
                textDirection: TextDirection.rtl,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 14,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh_rounded, size: 18),
                label: const Text('إعادة المحاولة'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Reusable upload progress card for direct Cloudflare Images/Stream uploads.
class MediaUploadProgress extends StatelessWidget {
  const MediaUploadProgress({
    super.key,
    required this.progress,
    required this.label,
    this.onCancel,
    this.onRetry,
    this.isFailed = false,
  });

  final double progress;
  final String label;
  final VoidCallback? onCancel;
  final VoidCallback? onRetry;
  final bool isFailed;

  @override
  Widget build(BuildContext context) {
    final clamped = progress.clamp(0.0, 1.0);
    final percent = (clamped * 100).round();

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: const Color(0xFF181822),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isFailed ? Colors.redAccent : Colors.white12,
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(
                  isFailed ? Icons.error_outline_rounded : Icons.cloud_upload_rounded,
                  color: isFailed ? Colors.redAccent : Colors.white70,
                  size: 20,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    label,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                Text(
                  '$percent%',
                  style: const TextStyle(color: Colors.white70, fontSize: 12),
                ),
              ],
            ),
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: isFailed ? 0 : clamped,
                minHeight: 6,
                backgroundColor: Colors.white12,
                valueColor: AlwaysStoppedAnimation<Color>(
                  isFailed ? Colors.redAccent : Theme.of(context).colorScheme.primary,
                ),
              ),
            ),
            if (onCancel != null || (isFailed && onRetry != null)) ...[
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  if (isFailed && onRetry != null)
                    TextButton.icon(
                      onPressed: onRetry,
                      icon: const Icon(Icons.refresh_rounded, size: 16),
                      label: const Text('إعادة المحاولة'),
                    ),
                  if (onCancel != null)
                    TextButton(
                      onPressed: onCancel,
                      child: const Text('إلغاء'),
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
