import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import 'package:market_space/core/errors/error_presenter.dart';
import 'package:market_space/features/media/presentation/providers/media_upload_provider.dart';
import 'package:market_space/features/seller_center/application/providers/my_ads_providers.dart';
import 'package:market_space/features/seller_center/application/providers/property_workspace_providers.dart';
import 'package:market_space/features/seller_center/application/providers/seller_center_providers.dart';
import 'package:market_space/features/seller_center/domain/entities/seller_center_entities.dart';
import 'package:market_space/features/seller_center/presentation/widgets/my_ads/listing_states_widgets.dart';
import 'package:market_space/shared/widgets/app_network_image.dart';

/// Represents a unified media tile in the Property Media Manager — either an
/// already-persisted image from the backend or a newly picked local upload.
class _ManagedMediaItem {
  final String id;
  final String? storageKey;
  final String? publicUrl;
  final String? localUploadId;
  final Uint8List? thumbnailBytes;
  final MediaUploadStatus uploadStatus;
  final double progress;
  final String? errorMessage;

  const _ManagedMediaItem({
    required this.id,
    this.storageKey,
    this.publicUrl,
    this.localUploadId,
    this.thumbnailBytes,
    this.uploadStatus = MediaUploadStatus.done,
    this.progress = 1.0,
    this.errorMessage,
  });

  bool get isUploaded =>
      uploadStatus == MediaUploadStatus.done &&
      storageKey != null &&
      storageKey!.isNotEmpty;

  bool get isUploading =>
      uploadStatus == MediaUploadStatus.pending ||
      uploadStatus == MediaUploadStatus.compressing ||
      uploadStatus == MediaUploadStatus.uploading ||
      uploadStatus == MediaUploadStatus.confirming;

  bool get isFailed => uploadStatus == MediaUploadStatus.error;

  _ManagedMediaItem copyWith({
    String? storageKey,
    String? publicUrl,
    Uint8List? thumbnailBytes,
    MediaUploadStatus? uploadStatus,
    double? progress,
    String? errorMessage,
  }) {
    return _ManagedMediaItem(
      id: id,
      storageKey: storageKey ?? this.storageKey,
      publicUrl: publicUrl ?? this.publicUrl,
      localUploadId: localUploadId,
      thumbnailBytes: thumbnailBytes ?? this.thumbnailBytes,
      uploadStatus: uploadStatus ?? this.uploadStatus,
      progress: progress ?? this.progress,
      errorMessage: errorMessage,
    );
  }
}

/// Screen 1 — Property Media Management (`/seller-center/listings/:listingId/media`).
class SellerPropertyMediaPage extends ConsumerStatefulWidget {
  final String listingId;

  const SellerPropertyMediaPage({super.key, required this.listingId});

  static const int maxImages = 15;
  static const int recommendedMinImages = 6;

  @override
  ConsumerState<SellerPropertyMediaPage> createState() =>
      _SellerPropertyMediaPageState();
}

