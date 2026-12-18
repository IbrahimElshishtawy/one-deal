import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:market_space/core/providers/core_providers.dart';
import 'package:market_space/core/routing/route_guards.dart';
import 'package:market_space/core/routing/route_names.dart';
import 'package:market_space/core/theme/app_colors.dart';
import 'package:market_space/core/theme/app_radii.dart';
import 'package:market_space/core/theme/app_spacing.dart';

/// Centralized client-side authentication guard for all user actions that
/// require an authenticated account (favorites, cart, checkout, purchase
/// requests, RFQ, chat/contact, bookings, inspections, reports, and account
/// management).
///
/// Server-side NestJS guards (`JwtAuthGuard` / `SellerAuthorizationGuard`)
/// remain the security source of truth; this guard provides a consistent,
/// non-disruptive Guest Mode experience that preserves the user's current
/// browsing context and returns them safely after login.
class AuthActionGuard {
  AuthActionGuard._();

  static const String defaultMessageAr = 'سجّل دخولك للاستفادة من هذه الخدمة';
  static const String defaultMessageEn = 'Sign in to use this feature';

  /// Returns `true` if the user is authenticated and may proceed.
  ///
  /// When browsing as a guest, presents a Deal One styled bottom sheet with
  /// clear Login and Sign Up actions (carrying a safe `?redirect=...` target)
  /// and returns `false` so the caller aborts the protected operation.
  static bool requireAuth(
    BuildContext context,
    WidgetRef ref, {
    String? messageAr,
    String? messageEn,
    String? returnTo,
  }) {
    if (ref.read(sessionProvider).isAuthenticated) {
      return true;
    }
    showGuestAuthSheet(
      context,
      messageAr: messageAr,
      messageEn: messageEn,
      returnTo: returnTo,
    );
    return false;
  }

  /// Resolves a safe in-app redirect target for post-login return.
  static String resolveReturnTarget(BuildContext context, {String? returnTo}) {
    if (SessionRouteGuard.isSafeRedirectTarget(returnTo)) {
      return returnTo!.trim();
    }
    try {
      final current = GoRouterState.of(context).uri.toString();
      if (SessionRouteGuard.isSafeRedirectTarget(current)) {
        return current;
      }
    } catch (_) {
      // Fallback when invoked outside a GoRouterState scope.
    }
    return RouteNames.root;
  }

  /// Displays the guest authentication prompt sheet without navigating away
  /// from the current screen unless the user chooses Login or Sign Up.
  static Future<void> showGuestAuthSheet(
    BuildContext context, {
    String? messageAr,
    String? messageEn,
    String? returnTo,
  }) {
    final target = resolveReturnTarget(context, returnTo: returnTo);
    final encodedTarget = Uri.encodeComponent(target);
    final router = GoRouter.maybeOf(context);

    return showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => _GuestAuthPromptSheet(
        messageAr: messageAr ?? defaultMessageAr,
        messageEn: messageEn ?? defaultMessageEn,
        onLogin: () {
          Navigator.of(sheetContext).pop();
          router?.push('${RouteNames.login}?redirect=$encodedTarget');
        },
        onSignUp: () {
          Navigator.of(sheetContext).pop();
          router?.push('${RouteNames.signUp}?redirect=$encodedTarget');
        },
        onDismiss: () => Navigator.of(sheetContext).pop(),
      ),
    );
  }
}

class _GuestAuthPromptSheet extends StatelessWidget {
  final String messageAr;
  final String messageEn;
  final VoidCallback onLogin;
  final VoidCallback onSignUp;
  final VoidCallback onDismiss;

  const _GuestAuthPromptSheet({
    required this.messageAr,
    required this.messageEn,
    required this.onLogin,
    required this.onSignUp,
    required this.onDismiss,
  });

  @override
  Widget build(BuildContext context) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final isDark = AppColors.isDark(context);
    final surface = isDark ? AppColors.darkSurface : Colors.white;
    final border = isDark ? AppColors.darkBorder : AppColors.border;
    final textPrimary = AppColors.textPrimaryOf(context);
    final textSecondary = AppColors.textSecondaryOf(context);
    final accent = AppColors.accent;

    return SafeArea(
      top: false,
      child: Container(
        key: const Key('guest_auth_prompt_sheet'),
        margin: const EdgeInsets.fromLTRB(
          AppSpacing.md,
          0,
          AppSpacing.md,
          AppSpacing.md,
        ),
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.sm,
          AppSpacing.lg,
          AppSpacing.lg,
        ),
        decoration: BoxDecoration(
          color: surface,
          borderRadius: AppRadii.xl,
          border: Border.all(color: border),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: isDark ? 0.45 : 0.14),
              blurRadius: 24,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: AppSpacing.md),
                decoration: BoxDecoration(
                  color: textSecondary.withValues(alpha: 0.3),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            Center(
              child: Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.14),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.lock_outline_rounded,
                  color: accent,
                  size: 28,
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              isArabic ? messageAr : messageEn,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: textPrimary,
                height: 1.35,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              isArabic
                  ? 'قم بتسجيل الدخول أو إنشاء حساب جديد للمتابعة والعودة لنفس الصفحة.'
                  : 'Sign in or create an account to continue and return right where you left off.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13.5,
                color: textSecondary,
                height: 1.45,
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            FilledButton.icon(
              key: const Key('guest_auth_prompt_login_button'),
              onPressed: onLogin,
              icon: const Icon(Icons.login_rounded, size: 19),
              style: FilledButton.styleFrom(
                backgroundColor: accent,
                foregroundColor: Colors.white,
                minimumSize: const Size.fromHeight(48),
                shape: RoundedRectangleBorder(borderRadius: AppRadii.md),
              ),
              label: Text(
                isArabic ? 'تسجيل الدخول' : 'Sign In',
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            OutlinedButton.icon(
              key: const Key('guest_auth_prompt_signup_button'),
              onPressed: onSignUp,
              icon: const Icon(Icons.person_add_alt_1_rounded, size: 19),
              style: OutlinedButton.styleFrom(
                foregroundColor: textPrimary,
                side: BorderSide(color: border),
                minimumSize: const Size.fromHeight(48),
                shape: RoundedRectangleBorder(borderRadius: AppRadii.md),
              ),
              label: Text(
                isArabic ? 'إنشاء حساب جديد' : 'Create Account',
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            TextButton(
              key: const Key('guest_auth_prompt_dismiss_button'),
              onPressed: onDismiss,
              child: Text(
                isArabic ? 'متابعة التصفح كزائر' : 'Continue browsing as guest',
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  color: textSecondary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
