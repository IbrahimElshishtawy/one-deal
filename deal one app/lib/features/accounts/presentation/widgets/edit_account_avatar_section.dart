import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:market_space/core/design_system/deal_one_design_tokens.dart';
import 'package:market_space/core/design_system/deal_one_ui_states.dart';
import 'package:market_space/core/theme/app_spacing.dart';

/// Centered avatar picker header with local preview and upload progress indicator.
class EditAccountAvatarSection extends StatelessWidget {
  final String fullName;
  final String? avatarUrl;
  final Uint8List? previewBytes;
  final bool isUploading;
  final VoidCallback onChangeAvatarTap;

  const EditAccountAvatarSection({
    super.key,
    required this.fullName,
    required this.onChangeAvatarTap,
    this.avatarUrl,
    this.previewBytes,
    this.isUploading = false,
  });

  @override
  Widget build(BuildContext context) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Stack(
          alignment: Alignment.center,
          children: [
            if (previewBytes != null)
              GestureDetector(
                onTap: isUploading ? null : onChangeAvatarTap,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    ClipOval(
                      child: Image.memory(
                        previewBytes!,
                        width: 96,
                        height: 96,
                        fit: BoxFit.cover,
                      ),
                    ),
                    PositionedDirectional(
                      bottom: 0,
                      end: 0,
                      child: _CameraBadge(isUploading: isUploading),
                    ),
                  ],
                ),
              )
            else
              DealOneAvatar(
                imageUrl: avatarUrl,
                fallbackText: fullName,
                size: 96,
                onTap: isUploading ? null : onChangeAvatarTap,
                badge: _CameraBadge(isUploading: isUploading),
              ),
            if (isUploading)
              Container(
                width: 96,
                height: 96,
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.45),
                  shape: BoxShape.circle,
                ),
                child: const Center(
                  child: SizedBox(
                    width: 28,
                    height: 28,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.5,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        InkWell(
          onTap: isUploading ? null : onChangeAvatarTap,
          borderRadius: BorderRadius.circular(10),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.add_a_photo_outlined,
                  size: 18,
                  color: DealOneTokens.textPrimaryOf(context),
                ),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    isUploading
                        ? (isArabic
                              ? 'جاري رفع الصورة...'
                              : 'Uploading photo...')
                        : (isArabic
                              ? 'تغيير الصورة الشخصية'
                              : 'Change Profile Photo'),
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: DealOneTokens.textPrimaryOf(context),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 2),
        Text(
          isArabic
              ? 'الحد الأقصى 5 ميجابايت (JPG, PNG, WEBP)'
              : 'Max size 5 MB (JPG, PNG, WEBP)',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 12,
            color: DealOneTokens.textSecondaryOf(context),
          ),
        ),
      ],
    );
  }
}

class _CameraBadge extends StatelessWidget {
  final bool isUploading;

  const _CameraBadge({required this.isUploading});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 34,
      height: 34,
      decoration: BoxDecoration(
        color: DealOneTokens.navy,
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: 2.5),
      ),
      child: Icon(
        isUploading ? Icons.cloud_upload_outlined : Icons.camera_alt_outlined,
        size: 16,
        color: Colors.white,
      ),
    );
  }
}
