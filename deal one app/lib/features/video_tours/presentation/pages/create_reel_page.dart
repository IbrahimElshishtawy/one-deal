import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:market_space/core/media/media_optimization_service.dart';
import 'package:market_space/features/video_tours/data/datasources/seller_reels_remote_datasource.dart';
import 'package:market_space/features/video_tours/presentation/providers/seller_reels_providers.dart';
import 'package:market_space/features/video_tours/presentation/widgets/reel_media_states.dart';

/// Real Create & Upload Reel screen wired to `/api/v1/seller/reels/*`.
/// Never contains Cloudflare credentials or mock upload logic.
class CreateReelPage extends ConsumerStatefulWidget {
  const CreateReelPage({super.key, this.initialSectionSlug});

  final String? initialSectionSlug;

  @override
  ConsumerState<CreateReelPage> createState() => _CreateReelPageState();
}

class _CreateReelPageState extends ConsumerState<CreateReelPage> {
  static const _sections = <String, String>{
    'real-estate': 'العقارات',
    'home-appliances': 'الأجهزة والديكور',
    'services': 'الخدمات',
    'building-materials': 'مواد البناء',
    'cars': 'السيارات',
    'fashion': 'الأزياء',
  };

  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _captionController = TextEditingController();
  final _picker = ImagePicker();
  final _optimizer = const MediaOptimizationService();

  late String _sectionSlug;
  String? _videoPath;
  String? _optimizedVideoPath;
  SellerReelUploadSession? _activeSession;
  bool _videoUploaded = false;
  double _uploadProgress = 0;
  bool _isBusy = false;
  bool _uploadFailed = false;
  String? _statusLabel;
  String? _errorMessage;
  CancelToken? _cancelToken;

  @override
  void initState() {
    super.initState();
    _sectionSlug = _sections.containsKey(widget.initialSectionSlug)
        ? widget.initialSectionSlug!
        : 'cars';
  }

  @override
  void dispose() {
    _cancelToken?.cancel();
    _titleController.dispose();
    _captionController.dispose();
    super.dispose();
  }

