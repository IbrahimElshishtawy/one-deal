import 'package:material_ui/material_ui.dart';
import 'package:market_space/core/design_system/deal_one_design_tokens.dart';
import 'package:market_space/core/theme/app_radii.dart';

/// Reusable password input field with built-in visibility toggle.
class PasswordInputField extends StatefulWidget {
  final TextEditingController controller;
  final String label;
  final String? hint;
  final String? Function(String?)? validator;
  final ValueChanged<String>? onChanged;
  final TextInputAction textInputAction;
  final bool enabled;

  const PasswordInputField({
    super.key,
    required this.controller,
    required this.label,
    this.hint,
    this.validator,
    this.onChanged,
    this.textInputAction = TextInputAction.next,
    this.enabled = true,
  });

  @override
  State<PasswordInputField> createState() => _PasswordInputFieldState();
}

class _PasswordInputFieldState extends State<PasswordInputField> {
  bool _obscure = true;

  @override
  Widget build(BuildContext context) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    return TextFormField(
      controller: widget.controller,
      obscureText: _obscure,
      enabled: widget.enabled,
      textInputAction: widget.textInputAction,
      validator: widget.validator,
      onChanged: widget.onChanged,
      style: TextStyle(
        fontSize: 14.5,
        color: DealOneTokens.textPrimaryOf(context),
      ),
      decoration: InputDecoration(
        labelText: widget.label,
        hintText: widget.hint,
        filled: true,
        fillColor: DealOneTokens.inputFillOf(context),
        border: OutlineInputBorder(
          borderRadius: AppRadii.md,
          borderSide: BorderSide(color: DealOneTokens.cardBorderOf(context)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: AppRadii.md,
          borderSide: BorderSide(color: DealOneTokens.cardBorderOf(context)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: AppRadii.md,
          borderSide: BorderSide(
            color: DealOneTokens.primaryAccentOf(context),
            width: 1.5,
          ),
        ),
        prefixIcon: Icon(
          Icons.lock_outline_rounded,
          size: 20,
          color: DealOneTokens.textSecondaryOf(context),
        ),
        suffixIcon: IconButton(
          tooltip: _obscure
              ? (isArabic ? 'إظهار كلمة المرور' : 'Show password')
              : (isArabic ? 'إخفاء كلمة المرور' : 'Hide password'),
          icon: Icon(
            _obscure
                ? Icons.visibility_outlined
                : Icons.visibility_off_outlined,
            size: 20,
            color: DealOneTokens.textSecondaryOf(context),
          ),
          onPressed: () => setState(() => _obscure = !_obscure),
        ),
      ),
    );
  }
}
