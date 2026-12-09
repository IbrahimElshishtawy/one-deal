import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:market_space/core/routing/route_names.dart';
import 'package:market_space/features/auth/presentation/l10n/auth_l10n_extension.dart';
import 'package:market_space/features/auth/presentation/theme/auth_design_tokens.dart';
import 'package:market_space/features/auth/presentation/widgets/common/auth_primary_button.dart';
import 'package:market_space/features/auth/presentation/widgets/common/auth_scaffold_shell.dart';
import 'package:market_space/shared/widgets/animated_status_badge.dart';

enum BlockedAccountStatus {
  suspended,
  banned,
}

class AccountBlockedArgs {
  final BlockedAccountStatus status;
  final String? reason;
  final String? suspendedUntilIso;
  final String? supportEmail;
  final String? supportPhone;
  final String? supportUrl;

  const AccountBlockedArgs({
    required this.status,
    this.reason,
    this.suspendedUntilIso,
    this.supportEmail,
    this.supportPhone,
    this.supportUrl,
  });
}

/// Dedicated blocked / suspended / permanently banned account screen.
/// Displays an animated X symbol instead of the app logo, authorized block reason,
/// status details, and support actions — never permits entering authenticated routes.
class AccountBlockedPage extends StatelessWidget {
  final AccountBlockedArgs args;

  const AccountBlockedPage({
    super.key,
    required this.args,
  });

  Future<void> _contactSupport(BuildContext context) async {
    final email = args.supportEmail?.trim();
    final url = args.supportUrl?.trim();
    if (email != null && email.isNotEmpty) {
      final uri = Uri(
        scheme: 'mailto',
        path: email,
        queryParameters: {'subject': 'Deal One Account Support'},
      );
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri);
        return;
      }
    }
    if (url != null && url.isNotEmpty) {
      final uri = Uri.tryParse(url);
      if (uri != null && await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
        return;
      }
    }
    if (context.mounted) {
      context.push(RouteNames.helpCenter);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isRtl = context.isRtl;
    final isBanned = args.status == BlockedAccountStatus.banned;
    final errorRed = const Color(0xFFDC2626);

    final statusBadgeLabel = isBanned
        ? (isRtl ? 'حساب محظور نهائياً' : 'Account Permanently Banned')
        : (isRtl ? 'حساب معلّق مؤقتاً' : 'Account Temporarily Suspended');

    final headline = isBanned
        ? (isRtl ? 'تعذر الدخول — الحساب محظور' : 'Access Denied — Account Banned')
        : (isRtl ? 'حسابك معلّق حالياً' : 'Your Account Is Suspended');

    final fallbackSubtitle = isBanned
        ? (isRtl
            ? 'تم إيقاف هذا الحساب بشكل دائم لعدم الامتثال لسياسات ديل ون. يمكنك التواصل مع فريق الدعم للمراجعة.'
            : 'This account has been permanently banned due to a Deal One policy violation. Contact support for assistance.')
        : (isRtl
            ? 'تم تعليق هذا الحساب مؤقتاً من قبل الإدارة. يرجى مراجعة السبب أدناه أو التواصل مع الدعم الفني.'
            : 'This account is currently suspended by administration. Please review the details below or contact support.');

    final displayReason = (args.reason != null && args.reason!.trim().isNotEmpty)
        ? args.reason!.trim()
        : fallbackSubtitle;

    return AuthScaffoldShell(
      centerVertically: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: AnimatedStatusBadge.blocked(
              key: const Key('account_blocked_x_animation'),
              size: 148,
              color: errorRed,
            ),
          ),
          const SizedBox(height: AuthDesignTokens.spaceBase),
          Center(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              decoration: BoxDecoration(
                color: errorRed.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: errorRed.withValues(alpha: 0.35)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.gpp_bad_rounded, size: 16, color: errorRed),
                  const SizedBox(width: 6),
                  Text(
                    statusBadgeLabel,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: errorRed,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AuthDesignTokens.spaceMd),
          Text(
            headline,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 23,
              fontWeight: FontWeight.w800,
              color: AuthDesignTokens.headingOf(context),
            ),
          ),
          const SizedBox(height: AuthDesignTokens.spaceMd),
          Container(
            padding: const EdgeInsets.all(AuthDesignTokens.spaceBase),
            decoration: BoxDecoration(
              color: AuthDesignTokens.surfaceOf(context),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: errorRed.withValues(alpha: 0.25)),
              boxShadow: AuthDesignTokens.cardShadowOf(context),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isRtl ? 'سبب الإجراء' : 'Reason',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: errorRed,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  displayReason,
                  style: TextStyle(
                    fontSize: 13.5,
                    height: 1.55,
                    color: AuthDesignTokens.headingOf(context),
                  ),
                ),
                if (!isBanned &&
                    args.suspendedUntilIso != null &&
                    args.suspendedUntilIso!.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Divider(color: AuthDesignTokens.dividerOf(context)),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Icon(
                        Icons.schedule_rounded,
                        size: 16,
                        color: AuthDesignTokens.mutedOf(context),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          isRtl
                              ? 'ينتهي التعليق في: ${args.suspendedUntilIso}'
                              : 'Suspension ends: ${args.suspendedUntilIso}',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: AuthDesignTokens.mutedOf(context),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: AuthDesignTokens.spaceLg),
          AuthPrimaryButton(
            key: const Key('account_blocked_support_button'),
            label: isRtl ? 'تواصل مع الدعم الفني' : 'Contact Support',
            leadingIcon: Icons.support_agent_rounded,
            onPressed: () => _contactSupport(context),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            key: const Key('account_blocked_back_to_login_button'),
            onPressed: () => context.go(RouteNames.login),
            icon: const Icon(Icons.arrow_back_rounded, size: 18),
            label: Text(
              isRtl ? 'العودة إلى تسجيل الدخول' : 'Back to Login',
            ),
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
