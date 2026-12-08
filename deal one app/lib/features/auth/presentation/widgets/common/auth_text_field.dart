import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import 'package:market_space/features/auth/presentation/theme/auth_design_tokens.dart';

/// Auth text input matching the floating rounded cards in the Deal One
/// design screens, with neutral black focus state (light/dark aware) and soft
/// red error feedback.
class AuthTextField extends StatefulWidget {
  final String? label;
  final String hintText;
  final TextEditingController? controller;
  final FocusNode? focusNode;
  final String? errorText;
  final Widget? leadingWidget;
  final IconData? leadingIcon;
  final Widget? prefixBadge;
  final Widget? trailingWidget;
  final TextInputType keyboardType;
  final TextInputAction textInputAction;
  final TextDirection? textDirection;
  final TextDirection? rowDirection;
  final TextAlign textAlign;
  final List<TextInputFormatter>? inputFormatters;
  final Iterable<String>? autofillHints;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final bool enabled;

  const AuthTextField({
    super.key,
    this.label,
    required this.hintText,
    this.controller,
    this.focusNode,
    this.errorText,
    this.leadingWidget,
    this.leadingIcon,
    this.prefixBadge,
    this.trailingWidget,
    this.keyboardType = TextInputType.text,
    this.textInputAction = TextInputAction.next,
    this.textDirection,
    this.rowDirection,
    this.textAlign = TextAlign.start,
    this.inputFormatters,
    this.autofillHints,
    this.onChanged,
    this.onSubmitted,
    this.enabled = true,
  });

  @override
  State<AuthTextField> createState() => _AuthTextFieldState();
}

class _AuthTextFieldState extends State<AuthTextField> {
  FocusNode? _internalFocusNode;
  bool _hasFocus = false;

  FocusNode get _effectiveFocusNode => widget.focusNode ?? _internalFocusNode!;

  @override
  void initState() {
    super.initState();
    if (widget.focusNode == null) {
      _internalFocusNode = FocusNode();
    }
    _effectiveFocusNode.addListener(_onFocusChanged);
  }

  @override
  void didUpdateWidget(covariant AuthTextField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.focusNode != widget.focusNode) {
      oldWidget.focusNode?.removeListener(_onFocusChanged);
      _internalFocusNode?.removeListener(_onFocusChanged);
      if (widget.focusNode == null && _internalFocusNode == null) {
        _internalFocusNode = FocusNode();
      }
      _effectiveFocusNode.addListener(_onFocusChanged);
    }
  }

  @override
  void dispose() {
    _effectiveFocusNode.removeListener(_onFocusChanged);
    _internalFocusNode?.dispose();
    super.dispose();
  }

  void _onFocusChanged() {
    if (mounted) {
      setState(() => _hasFocus = _effectiveFocusNode.hasFocus);
    }
  }

  @override
  Widget build(BuildContext context) {
    final hasError = widget.errorText != null && widget.errorText!.isNotEmpty;
    final fillColor = hasError
        ? AuthDesignTokens.errorTintOf(context)
        : AuthDesignTokens.inputFillOf(context);
    final activeColor = hasError
        ? AuthDesignTokens.errorRed
        : (_hasFocus
              ? AuthDesignTokens.focusBorderOf(context)
              : AuthDesignTokens.borderOf(context));
    final iconColor = hasError
        ? AuthDesignTokens.errorRed
        : (_hasFocus
              ? AuthDesignTokens.focusBorderOf(context)
              : AuthDesignTokens.mutedOf(context));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.label != null && widget.label!.isNotEmpty) ...[
          Text(
            widget.label!,
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w600,
              color: AuthDesignTokens.headingOf(context),
            ),
          ),
          const SizedBox(height: 8),
        ],
        AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          constraints: const BoxConstraints(
            minHeight: AuthDesignTokens.inputHeight,
          ),
          decoration: BoxDecoration(
            color: fillColor,
            borderRadius: BorderRadius.circular(AuthDesignTokens.inputRadius),
            border: Border.all(
              color: activeColor,
              width: _hasFocus || hasError ? 1.6 : 1.0,
            ),
            boxShadow: AuthDesignTokens.cardShadowOf(context),
          ),
          padding: const EdgeInsets.symmetric(
            horizontal: AuthDesignTokens.spaceBase - 2,
          ),
          child: Directionality(
            textDirection: widget.rowDirection ?? Directionality.of(context),
            child: Row(
              children: [
                if (widget.leadingWidget != null) ...[
                  widget.leadingWidget!,
                  const SizedBox(width: AuthDesignTokens.spaceMd - 2),
                ] else if (widget.leadingIcon != null) ...[
                  Icon(widget.leadingIcon, size: 20, color: iconColor),
                  const SizedBox(width: AuthDesignTokens.spaceMd - 2),
                ],
                if (widget.prefixBadge != null) ...[
                  widget.prefixBadge!,
                  Container(
                    width: 1,
                    height: 22,
                    margin: const EdgeInsets.symmetric(
                      horizontal: AuthDesignTokens.spaceSm + 2,
                    ),
                    color: AuthDesignTokens.dividerOf(context),
                  ),
                ],
                Expanded(
                  child: TextField(
                    controller: widget.controller,
                    focusNode: _effectiveFocusNode,
                    enabled: widget.enabled,
                    cursorColor: AuthDesignTokens.focusBorderOf(context),
                    keyboardType: widget.keyboardType,
                    textInputAction: widget.textInputAction,
                    textDirection: widget.textDirection,
                    textAlign: widget.textAlign,
                    inputFormatters: widget.inputFormatters,
                    autofillHints: widget.autofillHints,
                    onChanged: widget.onChanged,
                    onSubmitted: widget.onSubmitted,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w500,
                      color: AuthDesignTokens.headingOf(context),
                    ),
                    decoration: InputDecoration(
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      errorBorder: InputBorder.none,
                      focusedErrorBorder: InputBorder.none,
                      fillColor: Colors.transparent,
                      filled: true,
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(vertical: 14),
                      hintText: widget.hintText,
                      hintStyle: TextStyle(
                        fontSize: 14,
                        color: AuthDesignTokens.mutedOf(
                          context,
                        ).withValues(alpha: 0.72),
                      ),
                    ),
                  ),
                ),
                if (widget.trailingWidget != null) ...[
                  const SizedBox(width: 8),
                  widget.trailingWidget!,
                ],
              ],
            ),
          ),
        ),
        if (hasError) ...[
          const SizedBox(height: 6),
          Row(
            children: [
              Icon(
                Icons.error_outline_rounded,
                size: 15,
                color: AuthDesignTokens.errorTextOf(context),
              ),
              SizedBox(width: 6),
              Expanded(
                child: Text(
                  widget.errorText!,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w500,
                    color: AuthDesignTokens.errorTextOf(context),
                  ),
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }
}
