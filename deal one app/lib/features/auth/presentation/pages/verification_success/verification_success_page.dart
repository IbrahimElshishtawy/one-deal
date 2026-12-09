import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:market_space/core/providers/core_providers.dart';
import 'package:market_space/core/routing/route_guards.dart';
import 'package:market_space/core/routing/route_names.dart';
import 'package:market_space/features/auth/domain/entities/auth_session.dart';
import 'package:market_space/features/auth/presentation/l10n/auth_l10n_extension.dart';
import 'package:market_space/features/auth/presentation/providers/auth_providers.dart';
import 'package:market_space/features/auth/presentation/theme/auth_design_tokens.dart';
import 'package:market_space/features/auth/presentation/widgets/common/auth_primary_button.dart';
import 'package:market_space/features/auth/presentation/widgets/common/auth_scaffold_shell.dart';
import 'package:market_space/shared/widgets/animated_status_badge.dart';

/// Navigation payload for [VerificationSuccessPage].
class VerificationSuccessArgs {
  final AuthSession session;
  final String? redirectTo;

  const VerificationSuccessArgs({required this.session, this.redirectTo});
}

/// Deal One Verification Success screen matching `Success State Screen.png`.
class VerificationSuccessPage extends ConsumerStatefulWidget {
  final AuthSession? session;
  final String? redirectTo;

  const VerificationSuccessPage({super.key, this.session, this.redirectTo});

  @override
  ConsumerState<VerificationSuccessPage> createState() =>
      _VerificationSuccessPageState();
}

class _VerificationSuccessPageState
    extends ConsumerState<VerificationSuccessPage> {
  bool _navigated = false;
  Timer? _autoNavTimer;

  @override
  void initState() {
    super.initState();
    _autoNavTimer = Timer(const Duration(milliseconds: 2200), () {
      if (!mounted || _navigated) return;
      final sessionState = ref.read(sessionProvider);
      final target = sessionState.isAuthenticated
          ? (SessionRouteGuard.isSafeRedirectTarget(widget.redirectTo)
              ? widget.redirectTo!.trim()
              : RouteNames.root)
          : RouteNames.login;
      _handleContinue(target);
    });
  }

  @override
  void dispose() {
    _autoNavTimer?.cancel();
    super.dispose();
  }

  void _handleContinue(String targetRoute) {
    if (_navigated) return;
    _autoNavTimer?.cancel();
    _navigated = true;
    context.go(targetRoute);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.authL10n;
    final activeUser =
        widget.session?.user ?? ref.watch(authControllerProvider).valueOrNull;
    final hasCustomName =
        activeUser != null &&
        activeUser.fullName.trim().isNotEmpty &&
        !activeUser.fullName.trim().startsWith('مستخدم ');

    final targetRoute =
        SessionRouteGuard.isSafeRedirectTarget(widget.redirectTo)
        ? widget.redirectTo!.trim()
        : RouteNames.root;

    final isRtl = context.isRtl;

    return AuthScaffoldShell(
      centerVertically: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: AnimatedStatusBadge.success(
              key: const Key('verification_success_animated_checkmark'),
              size: 148,
              color: AuthDesignTokens.successGreen,
            ),
          ),
          const SizedBox(height: AuthDesignTokens.spaceBase),
          Center(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              decoration: BoxDecoration(
                color: AuthDesignTokens.successTintOf(context),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: AuthDesignTokens.successGreen.withValues(alpha: 0.35),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.verified_rounded,
                    size: 16,
                    color: AuthDesignTokens.successTextOf(context),
                  ),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      isRtl
                          ? 'حساب موثّق • جاهز للاستخدام'
                          : 'Verified account • Ready to use',
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: AuthDesignTokens.successTextOf(context),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AuthDesignTokens.spaceMd),
          Text(
            l10n.successTitle,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w800,
              color: AuthDesignTokens.headingOf(context),
            ),
          ),
          const SizedBox(height: AuthDesignTokens.spaceSm),
          Text(
            hasCustomName
                ? l10n.successSubtitleWithName(activeUser.fullName)
                : l10n.successSubtitleDefault,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13.5,
              color: AuthDesignTokens.mutedOf(context),
              height: 1.6,
            ),
          ),
          const SizedBox(height: AuthDesignTokens.spaceLg),
          _AccountReadinessCard(
            isRtl: isRtl,
            userPhone: activeUser?.phone,
          ),
          const SizedBox(height: AuthDesignTokens.spaceLg),
          AuthPrimaryButton(
            key: const Key('verification_success_continue_button'),
            label: l10n.successContinueButton,
            leadingIcon: Icons.arrow_forward_rounded,
            onPressed: () => _handleContinue(targetRoute),
          ),
        ],
      ),
    );
  }
}

class _AccountReadinessCard extends StatelessWidget {
  final bool isRtl;
  final String? userPhone;

  const _AccountReadinessCard({
    required this.isRtl,
    this.userPhone,
  });

  @override
  Widget build(BuildContext context) {
    final items = [
      (
        icon: Icons.home_work_outlined,
        text: isRtl
            ? 'استكشف العقارات والسيارات وأحدث الصفقات'
            : 'Explore properties, cars, and top deals',
      ),
      (
        icon: Icons.chat_bubble_outline_rounded,
        text: isRtl
            ? 'تواصل مباشر وسريع مع البائعين الموثوقين'
            : 'Direct, fast chat with verified sellers',
      ),
      (
        icon: Icons.add_business_outlined,
        text: isRtl
            ? 'انشر إعلاناتك وتابع طلبات الشراء بسهولة'
            : 'Publish listings and manage requests easily',
      ),
    ];

    return Container(
      padding: const EdgeInsets.all(AuthDesignTokens.spaceBase),
      decoration: BoxDecoration(
        color: AuthDesignTokens.surfaceOf(context).withValues(
          alpha: AuthDesignTokens.isDark(context) ? 0.6 : 1.0,
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AuthDesignTokens.borderOf(context)),
        boxShadow: AuthDesignTokens.cardShadowOf(context),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (userPhone != null && userPhone!.trim().isNotEmpty) ...[
            Row(
              children: [
                Icon(
                  Icons.phone_android_rounded,
                  size: 16,
                  color: AuthDesignTokens.linkOf(context),
                ),
                const SizedBox(width: 8),
                Text(
                  isRtl ? 'الرقم المفعّل:' : 'Verified number:',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: AuthDesignTokens.mutedOf(context),
                  ),
                ),
                const SizedBox(width: 6),
                Directionality(
                  textDirection: TextDirection.ltr,
                  child: Text(
                    userPhone!,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: AuthDesignTokens.headingOf(context),
                    ),
                  ),
                ),
              ],
            ),
            Divider(
              height: AuthDesignTokens.spaceLg,
              color: AuthDesignTokens.dividerOf(context),
            ),
          ],
          for (var i = 0; i < items.length; i++) ...[
            Row(
              children: [
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: AuthDesignTokens.infoTintOf(context),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    items[i].icon,
                    size: 17,
                    color: AuthDesignTokens.linkOf(context),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    items[i].text,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: AuthDesignTokens.bodyOf(context),
                      height: 1.4,
                    ),
                  ),
                ),
              ],
            ),
            if (i < items.length - 1)
              const SizedBox(height: AuthDesignTokens.spaceMd),
          ],
        ],
      ),
    );
  }
}
