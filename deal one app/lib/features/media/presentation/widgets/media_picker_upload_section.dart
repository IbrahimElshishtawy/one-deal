import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:market_space/core/theme/app_colors.dart';
import 'package:market_space/features/media/presentation/providers/media_upload_provider.dart';

/// A self-contained media picker + upload progress section for listing creation.
///
/// Shows:
/// - "أضف صور" button  → picks images → compresses → uploads → confirms
/// - "أضف فيديو"  button  → picks video  → compresses → uploads
/// - Reorderable image grid with:
///   - Compression badge (↓ 67%)
///   - Upload progress ring
///   - Green checkmark when done
///   - Error retry button
/// - Video thumbnail row
class MediaPickerUploadSection extends ConsumerWidget {
  const MediaPickerUploadSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(mediaUploadProvider);
    final notifier = ref.read(mediaUploadProvider.notifier);
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final borderColor = isDark ? AppColors.darkBorder : AppColors.border;
    final surfaceColor = isDark
        ? AppColors.darkSurfaceSecondary
        : AppColors.surfaceSecondary;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // ── Action buttons ─────────────────────────────────────────────────
        Row(
          children: [
            Expanded(
              child: _AddButton(
                icon: Icons.photo_library_outlined,
                label: 'أضف صور',
                sublabel: 'حتى ${10 - state.images.length} صورة',
                enabled: state.images.length < 10,
                onTap: () => _pickImages(context, notifier),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _AddButton(
                icon: Icons.videocam_outlined,
                label: 'أضف فيديو',
                sublabel: state.video != null
                    ? 'تم اختيار فيديو'
                    : 'حتى دقيقتين',
                enabled: state.video == null,
                onTap: () => _pickVideo(context, notifier),
              ),
            ),
          ],
        ),

        // ── Image grid ─────────────────────────────────────────────────────
        if (state.images.isNotEmpty) ...[
          const SizedBox(height: 14),
          _SectionLabel(
            label: 'الصور',
            hint: state.images.length == 1
                ? 'اسحب لإعادة الترتيب'
                : '${state.images.length} صور — اسحب لإعادة الترتيب',
          ),
          const SizedBox(height: 8),
          _ReorderableImageGrid(
            images: state.images,
            notifier: notifier,
            isDark: isDark,
            borderColor: borderColor,
            surfaceColor: surfaceColor,
          ),
        ],

        // ── Video row ──────────────────────────────────────────────────────
        if (state.video != null) ...[
          const SizedBox(height: 14),
          _SectionLabel(label: 'الفيديو'),
          const SizedBox(height: 8),
          _VideoRow(
            item: state.video!,
            notifier: notifier,
            isDark: isDark,
            borderColor: borderColor,
            surfaceColor: surfaceColor,
          ),
        ],

        // ── Empty hint ─────────────────────────────────────────────────────
        if (state.images.isEmpty && state.video == null) ...[
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.symmetric(vertical: 24),
            decoration: BoxDecoration(
              color: surfaceColor,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: borderColor),
            ),
            child: Column(
              children: [
                Icon(
                  Icons.perm_media_outlined,
                  size: 36,
                  color: isDark ? AppColors.darkTextMuted : AppColors.textMuted,
                ),
                const SizedBox(height: 8),
                Text(
                  'أضف صوراً وفيديو لإبراز إعلانك',
                  style: TextStyle(
                    fontSize: 13,
                    color: isDark
                        ? AppColors.darkTextMuted
                        : AppColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Future<void> _pickImages(
    BuildContext context,
    MediaUploadNotifier notifier,
  ) async {
    final picker = ImagePicker();
    try {
      final files = await picker.pickMultiImage(limit: 10, imageQuality: 100);
      if (files.isNotEmpty) {
        await notifier.addImages(files);
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('تعذّر اختيار الصور: $e')));
      }
    }
  }

  Future<void> _pickVideo(
    BuildContext context,
    MediaUploadNotifier notifier,
  ) async {
    final picker = ImagePicker();
    try {
      final file = await picker.pickVideo(
        source: ImageSource.gallery,
        maxDuration: const Duration(seconds: 120),
      );
      if (file != null) {
        await notifier.addVideo(file);
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('تعذّر اختيار الفيديو: $e')));
      }
    }
  }
}

// ─── Reorderable image grid ────────────────────────────────────────────────────

class _ReorderableImageGrid extends StatelessWidget {
  final List<MediaUploadItem> images;
  final MediaUploadNotifier notifier;
  final bool isDark;
  final Color borderColor;
  final Color surfaceColor;

  const _ReorderableImageGrid({
    required this.images,
    required this.notifier,
    required this.isDark,
    required this.borderColor,
    required this.surfaceColor,
  });