  Future<void> _pickVideo() async {
    final file = await _picker.pickVideo(
      source: ImageSource.gallery,
      maxDuration: const Duration(seconds: 180),
    );
    if (file == null || !mounted) return;
    setState(() {
      _videoPath = file.path;
      _optimizedVideoPath = null;
      _activeSession = null;
      _videoUploaded = false;
      _errorMessage = null;
      _uploadFailed = false;
      _uploadProgress = 0;
    });
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (_videoPath == null) {
      setState(() => _errorMessage = 'يرجى اختيار فيديو أولاً.');
      return;
    }

    _cancelToken?.cancel();
    _cancelToken = CancelToken();

    setState(() {
      _isBusy = true;
      _uploadFailed = false;
      _errorMessage = null;
      if (!_videoUploaded) {
        _uploadProgress = 0;
      }
      _statusLabel = _videoUploaded
          ? 'جاري حفظ الريل وإرساله للمراجعة...'
          : 'جاري تجهيز وضغط الفيديو...';
    });

    try {
      final ds = ref.read(sellerReelsRemoteDataSourceProvider);

      if (!_videoUploaded) {
        if (_optimizedVideoPath == null) {
          final optimized = await _optimizer.compressVideo(
            sourcePath: _videoPath!,
            preset: VideoCompressionPreset.balanced,
          );
          _optimizedVideoPath = optimized.filePath;
        }

        if (!mounted) return;

        final needsNewSession =
            _activeSession == null || _activeSession!.isExpired;
        if (needsNewSession) {
          setState(() => _statusLabel = 'جاري إنشاء جلسة الرفع...');
          _activeSession = await ds.createUploadSession(
            sectionSlug: _sectionSlug,
          );
        }

        final session = _activeSession!;
        if (!mounted) return;
        setState(() => _statusLabel = 'جاري رفع الفيديو...');

        await ds.uploadVideoFile(
          uploadUrl: session.uploadUrl,
          filePath: _optimizedVideoPath!,
          cancelToken: _cancelToken,
          onSendProgress: (sent, total) {
            if (!mounted || total <= 0) return;
            setState(() => _uploadProgress = sent / total);
          },
        );
        _videoUploaded = true;
      }

      if (!mounted) return;
      setState(() => _statusLabel = 'جاري حفظ الريل وإرساله للمراجعة...');

      await ds.createReel(
        assetId: _activeSession!.assetId,
        sectionSlug: _sectionSlug,
        title: _titleController.text.trim(),
        caption: _captionController.text.trim(),
      );

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تم رفع الريل وإرساله للمراجعة بنجاح.')),
      );
      context.pop(true);
    } on DioException catch (e) {
      if (!mounted) return;
      if (CancelToken.isCancel(e)) {
        setState(() {
          _isBusy = false;
          _statusLabel = null;
          _errorMessage = 'تم إلغاء الرفع.';
        });
        return;
      }
      final statusCode = e.response?.statusCode;
      if (statusCode == 401 || statusCode == 403 || statusCode == 410) {
        // Session expired or forbidden — force a fresh session on retry.
        if (statusCode == 410 || statusCode == 401) {
          _activeSession = null;
        }
      }
      setState(() {
        _isBusy = false;
        _uploadFailed = true;
        _errorMessage = statusCode == 403
            ? 'ليس لديك صلاحية النشر في هذا القسم.'
            : (statusCode == 410
                  ? 'انتهت صلاحية رابط الرفع. اضغط إعادة المحاولة لإنشاء جلسة جديدة.'
                  : 'فشل رفع الفيديو. يرجى المحاولة مرة أخرى.');
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isBusy = false;
        _uploadFailed = true;
        _errorMessage = 'حدث خطأ أثناء تجهيز أو رفع الفيديو.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: const Color(0xFF0D0D12),
        appBar: AppBar(
          backgroundColor: const Color(0xFF14141A),
          title: const Text('إنشاء ريل جديد'),
        ),
        body: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              OutlinedButton.icon(
                onPressed: _isBusy ? null : _pickVideo,
                icon: const Icon(Icons.video_library_rounded),
                label: Text(
                  _videoPath == null ? 'اختيار فيديو من المعرض' : 'تغيير الفيديو',
                ),
              ),
              if (_videoPath != null) ...[
                const SizedBox(height: 8),
                Text(
                  _videoPath!.split('/').last,
                  style: const TextStyle(color: Colors.white60, fontSize: 12),
                  overflow: TextOverflow.ellipsis,
                ),
              ],
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                initialValue: _sectionSlug,
                dropdownColor: const Color(0xFF181822),
                decoration: const InputDecoration(labelText: 'القسم'),
                items: _sections.entries
                    .map(
                      (e) => DropdownMenuItem(
                        value: e.key,
                        child: Text(e.value),
                      ),
                    )
                    .toList(growable: false),
                onChanged: _isBusy
                    ? null
                    : (v) {
                        if (v != null) setState(() => _sectionSlug = v);
                      },
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _titleController,
                enabled: !_isBusy,
                decoration: const InputDecoration(labelText: 'عنوان الريل'),
                validator: (v) {
                  final t = (v ?? '').trim();
                  if (t.length < 3) {
                    return 'العنوان يجب أن يكون 3 أحرف على الأقل';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _captionController,
                enabled: !_isBusy,
                maxLines: 3,
                decoration: const InputDecoration(labelText: 'وصف الريل (اختياري)'),
              ),
              const SizedBox(height: 20),
              if (_isBusy || _uploadFailed)
                MediaUploadProgress(
                  progress: _uploadProgress,
                  label: _statusLabel ?? 'جاري الرفع...',
                  isFailed: _uploadFailed,
                  onCancel: _isBusy ? () => _cancelToken?.cancel() : null,
                  onRetry: _uploadFailed ? _submit : null,
                ),
              if (_errorMessage != null) ...[
                const SizedBox(height: 10),
                Text(
                  _errorMessage!,
                  style: const TextStyle(color: Colors.redAccent, fontSize: 13),
                ),
              ],
              const SizedBox(height: 20),
              FilledButton.icon(
                onPressed: _isBusy ? null : _submit,
                icon: const Icon(Icons.cloud_upload_rounded),
                label: const Text('رفع وإرسال للمراجعة'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
