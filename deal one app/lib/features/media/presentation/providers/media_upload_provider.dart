import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:market_space/features/media/application/services/media_compression_service.dart';
import 'package:market_space/features/media/domain/repositories/media_repository.dart';
import 'package:market_space/features/media/presentation/providers/media_providers.dart';

// ─── Providers ────────────────────────────────────────────────────────────────

final mediaCompressionServiceProvider = Provider<MediaCompressionService>(
  (_) => MediaCompressionService(),
);

final mediaUploadProvider =
    StateNotifierProvider<MediaUploadNotifier, MediaUploadState>((ref) {
  return MediaUploadNotifier(
    repository: ref.watch(mediaRepositoryProvider),
    compressionService: ref.watch(mediaCompressionServiceProvider),
  );
});

// ─── State Model ──────────────────────────────────────────────────────────────

enum MediaUploadStatus {
  pending,
  compressing,
  uploading,
  confirming,
  done,
  error,
}

class MediaUploadItem {
  final String id; // local identifier (UUID)
  final String localPath; // original file path
  final bool isVideo;
  final MediaUploadStatus status;
  final double progress; // 0.0 .. 1.0 (upload progress)
  final String? storageKey; // set after confirm
  final String? publicUrl; // set after confirm
  final String? streamUid; // video only
  final String? errorMessage;
  final int originalSize;
  final int compressedSize;

  /// Thumbnail bytes shown in the grid (compressed WebP for images).
  final Uint8List? thumbnailBytes;

  const MediaUploadItem({
    required this.id,
    required this.localPath,
    required this.isVideo,
    this.status = MediaUploadStatus.pending,
    this.progress = 0.0,
    this.storageKey,
    this.publicUrl,
    this.streamUid,
    this.errorMessage,
    this.originalSize = 0,
    this.compressedSize = 0,
    this.thumbnailBytes,
  });

  bool get isConfirmed => status == MediaUploadStatus.done && storageKey != null;

  /// Compression ratio as a percentage reduction (0–100).
  double get compressionPercent {
    if (originalSize == 0) return 0;
    return ((1 - compressedSize / originalSize) * 100).clamp(0.0, 100.0);
  }

  String get compressionLabel {
    final pct = compressionPercent.round();
    return pct > 0 ? '↓ $pct%' : '';
  }

  MediaUploadItem copyWith({
    MediaUploadStatus? status,
    double? progress,
    String? storageKey,
    String? publicUrl,
    String? streamUid,
    String? errorMessage,
    int? originalSize,
    int? compressedSize,
    Uint8List? thumbnailBytes,
  }) {
    return MediaUploadItem(
      id: id,
      localPath: localPath,
      isVideo: isVideo,
      status: status ?? this.status,
      progress: progress ?? this.progress,
      storageKey: storageKey ?? this.storageKey,
      publicUrl: publicUrl ?? this.publicUrl,
      streamUid: streamUid ?? this.streamUid,
      errorMessage: errorMessage,
      originalSize: originalSize ?? this.originalSize,
      compressedSize: compressedSize ?? this.compressedSize,
      thumbnailBytes: thumbnailBytes ?? this.thumbnailBytes,
    );
  }
}

class MediaUploadState {
  final List<MediaUploadItem> items;
  final bool isProcessing;

  const MediaUploadState({
    this.items = const [],
    this.isProcessing = false,
  });

  MediaUploadState copyWith({
    List<MediaUploadItem>? items,
    bool? isProcessing,
  }) {
    return MediaUploadState(
      items: items ?? this.items,
      isProcessing: isProcessing ?? this.isProcessing,
    );
  }

  List<MediaUploadItem> get images =>
      items.where((i) => !i.isVideo).toList();

  MediaUploadItem? get video =>
      items.where((i) => i.isVideo).firstOrNull;

  List<String> get confirmedImageStorageKeys => items
      .where((i) => !i.isVideo && i.isConfirmed && i.storageKey != null)
      .map((i) => i.storageKey!)
      .toList();

  String? get confirmedVideoStreamUid =>
      items.where((i) => i.isVideo && i.isConfirmed).firstOrNull?.streamUid;

