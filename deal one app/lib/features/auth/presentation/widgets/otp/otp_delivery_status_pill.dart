import 'package:material_ui/material_ui.dart';

import 'package:market_space/core/design_system/deal_one_design_tokens.dart';
import 'package:market_space/core/theme/app_colors.dart';

/// Compact, honest OTP delivery status indicator pill.
///
/// Distinguishes between queued, sending, sent to provider, delivered,
/// failed, and verified — never claiming delivery confirmation unless
/// confirmed by the backend.
class OtpDeliveryStatusPill extends StatelessWidget {
  final String status;
  final bool isArabic;

  const OtpDeliveryStatusPill({
    super.key,
    required this.status,
    required this.isArabic,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final normalized = status.toLowerCase().trim();

    final String label;
    final IconData icon;
    final Color tint;

    switch (normalized) {
      case 'queued':
        label = isArabic
            ? 'تم تجهيز طلب الإرسال...'
            : 'Preparing verification request...';
        icon = Icons.schedule_rounded;
        tint = DealOneTokens.amber;
        break;
      case 'sending':
        label = isArabic
            ? 'جاري إرسال رمز التحقق...'
            : 'Sending verification code...';
        icon = Icons.send_rounded;
        tint = AppColors.infoOf(context);
        break;
      case 'sent_to_provider':
        label = isArabic
            ? 'تم إرسال الرمز عبر مزود الخدمة'
            : 'Code submitted to delivery provider';
        icon = Icons.mark_chat_read_outlined;
        tint = AppColors.infoOf(context);
        break;
      case 'delivered':
        label = isArabic
            ? 'تم تسليم رمز التحقق'
            : 'Verification code delivered';
        icon = Icons.done_all_rounded;
        tint = AppColors.successOf(context);
        break;
      case 'verified':
        label = isArabic ? 'تم التحقق بنجاح' : 'Verified successfully';
        icon = Icons.verified_rounded;
        tint = AppColors.successOf(context);
        break;
      case 'failed':
        label = isArabic
            ? 'تعذر إرسال الرمز حالياً، حاول مرة أخرى.'
            : 'Unable to send code right now. Please try again.';
        icon = Icons.warning_amber_rounded;
        tint = AppColors.errorOf(context);
        break;
      default:
        return const SizedBox.shrink();
    }

    return Center(
      child: AnimatedContainer(
        key: Key('otp_delivery_status_$normalized'),
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: tint.withValues(alpha: isDark ? 0.16 : 0.10),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: tint.withValues(alpha: isDark ? 0.36 : 0.24),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 15, color: tint),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: isDark ? Colors.white.withValues(alpha: 0.92) : tint,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
