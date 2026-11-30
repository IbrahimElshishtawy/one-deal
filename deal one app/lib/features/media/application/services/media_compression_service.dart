import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:video_compress/video_compress.dart';

/// Result of a media compression operation.
class CompressionResult {
  /// Compressed bytes ready for direct-to-storage upload.
  final Uint8List bytes;

  /// MIME content type of the compressed file (e.g. `image/webp`, `video/mp4`).
  final String contentType;

  /// Original size in bytes before compression.
  final int originalSize;

  /// Compressed size in bytes after compression.
  final int compressedSize;

  /// Absolute path to the compressed file on disk (video only; null for images).
  final String? compressedFilePath;

  const CompressionResult({
    required this.bytes,
    required this.contentType,
    required this.originalSize,
    required this.compressedSize,
    this.compressedFilePath,
  });

  /// Compression ratio as a percentage reduction (0–100).
  double get compressionPercent {
    if (originalSize == 0) return 0;
    return ((1 - compressedSize / originalSize) * 100).clamp(0, 100);
  }

  /// Human-readable compression summary, e.g. "↓ 67%".
  String get compressionLabel {
    final pct = compressionPercent.round();
    return '↓ $pct%';
  }
}

/// Compresses images and videos before upload to minimize bandwidth and storage.
///
/// **Image strategy:** WebP at quality 82, max dimension 1 200 px.
///   - Target MIME: `image/webp`
///   - Preserves EXIF orientation.
///
/// **Video strategy:** 720p H.264, 20 fps via `video_compress`.
///   - Target MIME: `video/mp4`
///   - Strips unnecessary metadata.
///
/// All compression runs on a background isolate / native thread and
/// never blocks the UI thread.
class MediaCompressionService {
  static const int _maxImageDimension = 1200;
  static const int _imageQuality = 82;
  static const int _maxImageBytes = 15 * 1024 * 1024; // 15 MB hard cap
  static const int _maxVideoBytes = 60 * 1024 * 1024; // 60 MB hard cap

  /// Compresses an image file to WebP.
  ///
  /// Throws [MediaCompressionException] if the compressed result is too large
  /// or if compression itself fails.
  Future<CompressionResult> compressImage(XFile file) async {
    final originalBytes = await file.readAsBytes();
    final originalSize = originalBytes.length;

    final compressed = await FlutterImageCompress.compressWithList(
      originalBytes,
      minWidth: _maxImageDimension,
      minHeight: _maxImageDimension,
      quality: _imageQuality,
      format: CompressFormat.webp,
      keepExif: true,
    );

    if (compressed.isEmpty) {
      throw MediaCompressionException(
        'Image compression returned an empty result',
      );
    }

    if (compressed.length > _maxImageBytes) {
      throw MediaCompressionException(
        'Compressed image exceeds maximum allowed size '
        '(${(compressed.length / (1024 * 1024)).toStringAsFixed(1)} MB). '
        'Please choose a smaller image.',
      );
    }

    return CompressionResult(
      bytes: compressed,
      contentType: 'image/webp',
      originalSize: originalSize,
      compressedSize: compressed.length,
    );
  }

  /// Compresses a video file to 720p H.264 at 20 fps.
  ///
  /// Returns the compressed bytes **and** keeps the compressed file path
  /// so the caller can pass it to a TUS uploader if needed.
  Future<CompressionResult> compressVideo(XFile file) async {
    final originalFile = File(file.path);
    if (!originalFile.existsSync()) {
      throw MediaCompressionException('Video file not found: ${file.path}');
    }
    final originalSize = originalFile.lengthSync();

    final info = await VideoCompress.compressVideo(
      file.path,
      quality: VideoQuality.MediumQuality, // 720p
      includeAudio: true,
      frameRate: 20,
      deleteOrigin: false,
    );

    if (info == null || info.path == null) {
      throw MediaCompressionException(
        'Video compression failed — no output produced',
      );
    }

    final compressedFile = File(info.path!);
    if (!compressedFile.existsSync()) {
      throw MediaCompressionException(
        'Compressed video file missing at path: ${info.path}',
      );
    }

    final compressedBytes = await compressedFile.readAsBytes();

    if (compressedBytes.length > _maxVideoBytes) {
      await _tryDeleteFile(compressedFile);
      throw MediaCompressionException(
        'Compressed video exceeds maximum allowed size '
        '(${(compressedBytes.length / (1024 * 1024)).toStringAsFixed(1)} MB). '
        'Please choose a shorter clip (max ~60 seconds).',
      );
    }

    return CompressionResult(
      bytes: compressedBytes,
      contentType: 'video/mp4',
      originalSize: originalSize,
      compressedSize: compressedBytes.length,
      compressedFilePath: info.path,
    );
  }

  /// Cancels an in-progress video compression (best-effort).
  Future<void> cancelVideoCompression() async {
    await VideoCompress.cancelCompression();
  }

  Future<void> _tryDeleteFile(File file) async {
    try {
      if (file.existsSync()) await file.delete();
    } catch (_) {
      // best-effort cleanup
    }
  }
}

/// Thrown when compression fails or the result violates size constraints.
class MediaCompressionException implements Exception {
  final String message;
  const MediaCompressionException(this.message);

  @override
  String toString() => 'MediaCompressionException: $message';
}