  bool get hasError => items.any((i) => i.status == MediaUploadStatus.error);

  bool get allDone =>
      items.isNotEmpty && items.every((i) => i.status == MediaUploadStatus.done);
}

// ─── Notifier ─────────────────────────────────────────────────────────────────

class MediaUploadNotifier extends StateNotifier<MediaUploadState> {
  final MediaRepository _repository;
  final MediaCompressionService _compressionService;

  MediaUploadNotifier({
    required MediaRepository repository,
    required MediaCompressionService compressionService,
  })  : _repository = repository,
        _compressionService = compressionService,
        super(const MediaUploadState());

  // ── Public API ──────────────────────────────────────────────────────────────

  Future<void> addImages(List<XFile> files) async {
    // Filter: max 10 total images
    final existing = state.images.length;
    final allowed = (10 - existing).clamp(0, 10);
    if (allowed == 0) return;
    final toAdd = files.take(allowed).toList();

    // Add all as "pending" immediately so the UI shows them
    final newItems = toAdd.map(
      (f) => MediaUploadItem(
        id: _uuid(),
        localPath: f.path,
        isVideo: false,
        status: MediaUploadStatus.pending,
      ),
    );
    state = state.copyWith(
      items: [...state.items, ...newItems],
      isProcessing: true,
    );

    // Process sequentially to avoid memory spikes
    for (int i = 0; i < toAdd.length; i++) {
      final file = toAdd[i];
      final item = newItems.elementAt(i);
      await _processImage(file, item.id);
    }

    state = state.copyWith(isProcessing: false);
  }

  Future<void> addVideo(XFile file) async {
    // Only one video allowed per listing
    final existing = state.video;
    if (existing != null) {
      removeItem(existing.id);
    }

    final item = MediaUploadItem(
      id: _uuid(),
      localPath: file.path,
      isVideo: true,
      status: MediaUploadStatus.pending,
    );
    state = state.copyWith(
      items: [...state.items, item],
      isProcessing: true,
    );

    await _processVideo(file, item.id);

    state = state.copyWith(isProcessing: false);
  }

  void removeItem(String id) {
    state = state.copyWith(
      items: state.items.where((i) => i.id != id).toList(),
    );
  }

  void reorderImages(int oldIndex, int newIndex) {
    final images = state.images.toList();
    if (oldIndex < 0 ||
        oldIndex >= images.length ||
        newIndex < 0 ||
        newIndex >= images.length) {
      return;
    }

    final item = images.removeAt(oldIndex);
    images.insert(newIndex, item);

    // Rebuild items list: images first (reordered), then video at the end
    final video = state.video;
    state = state.copyWith(
      items: [...images, ?video],
    );
  }

  void retryItem(String id) {
    // Find the item, reset to pending and trigger re-processing
    final item = _findItem(id);
    if (item == null) return;

    _updateItem(id, (i) => i.copyWith(
          status: MediaUploadStatus.pending,
          errorMessage: null,
          progress: 0,
        ));

    if (item.isVideo) {
      addVideo(XFile(item.localPath));
    } else {
      addImages([XFile(item.localPath)]);
    }
  }

  void reset() {
    state = const MediaUploadState();
  }

  // ── Private processing ──────────────────────────────────────────────────────

