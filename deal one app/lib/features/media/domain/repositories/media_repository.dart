import 'dart:typed_data';
import 'package:market_space/features/media/domain/entities/media_upload_target.dart';

/// Contract for all media upload operations.
/// Implementations must never forward the backend bearer token to any
/// third-party storage host (R2 / Cloudflare Stream).
abstract class MediaRepository {
  /// Requests presigned PUT upload URLs from the backend for a list of image MIME types.
  Future<List<MediaUploadTarget>> requestUploadUrls(List<String> contentTypes);

  /// Requests a Cloudflare Stream direct-upload token for a listing video.
  Future<VideoUploadToken> requestVideoUploadToken();

  /// Directly uploads binary bytes to a presigned PUT URL (images → R2).
  /// SECURITY: No backend auth headers are sent to this URL.
  Future<void> uploadBinary(
    String uploadUrl,
    Uint8List fileBytes,
    String contentType, {
    void Function(int sent, int total)? onProgress,
  });

  /// Confirms a completed upload with the backend so a DB record is created.
  Future<ConfirmUploadResult> confirmUpload({
    required String storageKey,
    String? listingId,
    int sortOrder,
    bool isPrimary,
    String? sha256Checksum,
    int? originalSizeBytes,
    int? compressedSizeBytes,
  });
}

/// Cloudflare Stream direct-upload token from the backend.
class VideoUploadToken {
  final String streamUid;
  final String uploadUrl;
  final String storageKey;

  const VideoUploadToken({
    required this.streamUid,
    required this.uploadUrl,
    required this.storageKey,
  });

  factory VideoUploadToken.fromJson(Map<String, dynamic> json) {
    return VideoUploadToken(
      streamUid: json['streamUid']?.toString() ?? '',
      uploadUrl: json['uploadUrl']?.toString() ?? '',
      storageKey: json['storageKey']?.toString() ?? '',
    );
  }
}

/// Result of a confirmed upload.
class ConfirmUploadResult {
  final bool success;
  final String storageKey;
  final String publicUrl;
  final String? mediaId;

  const ConfirmUploadResult({
    required this.success,
    required this.storageKey,
    required this.publicUrl,
    this.mediaId,
  });

  factory ConfirmUploadResult.fromJson(Map<String, dynamic> json) {
    return ConfirmUploadResult(
      success: json['success'] as bool? ?? false,
      storageKey: json['storageKey']?.toString() ?? '',
      publicUrl: json['publicUrl']?.toString() ?? '',
      mediaId: json['mediaId']?.toString(),
    );
  }
}
