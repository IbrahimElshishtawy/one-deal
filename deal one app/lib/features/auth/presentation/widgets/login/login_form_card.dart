import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import 'package:market_space/features/auth/presentation/l10n/auth_l10n_extension.dart';
import 'package:market_space/features/auth/presentation/theme/auth_design_tokens.dart';
import 'package:market_space/features/auth/presentation/widgets/common/auth_brand_icons.dart';
import 'package:market_space/features/auth/presentation/widgets/common/auth_country_prefix.dart';
import 'package:market_space/features/auth/presentation/widgets/common/auth_error_banner.dart';
import 'package:market_space/features/auth/presentation/widgets/common/auth_primary_button.dart';
import 'package:market_space/features/auth/presentation/widgets/common/auth_text_field.dart';

/// Modular Login form matching `Log-in.png` with Egyptian mobile validation,
/// WhatsApp icon, default `+20` prefix indicator, and dark navy CTA.
class LoginFormCard extends StatelessWidget {
  final TextEditingController phoneController;
  final String? phoneError;
  final String? submitError;
  final bool isSubmitting;
  final ValueChanged<String> onPhoneChanged;
  final VoidCallback onSubmit;

  const LoginFormCard({
    super.key,
    required this.phoneController,
    this.phoneError,
    this.submitError,
    required this.isSubmitting,
    required this.onPhoneChanged,
    required this.onSubmit,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.authL10n;

    return Container(
      padding: const EdgeInsets.all(AuthDesignTokens.spaceLg),
      decoration: BoxDecoration(
        color: AuthDesignTokens.surfaceOf(context).withValues(
          alpha: AuthDesignTokens.isDark(context) ? 0.55 : 1.0,
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AuthDesignTokens.borderOf(context)),
        boxShadow: AuthDesignTokens.cardShadowOf(context),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (submitError != null && submitError!.isNotEmpty) ...[
            AuthErrorBanner(message: submitError!),
            const SizedBox(height: AuthDesignTokens.spaceBase),
          ],
          AuthTextField(
            key: const Key('login_phone_field'),
            label: context.isRtl ? 'رقم الواتساب' : 'WhatsApp number',
            hintText: l10n.signUpPhoneHint,
            controller: phoneController,
            errorText: phoneError,
            rowDirection: TextDirection.ltr,
            prefixBadge: const AuthCountryPrefixBadge(compact: true),
            trailingWidget: WhatsAppGlyphIcon(
              size: 20,
              color: phoneError != null
                  ? AuthDesignTokens.errorRed
                  : AuthDesignTokens.mutedOf(context),
            ),
            keyboardType: TextInputType.phone,
            textInputAction: TextInputAction.done,
            textDirection: TextDirection.ltr,
            textAlign: TextAlign.left,
            autofillHints: const [AutofillHints.telephoneNumber],
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'[0-9٠-٩+\s\-]')),
              LengthLimitingTextInputFormatter(16),
            ],
            enabled: !isSubmitting,
            onChanged: onPhoneChanged,
            onSubmitted: (_) => onSubmit(),
          ),
          const SizedBox(height: AuthDesignTokens.spaceBase),
          AuthPrimaryButton(
            key: const Key('login_submit_button'),
            label: l10n.loginSubmitButton,
            isLoading: isSubmitting,
            onPressed: onSubmit,
          ),
        ],
      ),
    );
  }
}