  @override
  Widget build(BuildContext context) {
    // For small counts show a grid; use ReorderableListView for reorder support
    return SizedBox(
      height: _gridHeight,
      child: ReorderableListView(
        scrollDirection: Axis.horizontal,
        onReorderItem: (oldIndex, newIndex) {
          notifier.reorderImages(oldIndex, newIndex);
        },
        proxyDecorator: (child, index, animation) =>
            Material(color: Colors.transparent, child: child),
        children: images.asMap().entries.map((entry) {
          final item = entry.value;
          return Padding(
            key: ValueKey(item.id),
            padding: const EdgeInsets.only(right: 8),
            child: _ImageTile(
              item: item,
              isPrimary: entry.key == 0,
              notifier: notifier,
              isDark: isDark,
              borderColor: borderColor,
              surfaceColor: surfaceColor,
            ),
          );
        }).toList(),
      ),
    );
  }

  static const double _gridHeight = 110;
}

// ─── Single image tile ─────────────────────────────────────────────────────────

class _ImageTile extends StatelessWidget {
  final MediaUploadItem item;
  final bool isPrimary;
  final MediaUploadNotifier notifier;
  final bool isDark;
  final Color borderColor;
  final Color surfaceColor;

  const _ImageTile({
    required this.item,
    required this.isPrimary,
    required this.notifier,
    required this.isDark,
    required this.borderColor,
    required this.surfaceColor,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 100,
      height: 100,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          // ── Image / placeholder
          _buildThumbnail(),

          // ── Primary badge
          if (isPrimary)
            Positioned(
              bottom: 4,
              left: 4,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                decoration: BoxDecoration(
                  color: DealOneDesignColors.navy,
                  borderRadius: BorderRadius.circular(4),
                ),
                child: const Text(
                  'رئيسية',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 9,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),

          // ── Progress ring (uploading)
          if (item.status == MediaUploadStatus.uploading ||
              item.status == MediaUploadStatus.compressing)
            _buildProgressRing(),

          // ── Done checkmark
          if (item.status == MediaUploadStatus.done) _buildDoneOverlay(),

          // ── Error state
          if (item.status == MediaUploadStatus.error)
            _buildErrorOverlay(context),

          // ── Compression badge
          if (item.compressedSize > 0 && item.status == MediaUploadStatus.done)
            Positioned(
              top: 4,
              left: 4,
              child: _CompressionBadge(label: item.compressionLabel),
            ),

          // ── Delete button
          Positioned(
            top: -6,
            right: -6,
            child: GestureDetector(
              onTap: () => notifier.removeItem(item.id),
              child: Container(
                width: 22,
                height: 22,
                decoration: BoxDecoration(
                  color: AppColors.error,
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 1.5),
                ),
                child: const Icon(Icons.close, color: Colors.white, size: 12),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildThumbnail() {
    return ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: Container(
        width: 100,
        height: 100,
        decoration: BoxDecoration(
          color: surfaceColor,
          border: Border.all(color: borderColor),
          borderRadius: BorderRadius.circular(10),
        ),
        child: item.thumbnailBytes != null
            ? Image.memory(
                item.thumbnailBytes!,
                width: 100,
                height: 100,
                fit: BoxFit.cover,
              )
            : Icon(
                Icons.image_outlined,
                size: 36,
                color: isDark ? AppColors.darkTextMuted : AppColors.textMuted,
              ),
      ),
    );
  }

  Widget _buildProgressRing() {
    return Positioned.fill(
      child: ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: Container(
          color: Colors.black.withValues(alpha: 0.5),
          child: Center(
            child: SizedBox(
              width: 40,
              height: 40,
              child: CircularProgressIndicator(
                value: item.status == MediaUploadStatus.compressing
                    ? null // indeterminate
                    : item.progress,
                strokeWidth: 3,
                color: Colors.white,
                backgroundColor: Colors.white.withValues(alpha: 0.3),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDoneOverlay() {
    return Positioned(
      bottom: 6,
      right: 6,
      child: Container(
        width: 22,
        height: 22,
        decoration: const BoxDecoration(
          color: AppColors.success,
          shape: BoxShape.circle,
        ),
        child: const Icon(Icons.check, color: Colors.white, size: 14),
      ),
    );
  }

  Widget _buildErrorOverlay(BuildContext context) {
    return Positioned.fill(
      child: ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: GestureDetector(
          onTap: () => notifier.retryItem(item.id),
          child: Container(
            color: Colors.black.withValues(alpha: 0.65),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.refresh, color: Colors.white, size: 24),
                const SizedBox(height: 4),
                const Text(
                  'إعادة المحاولة',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 10,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ─── Video row ─────────────────────────────────────────────────────────────────

class _VideoRow extends StatelessWidget {
  final MediaUploadItem item;
  final MediaUploadNotifier notifier;
  final bool isDark;
  final Color borderColor;
  final Color surfaceColor;

  const _VideoRow({
    required this.item,
    required this.notifier,
    required this.isDark,
    required this.borderColor,
    required this.surfaceColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 72,
      decoration: BoxDecoration(
        color: surfaceColor,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: borderColor),
      ),
      child: Row(
        children: [
          // Video icon
          Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              color: DealOneDesignColors.navy.withValues(alpha: 0.15),
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(10),
                bottomLeft: Radius.circular(10),
              ),
            ),
            child: const Icon(
              Icons.videocam_rounded,
              color: DealOneDesignColors.navy,
              size: 32,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _statusLabel,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: isDark
                        ? AppColors.darkTextPrimary
                        : AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                if (item.status == MediaUploadStatus.uploading ||
                    item.status == MediaUploadStatus.compressing)
                  LinearProgressIndicator(
                    value: item.status == MediaUploadStatus.compressing
                        ? null
                        : item.progress,
                    backgroundColor: isDark
                        ? AppColors.darkBorder
                        : AppColors.border,
                    color: DealOneDesignColors.navy,
                    minHeight: 4,
                    borderRadius: BorderRadius.circular(2),
                  )
                else if (item.status == MediaUploadStatus.done &&
                    item.compressionLabel.isNotEmpty)
                  Text(
                    item.compressionLabel,
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppColors.success,
                      fontWeight: FontWeight.w600,
                    ),
                  )
                else if (item.status == MediaUploadStatus.error)
                  GestureDetector(
                    onTap: () => notifier.retryItem(item.id),
                    child: const Text(
                      'إعادة المحاولة',
                      style: TextStyle(
                        fontSize: 11,
                        color: AppColors.error,
                        decoration: TextDecoration.underline,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          // Delete button
          IconButton(
            icon: const Icon(Icons.delete_outline),
            color: AppColors.error,
            onPressed: () => notifier.removeItem(item.id),
          ),
        ],
      ),
    );
  }

  String get _statusLabel {
    switch (item.status) {
      case MediaUploadStatus.compressing:
        return 'جارٍ ضغط الفيديو…';
      case MediaUploadStatus.uploading:
        return 'جارٍ الرفع… ${(item.progress * 100).round()}%';
      case MediaUploadStatus.confirming:
        return 'جارٍ التأكيد…';
      case MediaUploadStatus.done:
        return 'تم رفع الفيديو ✓';
      case MediaUploadStatus.error:
        return item.errorMessage ?? 'فشل الرفع';
      default:
        return 'بانتظار الرفع';
    }
  }
}

// ─── Helpers ───────────────────────────────────────────────────────────────────

class _AddButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final String sublabel;
  final bool enabled;
  final VoidCallback onTap;

  const _AddButton({
    required this.icon,
    required this.label,
    required this.sublabel,
    required this.enabled,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final borderColor = enabled
        ? DealOneDesignColors.navy
        : (isDark ? AppColors.darkBorder : AppColors.border);
    final textColor = enabled
        ? DealOneDesignColors.navy
        : (isDark ? AppColors.darkTextMuted : AppColors.textMuted);

    return GestureDetector(
      onTap: enabled ? onTap : null,
      child: AnimatedOpacity(
        opacity: enabled ? 1.0 : 0.5,
        duration: const Duration(milliseconds: 200),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 10),
          decoration: BoxDecoration(
            border: Border.all(color: borderColor, width: 1.5),
            borderRadius: BorderRadius.circular(10),
            color: isDark
                ? AppColors.darkSurfaceSecondary
                : AppColors.surfaceSecondary,
          ),
          child: Column(
            children: [
              Icon(icon, color: textColor, size: 26),
              const SizedBox(height: 6),
              Text(
                label,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: textColor,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                sublabel,
                style: TextStyle(
                  fontSize: 10,
                  color: isDark ? AppColors.darkTextMuted : AppColors.textMuted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  final String label;
  final String? hint;

  const _SectionLabel({required this.label, this.hint});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Row(
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: isDark
                ? AppColors.darkTextSecondary
                : AppColors.textSecondary,
          ),
        ),
        if (hint != null) ...[
          const SizedBox(width: 6),
          Text(
            hint!,
            style: TextStyle(
              fontSize: 11,
              color: isDark ? AppColors.darkTextMuted : AppColors.textMuted,
            ),
          ),
        ],
      ],
    );
  }
}

class _CompressionBadge extends StatelessWidget {
  final String label;

  const _CompressionBadge({required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
      decoration: BoxDecoration(
        color: AppColors.success.withValues(alpha: 0.9),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 9,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