  Future<void> _processImage(XFile file, String itemId) async {
    try {
      // 1 — Compress
      _updateItem(itemId, (i) => i.copyWith(
            status: MediaUploadStatus.compressing,
          ));

      final CompressionResult result;
      try {
        result = await _compressionService.compressImage(file);
      } on MediaCompressionException catch (e) {
        _markError(itemId, e.message);
        return;
      }

      _updateItem(itemId, (i) => i.copyWith(
            originalSize: result.originalSize,
            compressedSize: result.compressedSize,
            thumbnailBytes: result.bytes,
            status: MediaUploadStatus.uploading,
            progress: 0.0,
          ));

      // 2 — Request presigned URL
      final targets = await _repository.requestUploadUrls(
        [result.contentType],
      );
      if (targets.isEmpty) {
        _markError(itemId, 'No upload URL received from server');
        return;
      }
      final target = targets.first;

      // 3 — Upload binary to R2
      await _repository.uploadBinary(
        target.uploadUrl,
        result.bytes,
        result.contentType,
        onProgress: (sent, total) {
          if (total > 0) {
            _updateItem(
              itemId,
              (i) => i.copyWith(progress: sent / total),
            );
          }
        },
      );

      _updateItem(itemId, (i) => i.copyWith(
            status: MediaUploadStatus.confirming,
            progress: 1.0,
          ));

      // 4 — Confirm with backend (including SHA-256 integrity digest)
      final digest = sha256.convert(result.bytes).toString();
      final confirmed = await _repository.confirmUpload(
        storageKey: target.storageKey,
        sortOrder: state.images.indexWhere((i) => i.id == itemId),
        isPrimary: state.images.firstOrNull?.id == itemId,
        sha256Checksum: digest,
        compressedSizeBytes: result.compressedSize,
        originalSizeBytes: result.originalSize,
      );

      _updateItem(itemId, (i) => i.copyWith(
            status: MediaUploadStatus.done,
            storageKey: confirmed.storageKey,
            publicUrl: confirmed.publicUrl,
          ));
    } catch (e) {
      _markError(itemId, _friendlyError(e));
    }
  }

  Future<void> _processVideo(XFile file, String itemId) async {
    try {
      // 1 — Compress
      _updateItem(itemId, (i) => i.copyWith(
            status: MediaUploadStatus.compressing,
          ));

      final CompressionResult result;
      try {
        result = await _compressionService.compressVideo(file);
      } on MediaCompressionException catch (e) {
        _markError(itemId, e.message);
        return;
      }

      _updateItem(itemId, (i) => i.copyWith(
            originalSize: result.originalSize,
            compressedSize: result.compressedSize,
            status: MediaUploadStatus.uploading,
            progress: 0.0,
          ));

      // 2 — Request Cloudflare Stream token
      final token = await _repository.requestVideoUploadToken();
      if (token.uploadUrl.isEmpty) {
        _markError(itemId, 'No video upload token received from server');
        return;
      }

      // 3 — Upload binary to Cloudflare Stream (simple PUT for small files)
      await _repository.uploadBinary(
        token.uploadUrl,
        result.bytes,
        result.contentType,
        onProgress: (sent, total) {
          if (total > 0) {
            _updateItem(
              itemId,
              (i) => i.copyWith(progress: sent / total),
            );
          }
        },
      );

      _updateItem(itemId, (i) => i.copyWith(
            status: MediaUploadStatus.done,
            storageKey: token.storageKey,
            streamUid: token.streamUid,
            progress: 1.0,
          ));
    } catch (e) {
      _markError(itemId, _friendlyError(e));
    }
  }

  // ── Helpers ─────────────────────────────────────────────────────────────────

  void _updateItem(String id, MediaUploadItem Function(MediaUploadItem) update) {
    state = state.copyWith(
      items: state.items.map((i) => i.id == id ? update(i) : i).toList(),
    );
  }

  void _markError(String id, String message) {
    _updateItem(id, (i) => i.copyWith(
          status: MediaUploadStatus.error,
          errorMessage: message,
        ));
  }

  MediaUploadItem? _findItem(String id) =>
      state.items.where((i) => i.id == id).firstOrNull;

  String _friendlyError(Object e) {
    final msg = e.toString();
    if (msg.contains('SocketException') || msg.contains('Connection')) {
      return 'تعذّر الاتصال بالخادم. يُرجى التحقق من الإنترنت.';
    }
    if (msg.contains('403') || msg.contains('Forbidden')) {
      return 'غير مصرّح بهذه العملية. يُرجى تسجيل الدخول مجدداً.';
    }
    if (msg.contains('timeout')) {
      return 'انتهت مهلة الرفع. يُرجى المحاولة مرة أخرى.';
    }
    return 'فشل الرفع. يُرجى المحاولة مرة أخرى.';
  }

  int _uuidCounter = 0;
  String _uuid() {
    _uuidCounter++;
    return '${DateTime.now().microsecondsSinceEpoch}-$_uuidCounter';
  }
}
