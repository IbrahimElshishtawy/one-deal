import 'dart:io';

import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:video_compress/video_compress.dart';

/// Compression presets for pre-upload Reels / marketplace videos.
enum VideoCompressionPreset {
  dataSaver,
  balanced,
  highQuality,
}

class MediaOptimizationResult {
  const MediaOptimizationResult({
    required this.filePath,
    required this.originalBytes,
    required this.optimizedBytes,
    required this.wasCompressed,
  });

  final String filePath;
  final int originalBytes;
  final int optimizedBytes;
  final bool wasCompressed;

  double get savedRatio =>
      originalBytes <= 0 ? 0 : (1 - (optimizedBytes / originalBytes)).clamp(0, 1);
}

/// Reusable, file-based pre-upload media optimization layer.
/// Never modifies or deletes the original source file.
class MediaOptimizationService {
  const MediaOptimizationService();

  static const int _minImageBytesToCompress = 120 * 1024; // 120 KB
  static const int _minVideoBytesToCompress = 3 * 1024 * 1024; // 3 MB

  /// Compresses an image file to WebP without altering the original file.
  Future<MediaOptimizationResult> compressImage({
    required String sourcePath,
    int maxWidth = 1440,
    int maxHeight = 1440,
    int quality = 80,
  }) async {
    final source = File(sourcePath);
    final originalBytes = await source.length();
    if (originalBytes < _minImageBytesToCompress) {
      return MediaOptimizationResult(
        filePath: sourcePath,
        originalBytes: originalBytes,
        optimizedBytes: originalBytes,
        wasCompressed: false,
      );
    }

    final targetPath =
        '${Directory.systemTemp.path}/dealone_img_${DateTime.now().microsecondsSinceEpoch}.webp';

    final result = await FlutterImageCompress.compressAndGetFile(
      sourcePath,
      targetPath,
      minWidth: maxWidth,
      minHeight: maxHeight,
      quality: quality.clamp(30, 95),
      format: CompressFormat.webp,
      keepExif: false,
      autoCorrectionAngle: true,
    );

    if (result == null) {
      return MediaOptimizationResult(
        filePath: sourcePath,
        originalBytes: originalBytes,
        optimizedBytes: originalBytes,
        wasCompressed: false,
      );
    }

    final optimizedBytes = await File(result.path).length();
    if (optimizedBytes >= originalBytes) {
      // Keep original when compression does not reduce size.
      try {
        await File(result.path).delete();
      } catch (_) {}
      return MediaOptimizationResult(
        filePath: sourcePath,
        originalBytes: originalBytes,
        optimizedBytes: originalBytes,
        wasCompressed: false,
      );
    }

    return MediaOptimizationResult(
      filePath: result.path,
      originalBytes: originalBytes,
      optimizedBytes: optimizedBytes,
      wasCompressed: true,
    );
  }

  /// Compresses a video file using file-based hardware-accelerated encoding
  /// where supported by the device. Never loads the full video into RAM.
  Future<MediaOptimizationResult> compressVideo({
    required String sourcePath,
    VideoCompressionPreset preset = VideoCompressionPreset.balanced,
    int maxDurationSeconds = 60,
  }) async {
    final source = File(sourcePath);
    final originalBytes = await source.length();
    if (originalBytes < _minVideoBytesToCompress) {
      return MediaOptimizationResult(
        filePath: sourcePath,
        originalBytes: originalBytes,
        optimizedBytes: originalBytes,
        wasCompressed: false,
      );
    }

    final quality = switch (preset) {
      VideoCompressionPreset.dataSaver => VideoQuality.LowQuality,
      VideoCompressionPreset.balanced => VideoQuality.MediumQuality,
      VideoCompressionPreset.highQuality => VideoQuality.HighestQuality,
    };

    final info = await VideoCompress.compressVideo(
      sourcePath,
      quality: quality,
      deleteOrigin: false,
      includeAudio: true,
      duration: maxDurationSeconds,
    );

    final outFile = info?.file;
    if (outFile == null) {
      return MediaOptimizationResult(
        filePath: sourcePath,
        originalBytes: originalBytes,
        optimizedBytes: originalBytes,
        wasCompressed: false,
      );
    }

    final optimizedBytes = await outFile.length();
    if (optimizedBytes >= originalBytes) {
      try {
        await outFile.delete();
      } catch (_) {}
      return MediaOptimizationResult(
        filePath: sourcePath,
        originalBytes: originalBytes,
        optimizedBytes: originalBytes,
        wasCompressed: false,
      );
    }

    return MediaOptimizationResult(
      filePath: outFile.path,
      originalBytes: originalBytes,
      optimizedBytes: optimizedBytes,
      wasCompressed: true,
    );
  }

  Future<void> cancelVideoCompression() async {
    await VideoCompress.cancelCompression();
  }

  Future<void> cleanupTempCache() async {
    await VideoCompress.deleteAllCache();
  }
}
