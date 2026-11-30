import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:market_space/core/network/api_client.dart';
import 'package:market_space/core/network/api_endpoints.dart';
import 'package:market_space/features/media/data/dto/presigned_upload_dto.dart';
import 'package:market_space/features/media/data/mappers/media_mapper.dart';
import 'package:market_space/features/media/domain/entities/media_upload_target.dart';
import 'package:market_space/features/media/domain/repositories/media_repository.dart';

class MediaRepositoryImpl implements MediaRepository {
  final ApiClient apiClient;

  /// Bare Dio instance used exclusively for direct-to-storage binary PUT requests.
  /// SECURITY: This instance must never carry an Authorization header.
  final Dio _rawUploader;

  MediaRepositoryImpl({
    required this.apiClient,
    Dio? rawBinaryUploader,
  }) : _rawUploader = rawBinaryUploader ?? Dio();

  // ─── Images ───────────────────────────────────────────────────────────────

  @override
  Future<List<MediaUploadTarget>> requestUploadUrls(
    List<String> contentTypes,
  ) async {
    final response = await apiClient.post(
      ApiEndpoints.imageUploadUrls,
      data: PresignedUploadRequestDto(contentTypes: contentTypes).toJson(),
    );

    final data = response.data;
    List<dynamic> items = [];
    if (data is List) {
      items = data;
    } else if (data is Map && data['data'] is List) {
      items = data['data'] as List<dynamic>;
    }

    final dtos = items
        .map(
          (e) => PresignedTargetDto.fromJson(
            Map<String, dynamic>.from(e as Map),
          ),
        )
        .toList();

    return dtos.map(MediaMapper.toTargetEntity).toList();
  }

  // ─── Video ────────────────────────────────────────────────────────────────

  @override
  Future<VideoUploadToken> requestVideoUploadToken() async {
    final response = await apiClient.post(ApiEndpoints.videoUploadToken);
    final data = response.data;
    final json = data is Map ? Map<String, dynamic>.from(data) : <String, dynamic>{};
    return VideoUploadToken.fromJson(json);
  }

  // ─── Binary PUT (direct-to-storage) ───────────────────────────────────────

  @override
  Future<void> uploadBinary(
    String uploadUrl,
    Uint8List fileBytes,
    String contentType, {
    void Function(int sent, int total)? onProgress,
  }) async {
    // SECURITY INVARIANT: No backend bearer token is sent to external storage hosts.
    await _rawUploader.put<void>(
      uploadUrl,
      data: Stream.value(fileBytes.toList()),
      options: Options(
        headers: {
          'Content-Type': contentType,
          'Content-Length': fileBytes.length.toString(),
        },
        sendTimeout: const Duration(minutes: 5),
        receiveTimeout: const Duration(minutes: 2),
      ),
      onSendProgress: onProgress != null
          ? (sent, total) {
              if (total > 0) onProgress(sent, total);
            }
          : null,
    );
  }

  // ─── Confirm ──────────────────────────────────────────────────────────────

  @override
  Future<ConfirmUploadResult> confirmUpload({
    required String storageKey,
    String? listingId,
    int sortOrder = 0,
    bool isPrimary = false,
    String? sha256Checksum,
    int? originalSizeBytes,
    int? compressedSizeBytes,
  }) async {
    final body = <String, dynamic>{
      'storageKey': storageKey,
      'sortOrder': sortOrder,
      'isPrimary': isPrimary,
      'listingId': ?listingId,
      'sha256Checksum': ?sha256Checksum,
      'originalSizeBytes': ?originalSizeBytes,
      'compressedSizeBytes': ?compressedSizeBytes,
    };

    final response = await apiClient.post(
      ApiEndpoints.confirmUpload,
      data: body,
    );

    final data = response.data;
    final json = data is Map
        ? Map<String, dynamic>.from(data)
        : <String, dynamic>{'success': true, 'storageKey': storageKey, 'publicUrl': ''};

    return ConfirmUploadResult.fromJson(json);
  }
}
