import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:market_space/core/design_system/deal_one_design_tokens.dart';
import 'package:market_space/core/errors/error_presenter.dart';
import 'package:market_space/core/theme/app_radii.dart';
import 'package:market_space/core/theme/app_spacing.dart';
import 'package:market_space/features/media/presentation/providers/media_providers.dart';

class UploadedAttachmentItem {
  final String publicUrl;
  final Uint8List previewBytes;

  const UploadedAttachmentItem({
    required this.publicUrl,
    required this.previewBytes,
  });
}

/// Reusable image attachment widget for complaints and technical issue reports.
/// Picks images, validates size/format, uploads via presigned R2 URLs, and displays previews.
class EvidenceAttachmentPicker extends ConsumerStatefulWidget {
  final List<UploadedAttachmentItem> attachments;
  final ValueChanged<List<UploadedAttachmentItem>> onChanged;
  final int maxItems;
  final String? label;

  const EvidenceAttachmentPicker({
    super.key,
    required this.attachments,
    required this.onChanged,
    this.maxItems = 5,
    this.label,
  });

  @override
  ConsumerState<EvidenceAttachmentPicker> createState() =>
      _EvidenceAttachmentPickerState();
}

class _EvidenceAttachmentPickerState
    extends ConsumerState<EvidenceAttachmentPicker> {
  static const int _maxBytes = 5 * 1024 * 1024;
  final _picker = ImagePicker();
  bool _uploading = false;

  String _mimeTypeFor(String path) {
    final lower = path.toLowerCase();
    if (lower.endsWith('.png')) return 'image/png';
    if (lower.endsWith('.webp')) return 'image/webp';
    return 'image/jpeg';
  }

  Future<void> _pickAndUpload() async {
    if (_uploading || widget.attachments.length >= widget.maxItems) return;
    final isArabic = Directionality.of(context) == TextDirection.rtl;

    try {
      final picked = await _picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
        maxWidth: 1600,
      );
      if (picked == null || !mounted) return;

      final bytes = await picked.readAsBytes();
      if (!mounted) return;

      if (bytes.length > _maxBytes) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: DealOneTokens.dangerRed,
            content: Text(
              isArabic
                  ? 'حجم الصورة يتجاوز 5 ميجابايت.'
                  : 'Image exceeds 5 MB limit.',
            ),
          ),
        );
        return;
      }

      setState(() => _uploading = true);
      final contentType = _mimeTypeFor(picked.path);
      final mediaRepo = ref.read(mediaRepositoryProvider);
      final targets = await mediaRepo.requestUploadUrls([contentType]);
      if (targets.isEmpty) {
        throw Exception('Upload target unavailable');
      }
      final target = targets.first;
      await mediaRepo.uploadBinary(target.uploadUrl, bytes, contentType);

      if (!mounted) return;
      final updated = [
        ...widget.attachments,
        UploadedAttachmentItem(
          publicUrl: target.publicUrl,
          previewBytes: bytes,
        ),
      ];
      widget.onChanged(updated);
    } catch (err) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: DealOneTokens.dangerRed,
          content: Text(
            ErrorPresenter.present(err, isArabic: isArabic).message,
          ),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _uploading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final canAddMore = widget.attachments.length < widget.maxItems;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                widget.label ??
                    (isArabic
                        ? 'المرفقات / لقطات الشاشة (اختياري)'
                        : 'Attachments / Screenshots (Optional)'),
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  color: DealOneTokens.textPrimaryOf(context),
                ),
              ),
            ),
            Text(
              '${widget.attachments.length}/${widget.maxItems}',
              style: TextStyle(
                fontSize: 12,
                color: DealOneTokens.textSecondaryOf(context),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.xs),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            for (var i = 0; i < widget.attachments.length; i++)
              Stack(
                clipBehavior: Clip.none,
                children: [
                  ClipRRect(
                    borderRadius: AppRadii.md,
                    child: Image.memory(
                      widget.attachments[i].previewBytes,
                      width: 76,
                      height: 76,
                      fit: BoxFit.cover,
                    ),
                  ),
                  PositionedDirectional(
                    top: -6,
                    end: -6,
                    child: GestureDetector(
                      onTap: () {
                        final copy = [...widget.attachments]..removeAt(i);
                        widget.onChanged(copy);
                      },
                      child: Container(
                        width: 22,
                        height: 22,
                        decoration: const BoxDecoration(
                          color: DealOneTokens.dangerRed,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.close_rounded,
                          size: 14,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            if (canAddMore)
              InkWell(
                onTap: _uploading ? null : _pickAndUpload,
                borderRadius: AppRadii.md,
                child: Container(
                  width: 76,
                  height: 76,
                  decoration: BoxDecoration(
                    color: DealOneTokens.inputFillOf(context),
                    borderRadius: AppRadii.md,
                    border: Border.all(
                      color: DealOneTokens.cardBorderOf(context),
                    ),
                  ),
                  child: _uploading
                      ? const Center(
                          child: SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                        )
                      : Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.add_photo_alternate_outlined,
                              size: 22,
                              color: DealOneTokens.primaryAccentOf(context),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              isArabic ? 'إضافة' : 'Add',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: DealOneTokens.textSecondaryOf(context),
                              ),
                            ),
                          ],
                        ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}
