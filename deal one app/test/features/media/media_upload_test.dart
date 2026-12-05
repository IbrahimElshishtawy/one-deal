import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:market_space/features/media/application/services/media_compression_service.dart';
import 'package:market_space/features/media/domain/entities/media_upload_target.dart';
import 'package:market_space/features/media/domain/repositories/media_repository.dart';
import 'package:market_space/features/media/presentation/providers/media_upload_provider.dart';
import 'package:market_space/features/media/presentation/widgets/media_picker_upload_section.dart';

class _FakeMediaRepository implements MediaRepository {
  final List<String> confirmedKeys = [];
  String? lastSha256;
  int? lastOriginalSize;
  int? lastCompressedSize;
  bool shouldFailUpload = false;

  @override
  Future<List<MediaUploadTarget>> requestUploadUrls(
    List<String> contentTypes,
  ) async {
    return contentTypes.asMap().entries.map((e) {
      return MediaUploadTarget(
        storageKey: 'uploads/images/2026-12/user-1/img-${e.key}.webp',
        uploadUrl: 'https://example-r2.test/img-${e.key}.webp',
        publicUrl:
            'https://cdn.example.test/uploads/images/2026-12/user-1/img-${e.key}.webp',
        contentType: e.value,
      );
    }).toList();
  }

  @override
  Future<VideoUploadToken> requestVideoUploadToken() async {
    return const VideoUploadToken(
      streamUid: 'stream-uid-123',
      uploadUrl: 'https://upload.videodelivery.net/stream-uid-123',
      storageKey: 'uploads/videos/2026-12/user-1/vid-1.mp4',
    );
  }

  @override
  Future<void> uploadBinary(
    String uploadUrl,
    Uint8List fileBytes,
    String contentType, {
    void Function(int sent, int total)? onProgress,
  }) async {
    if (shouldFailUpload) {
      throw Exception('Network error');
    }
    onProgress?.call(fileBytes.length ~/ 2, fileBytes.length);
    onProgress?.call(fileBytes.length, fileBytes.length);
  }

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
    confirmedKeys.add(storageKey);
    lastSha256 = sha256Checksum;
    lastOriginalSize = originalSizeBytes;
    lastCompressedSize = compressedSizeBytes;
    return ConfirmUploadResult(
      success: true,
      storageKey: storageKey,
      publicUrl: 'https://cdn.example.test/$storageKey',
      mediaId: 'media-id-${confirmedKeys.length}',
    );
  }
}

class _FakeCompressionService extends MediaCompressionService {
  bool shouldFail = false;

  // Minimal 1x1 transparent WebP bytes
  static final Uint8List _sampleWebp = Uint8List.fromList([
    0x52,
    0x49,
    0x46,
    0x46,
    0x1A,
    0x00,
    0x00,
    0x00,
    0x57,
    0x45,
    0x42,
    0x50,
    0x56,
    0x50,
    0x38,
    0x4C,
    0x0D,
    0x00,
    0x00,
    0x00,
    0x2F,
    0x00,
    0x00,
    0x00,
    0x10,
    0x07,
    0x10,
    0x11,
    0x11,
    0x88,
    0x88,
    0xFE,
    0x07,
    0x00,
  ]);

  @override
  Future<CompressionResult> compressImage(XFile file) async {
    if (shouldFail) {
      throw const MediaCompressionException('Image too large');
    }
    return CompressionResult(
      bytes: _sampleWebp,
      contentType: 'image/webp',
      originalSize: 1000,
      compressedSize: 200,
    );
  }

  @override
  Future<CompressionResult> compressVideo(XFile file) async {
    if (shouldFail) {
      throw const MediaCompressionException('Video too large');
    }
    return CompressionResult(
      bytes: Uint8List.fromList([0, 0, 0, 24, 0x66, 0x74, 0x79, 0x70]),
      contentType: 'video/mp4',
      originalSize: 10000,
      compressedSize: 2500,
      compressedFilePath: '/tmp/compressed.mp4',
    );
  }
}