class _SellerPropertyMediaPageState
    extends ConsumerState<SellerPropertyMediaPage> {
  static const _bg = Color(0xFF111315);
  static const _surface = Color(0xFF1A1D21);
  static const _border = Color(0xFF2A2F36);
  static const _amber = Color(0xFFF59E0B);
  static const _textPrimary = Color(0xFFF9FAFB);
  static const _textSecondary = Color(0xFF9CA3AF);
  static const _success = Color(0xFF22C55E);
  static const _error = Color(0xFFEF4444);

  final ImagePicker _picker = ImagePicker();
  final _videoUrlCtrl = TextEditingController();
  final _virtualTourUrlCtrl = TextEditingController();
  final _matterportUrlCtrl = TextEditingController();
  final _youtubeUrlCtrl = TextEditingController();

  bool _initialized = false;
  bool _isSaving = false;
  bool _dirty = false;
  List<_ManagedMediaItem> _items = [];
  List<String> _initialKeys = const [];
  String _initialVideoUrl = '';
  String _initialVirtualTourUrl = '';
  String _initialMatterportUrl = '';
  String _initialYoutubeUrl = '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        ref.read(mediaUploadProvider.notifier).reset();
      }
    });
  }

  @override
  void dispose() {
    _videoUrlCtrl.dispose();
    _virtualTourUrlCtrl.dispose();
    _matterportUrlCtrl.dispose();
    _youtubeUrlCtrl.dispose();
    super.dispose();
  }

  void _populateOnce(SellerListingDetailEntity detail) {
    if (_initialized) return;
    _initialized = true;
    final existing = detail.media
        .where((m) => m.mediaType == 'image' && m.storageKey.isNotEmpty)
        .toList()
      ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));

    _items = existing
        .map(
          (m) => _ManagedMediaItem(
            id: m.id.isNotEmpty ? m.id : m.storageKey,
            storageKey: m.storageKey,
            publicUrl: m.publicUrl,
            uploadStatus: MediaUploadStatus.done,
            progress: 1.0,
          ),
        )
        .toList();
    _initialKeys = _items.map((e) => e.storageKey ?? '').toList();

    final attrs = detail.attributes;
    _initialVideoUrl = attrs['video_url']?.toString() ?? '';
    _initialVirtualTourUrl = attrs['virtual_tour_url']?.toString() ?? '';
    _initialMatterportUrl = attrs['matterport_url']?.toString() ?? '';
    _initialYoutubeUrl = attrs['youtube_url']?.toString() ?? '';

    _videoUrlCtrl.text = _initialVideoUrl;
    _virtualTourUrlCtrl.text = _initialVirtualTourUrl;
    _matterportUrlCtrl.text = _initialMatterportUrl;
    _youtubeUrlCtrl.text = _initialYoutubeUrl;
  }

  void _syncUploadState(MediaUploadState uploadState) {
    if (!_initialized) return;
    bool changed = false;
    final updated = <_ManagedMediaItem>[];
    for (final item in _items) {
      if (item.localUploadId == null) {
        updated.add(item);
        continue;
      }
      final match = uploadState.items
          .where((u) => u.id == item.localUploadId)
          .firstOrNull;
      if (match == null) {
        updated.add(item);
        continue;
      }
      final next = item.copyWith(
        storageKey: match.storageKey,
        publicUrl: match.publicUrl,
        thumbnailBytes: match.thumbnailBytes,
        uploadStatus: match.status,
        progress: match.progress,
        errorMessage: match.errorMessage,
      );
      if (next.uploadStatus != item.uploadStatus ||
          next.progress != item.progress ||
          next.storageKey != item.storageKey) {
        changed = true;
      }
      updated.add(next);
    }

    // Append any newly started uploads not yet tracked in _items
    for (final u in uploadState.images) {
      if (!updated.any((i) => i.localUploadId == u.id)) {
        updated.add(
          _ManagedMediaItem(
            id: 'local_${u.id}',
            localUploadId: u.id,
            storageKey: u.storageKey,
            publicUrl: u.publicUrl,
            thumbnailBytes: u.thumbnailBytes,
            uploadStatus: u.status,
            progress: u.progress,
            errorMessage: u.errorMessage,
          ),
        );
        changed = true;
      }
    }

    if (changed) {
      _items = updated;
      _recomputeDirty();
    }
  }

  void _recomputeDirty() {
    final currentKeys = _items.map((e) => e.storageKey ?? e.id).toList();
    final keysChanged = currentKeys.length != _initialKeys.length ||
        !List.generate(
          currentKeys.length,
          (i) => currentKeys[i] == _initialKeys[i],
        ).every((e) => e);
    final mediaLinksChanged = _videoUrlCtrl.text.trim() != _initialVideoUrl ||
        _virtualTourUrlCtrl.text.trim() != _initialVirtualTourUrl ||
        _matterportUrlCtrl.text.trim() != _initialMatterportUrl ||
        _youtubeUrlCtrl.text.trim() != _initialYoutubeUrl;
    _dirty = keysChanged || mediaLinksChanged;
  }

  Future<void> _pickImages(bool isArabic) async {
    final remaining = SellerPropertyMediaPage.maxImages - _items.length;
    if (remaining <= 0) {
      _showSnack(
        isArabic
            ? 'الحد الأقصى هو ${SellerPropertyMediaPage.maxImages} صورة'
            : 'Maximum of ${SellerPropertyMediaPage.maxImages} images reached',
        isError: true,
      );
      return;
    }

    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      backgroundColor: _surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
      ),
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 8),
            Container(
              width: 38,
              height: 4,
              decoration: BoxDecoration(
                color: _border,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined, color: _amber),
              title: Text(
                isArabic ? 'اختيار من المعرض (متعدد)' : 'Pick from Gallery',
                style: const TextStyle(color: _textPrimary),
              ),
              onTap: () => Navigator.pop(ctx, ImageSource.gallery),
            ),
            ListTile(
              leading: const Icon(Icons.camera_alt_outlined, color: _amber),
              title: Text(
                isArabic ? 'التقاط بالكاميرا' : 'Capture with Camera',
                style: const TextStyle(color: _textPrimary),
              ),
              onTap: () => Navigator.pop(ctx, ImageSource.camera),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
    if (source == null || !mounted) return;

    try {
      List<XFile> picked = [];
      if (source == ImageSource.gallery) {
        picked = await _picker.pickMultiImage(imageQuality: 90);
      } else {
        final photo = await _picker.pickImage(
          source: ImageSource.camera,
          imageQuality: 90,
        );
        if (photo != null) picked = [photo];
      }
      if (picked.isEmpty || !mounted) return;

      if (picked.length > remaining) {
        _showSnack(
          isArabic
              ? 'يمكنك إضافة $remaining صور فقط (الحد الأقصى ${SellerPropertyMediaPage.maxImages})'
              : 'You can only add $remaining more images (max ${SellerPropertyMediaPage.maxImages})',
          isError: true,
        );
        picked = picked.take(remaining).toList();
      }

      await ref.read(mediaUploadProvider.notifier).addImages(picked);
      if (mounted) {
        setState(() {
          _syncUploadState(ref.read(mediaUploadProvider));
          _recomputeDirty();
        });
      }
    } on PlatformException catch (e) {
      if (!mounted) return;
      _showSnack(
        isArabic
            ? 'تعذر الوصول للصور: ${e.message ?? "يرجى التحقق من الأذونات"}'
            : 'Unable to access media: ${e.message ?? "Check permissions"}',
        isError: true,
      );
    }
  }

  void _setAsCover(int index) {
    if (index <= 0 || index >= _items.length) return;
    setState(() {
      final moved = _items.removeAt(index);
      _items.insert(0, moved);
      _recomputeDirty();
    });
  }

  void _moveItem(int from, int to) {
    if (from == to || from < 0 || to < 0 || from >= _items.length || to >= _items.length) {
      return;
    }
    setState(() {
      final item = _items.removeAt(from);
      _items.insert(to, item);
      _recomputeDirty();
    });
  }

  Future<void> _confirmAndDelete(int index, bool isArabic) async {
    if (index < 0 || index >= _items.length) return;
    final isLast = _items.length == 1;
    if (isLast) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          backgroundColor: _surface,
          title: Text(
            isArabic ? 'حذف آخر صورة؟' : 'Delete last image?',
            style: const TextStyle(color: _textPrimary),
          ),
          content: Text(
            isArabic
                ? 'يجب أن يحتوي الإعلان على صورة واحدة على الأقل قبل الحفظ. هل تريد حذف هذه الصورة وإضافة صورة أخرى؟'
                : 'A listing must keep at least one image before saving. Remove this image anyway?',
            style: const TextStyle(color: _textSecondary, fontSize: 13),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(isArabic ? 'إلغاء' : 'Cancel'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: _error),
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(isArabic ? 'حذف' : 'Delete'),
            ),
          ],
        ),
      );
      if (confirmed != true || !mounted) return;
    }

    final removed = _items[index];
    if (removed.localUploadId != null) {
      ref.read(mediaUploadProvider.notifier).removeItem(removed.localUploadId!);
    }
    setState(() {
      _items.removeAt(index);
      _recomputeDirty();
    });
  }

  void _openFullScreenPreview(_ManagedMediaItem item) {
    showDialog<void>(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.92),
      builder: (ctx) => GestureDetector(
        onTap: () => Navigator.pop(ctx),
        child: Scaffold(
          backgroundColor: Colors.transparent,
          appBar: AppBar(
            backgroundColor: Colors.transparent,
            foregroundColor: Colors.white,
            elevation: 0,
          ),
          body: Center(
            child: InteractiveViewer(
              child: item.thumbnailBytes != null
                  ? Image.memory(item.thumbnailBytes!, fit: BoxFit.contain)
                  : (item.publicUrl != null && item.publicUrl!.isNotEmpty
                        ? AppNetworkImage(
                            imageUrl: item.publicUrl!,
                            fit: BoxFit.contain,
                          )
                        : const Icon(
                            Icons.image_not_supported_outlined,
                            color: Colors.white54,
                            size: 56,
                          )),
            ),
          ),
        ),
      ),
    );
  }

  Future<bool> _save(SellerListingDetailEntity detail, bool isArabic) async {
    if (_isSaving) return false;

    if (_items.isEmpty) {
      _showSnack(
        isArabic
            ? 'يجب وجود صورة واحدة على الأقل للعقار'
            : 'At least one property image is required',
        isError: true,
      );
      return false;
    }

    if (_items.any((i) => i.isUploading)) {
      _showSnack(
        isArabic
            ? 'يرجى الانتظار حتى يكتمل رفع جميع الصور'
            : 'Please wait for all uploads to finish',
        isError: true,
      );
      return false;
    }

    if (_items.any((i) => i.isFailed)) {
      _showSnack(
        isArabic
            ? 'توجد صور فشل رفعها. أعد المحاولة أو احذفها أولاً'
            : 'Some images failed to upload. Retry or remove them first',
        isError: true,
      );
      return false;
    }

    final mediaKeys = _items
        .map((e) => e.storageKey)
        .whereType<String>()
        .where((k) => k.isNotEmpty)
        .toList();

    if (mediaKeys.isEmpty) {
      _showSnack(
        isArabic ? 'لا توجد صور صالحة للحفظ' : 'No valid images to save',
        isError: true,
      );
      return false;
    }

    final nextAttributes = Map<String, dynamic>.from(detail.attributes);
    void setOrRemove(String key, String value) {
      final trimmed = value.trim();
      if (trimmed.isEmpty) {
        nextAttributes.remove(key);
      } else {
        nextAttributes[key] = trimmed;
      }
    }

    setOrRemove('video_url', _videoUrlCtrl.text);
    setOrRemove('virtual_tour_url', _virtualTourUrlCtrl.text);
    setOrRemove('matterport_url', _matterportUrlCtrl.text);
    setOrRemove('youtube_url', _youtubeUrlCtrl.text);

    setState(() => _isSaving = true);
    try {
      await ref.read(sellerCenterRepositoryProvider).updateListingDetails(
            widget.listingId,
            mediaKeys: mediaKeys,
            attributes: nextAttributes,
          );
      ref.invalidate(sellerListingDetailProvider(widget.listingId));
      ref.invalidate(propertyWorkspaceProvider(widget.listingId));
      ref.read(mediaUploadProvider.notifier).reset();

      if (!mounted) return true;
      setState(() {
        _initialKeys = List<String>.from(mediaKeys);
        _initialVideoUrl = _videoUrlCtrl.text.trim();
        _initialVirtualTourUrl = _virtualTourUrlCtrl.text.trim();
        _initialMatterportUrl = _matterportUrlCtrl.text.trim();
        _initialYoutubeUrl = _youtubeUrlCtrl.text.trim();
        _dirty = false;
        _isSaving = false;
      });
      _showSnack(
        isArabic ? 'تم حفظ الصور والوسائط بنجاح' : 'Media saved successfully',
      );
      return true;
    } catch (e) {
      if (!mounted) return false;
      setState(() => _isSaving = false);
      _showSnack(
        ErrorPresenter.present(e, isArabic: isArabic).message,
        isError: true,
      );
      return false;
    }
  }

  Future<void> _handleBack(
    SellerListingDetailEntity? detail,
    bool isArabic,
  ) async {
    if (!_dirty) {
      if (mounted) context.pop();
      return;
    }
    final choice = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: _surface,
        title: Text(
          isArabic
              ? 'هل تريد حفظ التعديلات قبل الخروج؟'
              : 'Save changes before leaving?',
          style: const TextStyle(color: _textPrimary, fontSize: 16),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, 'stay'),
            child: Text(isArabic ? 'العودة للتحرير' : 'Continue Editing'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, 'discard'),
            child: Text(
              isArabic ? 'تجاهل التغييرات' : 'Discard',
              style: const TextStyle(color: _error),
            ),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: _amber),
            onPressed: () => Navigator.pop(ctx, 'save'),
            child: Text(
              isArabic ? 'حفظ والخروج' : 'Save & Exit',
              style: const TextStyle(color: Colors.black),
            ),
          ),
        ],
      ),
    );
    if (!mounted || choice == null || choice == 'stay') return;
    if (choice == 'discard') {
      ref.read(mediaUploadProvider.notifier).reset();
      context.pop();
      return;
    }
    if (choice == 'save' && detail != null) {
      final ok = await _save(detail, isArabic);
      if (ok && mounted) context.pop(true);
    }
  }

  void _showSnack(String msg, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: isError ? _error : _success,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    if (widget.listingId.trim().isEmpty) {
      return Scaffold(
        backgroundColor: _bg,
        appBar: AppBar(
          backgroundColor: _bg,
          foregroundColor: _textPrimary,
          title: Text(isArabic ? 'صور ووسائط العقار' : 'Property Media'),
        ),
        body: ListingErrorWidget(
          message: isArabic ? 'معرف العقار غير صالح' : 'Invalid listing ID',
          onRetry: () => context.pop(),
        ),
      );
    }

    final detailAsync = ref.watch(sellerListingDetailProvider(widget.listingId));
    final uploadState = ref.watch(mediaUploadProvider);

    return detailAsync.when(
      loading: () => Scaffold(
        backgroundColor: _bg,
        appBar: AppBar(
          backgroundColor: _bg,
          foregroundColor: _textPrimary,
          title: Text(isArabic ? 'صور ووسائط العقار' : 'Property Media'),
        ),
        body: const ListingLoadingWidget(itemCount: 3),
      ),
      error: (err, _) => Scaffold(
        backgroundColor: _bg,
        appBar: AppBar(
          backgroundColor: _bg,
          foregroundColor: _textPrimary,
          title: Text(isArabic ? 'صور ووسائط العقار' : 'Property Media'),
        ),
        body: ListingErrorWidget(
          message: ErrorPresenter.present(err, isArabic: isArabic).message,
          onRetry: () =>
              ref.invalidate(sellerListingDetailProvider(widget.listingId)),
        ),
      ),
      data: (detail) {
        _populateOnce(detail);
        _syncUploadState(uploadState);

        final missingForOptimal =
            SellerPropertyMediaPage.recommendedMinImages - _items.length;
        final width = MediaQuery.sizeOf(context).width;
        final crossAxisCount = width >= 600 ? 3 : 2;

        return PopScope(
          canPop: !_dirty,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop) _handleBack(detail, isArabic);
          },
          child: Scaffold(
            backgroundColor: _bg,
            appBar: AppBar(
              backgroundColor: _bg,
              foregroundColor: _textPrimary,
              leading: IconButton(
                icon: const Icon(Icons.arrow_back_rounded),
                onPressed: () => _handleBack(detail, isArabic),
              ),
              title: Text(
                isArabic ? 'صور ووسائط العقار' : 'Property Media',
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                ),
              ),
              actions: [
                Center(
                  child: Container(
                    margin: const EdgeInsetsDirectional.only(end: 14),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: _surface,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: _border),
                    ),
                    child: Text(
                      '${_items.length} / ${SellerPropertyMediaPage.maxImages}',
                      key: const Key('media_counter_badge'),
                      style: const TextStyle(
                        color: _amber,
                        fontWeight: FontWeight.w800,
                        fontSize: 12.5,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            body: ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
              children: [
                // Smart Progress Banner (< 6 images)
                if (missingForOptimal > 0) ...[
                  Container(
                    key: const Key('media_progress_banner'),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: _amber.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: _amber.withValues(alpha: 0.35)),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.auto_awesome_rounded,
                          color: _amber,
                          size: 20,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            isArabic
                                ? 'أضف $missingForOptimal صور إضافية للوصول إلى اكتمال أفضل لإعلانك.'
                                : 'Add $missingForOptimal more photos for better listing completeness.',
                            style: const TextStyle(
                              color: _textPrimary,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                ],

                // Reorderable Image Grid (drag-and-drop via LongPressDraggable + DragTarget)
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: crossAxisCount,
                    crossAxisSpacing: 10,
                    mainAxisSpacing: 10,
                    childAspectRatio: 1.0,
                  ),
                  itemCount: _items.length +
                      (_items.length < SellerPropertyMediaPage.maxImages
                          ? 1
                          : 0),
                  itemBuilder: (context, index) {
                    if (index == _items.length) {
                      return _buildAddCard(isArabic);
                    }
                    return _buildDraggableTile(index, isArabic);
                  },
                ),

                const SizedBox(height: 20),

                // Optional Video & Virtual Tour section
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: _surface,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: _border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        isArabic
                            ? 'الفيديو والجولة الافتراضية (اختياري)'
                            : 'Video & Virtual Tour (Optional)',
                        style: const TextStyle(
                          color: _textPrimary,
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 12),
                      _urlField(
                        controller: _videoUrlCtrl,
                        label: isArabic ? 'رابط فيديو العقار' : 'Property Video URL',
                        icon: Icons.videocam_outlined,
                      ),
                      const SizedBox(height: 10),
                      _urlField(
                        controller: _virtualTourUrlCtrl,
                        label: isArabic
                            ? 'رابط الجولة الافتراضية'
                            : 'Virtual Tour URL',
                        icon: Icons.threesixty_rounded,
                      ),
                      const SizedBox(height: 10),
                      _urlField(
                        controller: _matterportUrlCtrl,
                        label: 'Matterport URL',
                        icon: Icons.view_in_ar_outlined,
                      ),
                      const SizedBox(height: 10),
                      _urlField(
                        controller: _youtubeUrlCtrl,
                        label: 'YouTube URL',
                        icon: Icons.play_circle_outline_rounded,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            bottomNavigationBar: SafeArea(
              top: false,
              child: Container(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
                decoration: const BoxDecoration(
                  color: _surface,
                  border: Border(top: BorderSide(color: _border)),
                ),
                child: SizedBox(
                  height: 48,
                  child: FilledButton(
                    key: const Key('media_save_button'),
                    style: FilledButton.styleFrom(
                      backgroundColor: _amber,
                      disabledBackgroundColor: _border,
                      foregroundColor: Colors.black,
                      disabledForegroundColor: _textSecondary,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed: (!_dirty || _isSaving)
                        ? null
                        : () => _save(detail, isArabic),
                    child: _isSaving
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.black,
                            ),
                          )
                        : Text(
                            isArabic ? 'حفظ التغييرات' : 'Save Changes',
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 15,
                            ),
                          ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildAddCard(bool isArabic) {
    return InkWell(
      key: const Key('media_add_button'),
      onTap: () => _pickImages(isArabic),
      borderRadius: BorderRadius.circular(14),
      child: Container(
        decoration: BoxDecoration(
          color: _surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: _amber.withValues(alpha: 0.5),
            width: 1.5,
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.add_photo_alternate_outlined,
                color: _amber, size: 30),
            const SizedBox(height: 8),
            Text(
              isArabic ? '+ إضافة صور' : '+ Add Photos',
              style: const TextStyle(
                color: _amber,
                fontWeight: FontWeight.w800,
                fontSize: 13,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDraggableTile(int index, bool isArabic) {
    final item = _items[index];
    final isCover = index == 0;

    return DragTarget<int>(
      onWillAcceptWithDetails: (details) => details.data != index,
      onAcceptWithDetails: (details) => _moveItem(details.data, index),
      builder: (context, candidateData, rejectedData) {
        final isHovered = candidateData.isNotEmpty;
        return LongPressDraggable<int>(
          data: index,
          feedback: Material(
            color: Colors.transparent,
            child: SizedBox(
              width: 140,
              height: 140,
              child: _buildMediaTileContent(item, index, isCover, isArabic),
            ),
          ),
          childWhenDragging: Opacity(
            opacity: 0.35,
            child: _buildMediaTileContent(item, index, isCover, isArabic),
          ),
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: isHovered
                    ? _amber
                    : (isCover ? _amber : _border),
                width: isHovered || isCover ? 2 : 1,
              ),
            ),
            child: _buildMediaTileContent(item, index, isCover, isArabic),
          ),
        );
      },
    );
  }

  Widget _buildMediaTileContent(
    _ManagedMediaItem item,
    int index,
    bool isCover,
    bool isArabic,
  ) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: Stack(
        fit: StackFit.expand,
        children: [
          GestureDetector(
            onTap: () => _openFullScreenPreview(item),
            child: item.thumbnailBytes != null
                ? Image.memory(item.thumbnailBytes!, fit: BoxFit.cover)
                : (item.publicUrl != null && item.publicUrl!.isNotEmpty
                      ? AppNetworkImage(
                          imageUrl: item.publicUrl!,
                          fit: BoxFit.cover,
                        )
                      : Container(
                          color: _surface,
                          child: const Icon(
                            Icons.image_outlined,
                            color: _textSecondary,
                          ),
                        )),
          ),

          // Cover Badge
          if (isCover)
            PositionedDirectional(
              top: 6,
              start: 6,
              child: Container(
                key: const Key('media_cover_badge'),
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: _amber,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  isArabic ? 'الغلاف / الرئيسية' : 'Cover',
                  style: const TextStyle(
                    color: Colors.black,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),

          // Upload overlay
          if (item.isUploading)
            Container(
              color: Colors.black.withValues(alpha: 0.55),
              alignment: Alignment.center,
              child: CircularProgressIndicator(
                value: item.progress > 0 ? item.progress : null,
                color: _amber,
              ),
            ),

          // Failed overlay with retry
          if (item.isFailed)
            Container(
              color: Colors.black.withValues(alpha: 0.7),
              alignment: Alignment.center,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.error_outline, color: _error, size: 26),
                  const SizedBox(height: 6),
                  TextButton(
                    onPressed: item.localUploadId == null
                        ? null
                        : () => ref
                              .read(mediaUploadProvider.notifier)
                              .retryItem(item.localUploadId!),
                    child: Text(
                      isArabic ? 'إعادة المحاولة' : 'Retry',
                      style: const TextStyle(
                        color: _amber,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),

          // Action buttons (bottom bar)
          Positioned(
            bottom: 4,
            left: 4,
            right: 4,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                if (!isCover)
                  _tileActionBtn(
                    key: Key('media_set_cover_$index'),
                    icon: Icons.star_outline_rounded,
                    tooltip: isArabic ? 'تعيين كغلاف' : 'Set as Cover',
                    onTap: () => _setAsCover(index),
                  )
                else
                  const SizedBox.shrink(),
                _tileActionBtn(
                  key: Key('media_delete_$index'),
                  icon: Icons.delete_outline_rounded,
                  color: _error,
                  tooltip: isArabic ? 'حذف' : 'Delete',
                  onTap: () => _confirmAndDelete(index, isArabic),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _tileActionBtn({
    Key? key,
    required IconData icon,
    required String tooltip,
    required VoidCallback onTap,
    Color color = Colors.white,
  }) {
    return Material(
      color: Colors.black.withValues(alpha: 0.65),
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        key: key,
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: const EdgeInsets.all(5),
          child: Tooltip(
            message: tooltip,
            child: Icon(icon, size: 16, color: color),
          ),
        ),
      ),
    );
  }

  Widget _urlField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
  }) {
    return TextField(
      controller: controller,
      style: const TextStyle(color: _textPrimary, fontSize: 13),
      keyboardType: TextInputType.url,
      onChanged: (_) => setState(_recomputeDirty),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(color: _textSecondary, fontSize: 12.5),
        prefixIcon: Icon(icon, color: _textSecondary, size: 18),
        filled: true,
        fillColor: _bg,
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: _border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: _amber),
        ),
      ),
    );
  }
}
