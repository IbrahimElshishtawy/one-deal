import 'package:material_ui/material_ui.dart';

import 'package:market_space/features/auth/presentation/theme/auth_design_tokens.dart';
import 'package:market_space/features/auth/presentation/widgets/common/auth_state_widgets.dart';

/// Reusable password input with visibility toggle and balanced design tokens.
/// Never logs or exposes the password value.
class AuthPasswordField extends StatefulWidget {
  final TextEditingController controller;
  final String label;
  final String? hintText;
  final String? errorText;
  final bool enabled;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final TextInputAction textInputAction;

  const AuthPasswordField({
    super.key,
    required this.controller,
    required this.label,
    this.hintText,
    this.errorText,
    this.enabled = true,
    this.onChanged,
    this.onSubmitted,
    this.textInputAction = TextInputAction.done,
  });

  @override
  State<AuthPasswordField> createState() => _AuthPasswordFieldState();
}

class _AuthPasswordFieldState extends State<AuthPasswordField> {
  bool _obscure = true;

  @override
  Widget build(BuildContext context) {
    final hasError = widget.errorText != null && widget.errorText!.isNotEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          widget.label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: AuthDesignTokens.headingOf(context),
          ),
        ),
        const SizedBox(height: 6),
        SizedBox(
          height: AuthDesignTokens.inputHeight,
          child: TextField(
            controller: widget.controller,
            enabled: widget.enabled,
            obscureText: _obscure,
            enableSuggestions: false,
            autocorrect: false,
            textInputAction: widget.textInputAction,
            onChanged: widget.onChanged,
            onSubmitted: widget.onSubmitted,
            style: TextStyle(
              fontSize: 14.5,
              color: AuthDesignTokens.headingOf(context),
            ),
            decoration: InputDecoration(
              hintText: widget.hintText,
              hintStyle: TextStyle(
                fontSize: 13.5,
                color: AuthDesignTokens.mutedOf(context),
              ),
              filled: true,
              fillColor: AuthDesignTokens.inputFillOf(context),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 12,
              ),
              suffixIcon: IconButton(
                onPressed: widget.enabled
                    ? () => setState(() => _obscure = !_obscure)
                    : null,
                icon: Icon(
                  _obscure
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                  size: 20,
                  color: AuthDesignTokens.mutedOf(context),
                ),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(AuthDesignTokens.inputRadius),
                borderSide: BorderSide(
                  color: hasError
                      ? AuthDesignTokens.errorRed
                      : AuthDesignTokens.borderOf(context),
                ),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(AuthDesignTokens.inputRadius),
                borderSide: BorderSide(
                  color: hasError
                      ? AuthDesignTokens.errorRed
                      : AuthDesignTokens.focusBorderOf(context),
                  width: 1.4,
                ),
              ),
            ),
          ),
        ),
        if (hasError) AuthValidationMessage(message: widget.errorText!),
      ],
    );
  }
}
