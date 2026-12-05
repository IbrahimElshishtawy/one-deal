import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:market_space/core/routing/route_names.dart';
import 'package:market_space/features/auth/presentation/l10n/auth_l10n_extension.dart';
import 'package:market_space/features/auth/presentation/providers/auth_providers.dart';
import 'package:market_space/features/auth/presentation/theme/auth_design_tokens.dart';
import 'package:market_space/features/auth/presentation/widgets/bottom_sheets/email_fallback_sheet.dart';
import 'package:market_space/features/auth/presentation/widgets/bottom_sheets/support_contact_sheet.dart';
import 'package:market_space/features/auth/presentation/widgets/bottom_sheets/whatsapp_delivery_failure_sheet.dart';
import 'package:market_space/features/auth/presentation/widgets/common/auth_legal_footer.dart';
import 'package:market_space/features/auth/presentation/widgets/common/auth_logo_header.dart';
import 'package:market_space/features/auth/presentation/widgets/common/auth_scaffold_shell.dart';
import 'package:market_space/features/auth/presentation/widgets/common/auth_social_button.dart';
import 'package:market_space/features/auth/presentation/widgets/dialogs/unavailable_provider_dialog.dart';
import 'package:market_space/features/auth/presentation/widgets/sign_up/sign_up_form_card.dart';

/// Deal One Sign Up page matching `Sign-Up.png`.
class SignUpPage extends ConsumerStatefulWidget {
  final String? redirectTo;

  const SignUpPage({super.key, this.redirectTo});

  @override
  ConsumerState<SignUpPage> createState() => _SignUpPageState();
}

class _SignUpPageState extends ConsumerState<SignUpPage> {
  final TextEditingController _fullNameController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();

  @override
  void dispose() {
    _fullNameController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _handleSubmit() async {
    FocusScope.of(context).unfocus();
    final notifier = ref.read(signUpControllerProvider.notifier);
    final pending = await notifier.submit(redirectTo: widget.redirectTo);
    if (!mounted) return;
    if (pending != null) {
      notifier.consumePendingContext();
      context.push(RouteNames.otpVerification, extra: pending);
      return;
    }

    final state = ref.read(signUpControllerProvider);
    if (state.hasDeliveryFailure) {
      final l10n = context.authL10n;
      final localizedReason = state.errorKind != null
          ? AuthLocalizedMessages.authError(
              l10n,
              state.errorKind!,
              fallback: state.submitError,
            )
          : state.submitError;
      _showDeliveryFailureSheet(
        displayPhone: state.deliveryFailurePhone!,
        failureReason: localizedReason,
      );
      notifier.clearDeliveryFailure();
    }
  }

  void _showDeliveryFailureSheet({
    required String displayPhone,
    String? failureReason,
  }) {
    WhatsAppDeliveryFailureSheet.show(
      context,
      displayPhone: displayPhone,
      subtitle: failureReason,
      onEditPhone: () {},
      onSendViaSms: _handleSubmit,
      onTryEmail: () => EmailFallbackSheet.show(context),
      onContactSupport: () => SupportContactSheet.show(context),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.authL10n;
    final state = ref.watch(signUpControllerProvider);
    final controller = ref.read(signUpControllerProvider.notifier);

    final localizedNameError = AuthLocalizedMessages.fullNameError(
      l10n,
      state.fullNameErrorCode,
      fallback: state.fullNameError,
    );
    final localizedPhoneError = AuthLocalizedMessages.phoneError(
      l10n,
      state.phoneErrorCode,
      fallback: state.phoneError,
    );
    final localizedSubmitError = state.errorKind != null
        ? AuthLocalizedMessages.authError(
            l10n,
            state.errorKind!,
            fallback: state.submitError,
          )
        : state.submitError;

    return AuthScaffoldShell(
      footer: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Wrap(
            alignment: WrapAlignment.center,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                l10n.signUpAlreadyHaveAccount,
                style: TextStyle(
                  fontSize: 13.5,
                  color: AuthDesignTokens.mutedOf(context),
                ),
              ),
              GestureDetector(
                key: const Key('signup_to_login_button'),
                onTap: () => context.go(
                  widget.redirectTo != null
                      ? '${RouteNames.login}?redirect=${Uri.encodeComponent(widget.redirectTo!)}'
                      : RouteNames.login,
                ),
                child: Text(
                  l10n.signUpGoToLogin,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                    color: AuthDesignTokens.headingOf(context),
                    decoration: TextDecoration.underline,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AuthDesignTokens.spaceMd),
          AuthLegalFooter(
            onTermsTap: () => context.push(RouteNames.terms),
            onPrivacyTap: () => context.push(RouteNames.privacy),
          ),
          const SizedBox(height: AuthDesignTokens.spaceSm),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AuthTopBar(
            onBack: context.canPop() ? () => context.pop() : null,
            trailing: TextButton(
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(
                  horizontal: AuthDesignTokens.spaceSm,
                ),
                minimumSize: const Size(0, 36),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              onPressed: () => context.go(RouteNames.root),
              child: Text(
                l10n.authBrowseAsGuest,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AuthDesignTokens.mutedOf(context),
                ),
              ),
            ),
          ),
          const SizedBox(height: AuthDesignTokens.spaceMd),
          AuthLogoHeader(
            title: l10n.signUpTitle,
            subtitle: l10n.signUpSubtitle,
          ),
          const SizedBox(height: AuthDesignTokens.headerToFormGap),
          SignUpFormCard(
            fullNameController: _fullNameController,
            phoneController: _phoneController,
            emailController: _emailController,
            fullNameError: localizedNameError,
            phoneError: localizedPhoneError,
            emailError: state.emailError,
            submitError: localizedSubmitError,
            isSubmitting: state.isSubmitting,
            onFullNameChanged: controller.updateFullName,
            onPhoneChanged: controller.updatePhone,
            onEmailChanged: controller.updateEmail,
            onSubmit: _handleSubmit,
          ),
          const SizedBox(height: AuthDesignTokens.sectionGap),
          AuthSocialSection(
            onProviderSelected: (provider) {
              UnavailableProviderDialog.show(context, provider: provider);
            },
          ),
        ],
      ),
    );
  }
}
