import 'package:material_ui/material_ui.dart';
import 'package:market_space/core/design_system/deal_one_design_tokens.dart';
import 'package:market_space/core/theme/app_radii.dart';
import 'package:market_space/core/theme/app_spacing.dart';
import 'package:market_space/features/accounts/domain/entities/user_profile_entity.dart';
import 'package:market_space/features/settings/presentation/widgets/verification_status_badge.dart';

/// Displays protected, read-only verification and seller status information
/// on the Personal Information screen. Users cannot directly mutate these fields.
class AccountVerificationSummaryCard extends StatelessWidget {
  final UserProfileEntity profile;
  final bool isSendingEmailVerification;
  final VoidCallback? onVerifyEmailTap;

  const AccountVerificationSummaryCard({
    super.key,
    required this.profile,
    this.isSendingEmailVerification = false,
    this.onVerifyEmailTap,
  });

  @override
  Widget build(BuildContext context) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final hasEmail = profile.email != null && profile.email!.trim().isNotEmpty;
    final sellerStatusLabel = _sellerStatusLabel(
      profile.sellerStatus,
      isArabic,
    );

    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: DealOneTokens.cardDecoration(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.verified_user_outlined,
                size: 18,
                color: DealOneTokens.primaryAccentOf(context),
              ),
              const SizedBox(width: 8),
              Text(
                isArabic
                    ? 'حالة الحساب والتوثيق'
                    : 'Account & Verification Status',
                style: TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w800,
                  color: DealOneTokens.textPrimaryOf(context),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          _StatusRow(
            label: isArabic ? 'رقم الهاتف' : 'Phone Number',
            value: profile.phone.isNotEmpty ? profile.phone : '—',
            badge: VerificationStatusBadge(isVerified: profile.isPhoneVerified),
          ),
          Divider(height: 20, color: DealOneTokens.dividerOf(context)),
          _StatusRow(
            label: isArabic ? 'البريد الإلكتروني' : 'Email Address',
            value: hasEmail
                ? profile.email!
                : (isArabic ? 'غير مرتبط بعد' : 'Not linked'),
            badge: hasEmail
                ? VerificationStatusBadge(isVerified: profile.isEmailVerified)
                : null,
          ),
          if (hasEmail && !profile.isEmailVerified && onVerifyEmailTap != null)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Align(
                alignment: AlignmentDirectional.centerEnd,
                child: TextButton.icon(
                  onPressed: isSendingEmailVerification
                      ? null
                      : onVerifyEmailTap,
                  icon: isSendingEmailVerification
                      ? const SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.mark_email_read_outlined, size: 16),
                  label: Text(
                    isArabic
                        ? 'إرسال رابط تأكيد البريد'
                        : 'Send Verification Link',
                  ),
                ),
              ),
            ),
          Divider(height: 20, color: DealOneTokens.dividerOf(context)),
          _StatusRow(
            label: isArabic ? 'حالة البائع' : 'Seller Status',
            value: sellerStatusLabel,
            badge: VerificationStatusBadge(
              isVerified: profile.sellerStatus.toUpperCase() == 'APPROVED',
              customLabel: sellerStatusLabel,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Container(
            padding: const EdgeInsets.all(AppSpacing.sm),
            decoration: BoxDecoration(
              color: DealOneTokens.softTileBgOf(context),
              borderRadius: AppRadii.sm,
            ),
            child: Row(
              children: [
                Icon(
                  Icons.lock_outline_rounded,
                  size: 14,
                  color: DealOneTokens.textSecondaryOf(context),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    isArabic
                        ? 'حالة التوثيق وبيانات البائع محمية ولا يمكن تعديلها يدوياً.'
                        : 'Verification and seller statuses are protected and managed through official verification.',
                    style: TextStyle(
                      fontSize: 11.5,
                      color: DealOneTokens.textSecondaryOf(context),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _sellerStatusLabel(String status, bool isArabic) {
    return switch (status.toUpperCase()) {
      'APPROVED' => isArabic ? 'بائع موثق' : 'Verified Seller',
      'PENDING' || 'IN_REVIEW' => isArabic ? 'قيد المراجعة' : 'Under Review',
      'SUSPENDED' => isArabic ? 'موقوف مؤقتاً' : 'Suspended',
      'REJECTED' => isArabic ? 'مرفوض' : 'Rejected',
      _ => isArabic ? 'مشتري (غير موثق كبائع)' : 'Buyer Account',
    };
  }
}

class _StatusRow extends StatelessWidget {
  final String label;
  final String value;
  final Widget? badge;

  const _StatusRow({required this.label, required this.value, this.badge});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  color: DealOneTokens.textSecondaryOf(context),
                ),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  color: DealOneTokens.textPrimaryOf(context),
                ),
              ),
            ],
          ),
        ),
        if (badge != null) ...[const SizedBox(width: 8), badge!],
      ],
    );
  }
}
