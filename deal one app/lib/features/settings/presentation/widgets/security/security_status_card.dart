import 'package:material_ui/material_ui.dart';
import 'package:market_space/core/design_system/deal_one_design_tokens.dart';
import 'package:market_space/core/theme/app_radii.dart';
import 'package:market_space/core/theme/app_spacing.dart';
import 'package:market_space/features/settings/domain/entities/user_settings_entities.dart';

/// Summarizes account security posture: password status, phone/email verification,
/// and active session count.
class SecurityStatusCard extends StatelessWidget {
  final UserSettingsEntity settings;
  final int? activeSessionsCount;
  final VoidCallback onManageSessionsTap;

  const SecurityStatusCard({
    super.key,
    required this.settings,
    required this.onManageSessionsTap,
    this.activeSessionsCount,
  });

  @override
  Widget build(BuildContext context) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final checksPassed = [
      settings.hasPassword,
      settings.isPhoneVerified,
      settings.isEmailVerified,
    ].where((v) => v).length;

    final statusColor = checksPassed >= 2
        ? DealOneTokens.successGreen
        : DealOneTokens.amber;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: DealOneTokens.cardDecoration(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.12),
                  borderRadius: AppRadii.md,
                ),
                child: Icon(
                  Icons.shield_outlined,
                  color: statusColor,
                  size: 24,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isArabic ? 'حالة أمان الحساب' : 'Account Security Status',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: DealOneTokens.textPrimaryOf(context),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      checksPassed >= 2
                          ? (isArabic
                                ? 'حسابك محمي بشكل جيد'
                                : 'Your account is well protected')
                          : (isArabic
                                ? 'يُنصح بتفعيل كلمة مرور وتأكيد البريد الإلكتروني'
                                : 'Set a password and verify your email for better protection'),
                      style: TextStyle(
                        fontSize: 12.5,
                        color: DealOneTokens.textSecondaryOf(context),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _SecurityPill(
                ok: settings.hasPassword,
                label: settings.hasPassword
                    ? (isArabic ? 'كلمة المرور مفعّلة' : 'Password Set')
                    : (isArabic ? 'بدون كلمة مرور' : 'No Password'),
              ),
              _SecurityPill(
                ok: settings.isPhoneVerified,
                label: settings.isPhoneVerified
                    ? (isArabic ? 'الهاتف موثق' : 'Phone Verified')
                    : (isArabic ? 'الهاتف غير موثق' : 'Phone Unverified'),
              ),
              _SecurityPill(
                ok: settings.isEmailVerified,
                label: settings.isEmailVerified
                    ? (isArabic ? 'البريد موثق' : 'Email Verified')
                    : (isArabic ? 'البريد غير موثق' : 'Email Unverified'),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Divider(height: 1, color: DealOneTokens.dividerOf(context)),
          const SizedBox(height: AppSpacing.sm),
          InkWell(
            onTap: onManageSessionsTap,
            borderRadius: AppRadii.sm,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(
                children: [
                  Icon(
                    Icons.devices_other_rounded,
                    size: 18,
                    color: DealOneTokens.primaryAccentOf(context),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      activeSessionsCount != null
                          ? (isArabic
                                ? 'الجلسات النشطة ($activeSessionsCount)'
                                : 'Active Sessions ($activeSessionsCount)')
                          : (isArabic
                                ? 'عرض الجلسات النشطة'
                                : 'View Active Sessions'),
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: DealOneTokens.primaryAccentOf(context),
                      ),
                    ),
                  ),
                  Icon(
                    Icons.chevron_right_rounded,
                    size: 20,
                    color: DealOneTokens.textSecondaryOf(context),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SecurityPill extends StatelessWidget {
  final bool ok;
  final String label;

  const _SecurityPill({required this.ok, required this.label});

  @override
  Widget build(BuildContext context) {
    final color = ok ? DealOneTokens.successGreen : DealOneTokens.amber;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: AppRadii.full,
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            ok
                ? Icons.check_circle_outline_rounded
                : Icons.info_outline_rounded,
            size: 14,
            color: color,
          ),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