void main() {
  group('CompressionResult', () {
    test('computes compressionPercent and compressionLabel accurately', () {
      final res = CompressionResult(
        bytes: Uint8List(200),
        contentType: 'image/webp',
        originalSize: 1000,
        compressedSize: 200,
      );
      expect(res.compressionPercent, closeTo(80.0, 0.01));
      expect(res.compressionLabel, '↓ 80%');
    });
  });

  group('MediaUploadNotifier', () {
    late _FakeMediaRepository repo;
    late _FakeCompressionService compressor;
    late MediaUploadNotifier notifier;

    setUp(() {
      repo = _FakeMediaRepository();
      compressor = _FakeCompressionService();
      notifier = MediaUploadNotifier(
        repository: repo,
        compressionService: compressor,
      );
    });

    test('addImages compresses, uploads, and confirms with SHA-256', () async {
      await notifier.addImages([XFile('/fake/photo1.jpg')]);

      expect(notifier.state.items.length, 1);
      final item = notifier.state.items.first;
      expect(item.status, MediaUploadStatus.done);
      expect(item.compressionLabel, '↓ 80%');
      expect(notifier.state.confirmedImageStorageKeys, [
        'uploads/images/2026-12/user-1/img-0.webp',
      ]);
      expect(repo.lastSha256, isNotNull);
      expect(repo.lastSha256!.length, 64);
      expect(repo.lastOriginalSize, 1000);
      expect(repo.lastCompressedSize, 200);
    });

    test('addVideo compresses and uploads to Cloudflare Stream', () async {
      await notifier.addVideo(XFile('/fake/tour.mp4'));

      expect(notifier.state.video, isNotNull);
      expect(notifier.state.video!.status, MediaUploadStatus.done);
      expect(notifier.state.confirmedVideoStreamUid, 'stream-uid-123');
    });

    test('addImages records error when compression fails', () async {
      compressor.shouldFail = true;
      await notifier.addImages([XFile('/fake/huge.jpg')]);

      expect(notifier.state.hasError, isTrue);
      expect(notifier.state.items.first.errorMessage, 'Image too large');
      expect(notifier.state.confirmedImageStorageKeys, isEmpty);
    });

    test('reorderImages updates order while keeping video at end', () async {
      await notifier.addImages([XFile('/fake/1.jpg'), XFile('/fake/2.jpg')]);
      await notifier.addVideo(XFile('/fake/v.mp4'));

      final firstId = notifier.state.images[0].id;
      final secondId = notifier.state.images[1].id;

      notifier.reorderImages(0, 1);

      expect(notifier.state.images[0].id, secondId);
      expect(notifier.state.images[1].id, firstId);
      expect(notifier.state.items.last.isVideo, isTrue);
    });
  });

  group('MediaPickerUploadSection Widget', () {
    testWidgets('renders add buttons and empty state', (tester) async {
      final repo = _FakeMediaRepository();
      final compressor = _FakeCompressionService();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            mediaUploadProvider.overrideWith(
              (ref) => MediaUploadNotifier(
                repository: repo,
                compressionService: compressor,
              ),
            ),
          ],
          child: const MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(child: MediaPickerUploadSection()),
            ),
          ),
        ),
      );

      expect(find.text('أضف صور'), findsOneWidget);
      expect(find.text('أضف فيديو'), findsOneWidget);
      expect(find.text('أضف صوراً وفيديو لإبراز إعلانك'), findsOneWidget);
    });

    testWidgets('displays uploaded image tile with compression badge', (
      tester,
    ) async {
      final repo = _FakeMediaRepository();
      final compressor = _FakeCompressionService();
      final notifier = MediaUploadNotifier(
        repository: repo,
        compressionService: compressor,
      );
      await notifier.addImages([XFile('/fake/a.jpg')]);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [mediaUploadProvider.overrideWith((ref) => notifier)],
          child: const MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(child: MediaPickerUploadSection()),
            ),
          ),
        ),
      );

      expect(find.text('↓ 80%'), findsOneWidget);
      expect(find.text('رئيسية'), findsOneWidget);
    });
  });
}
