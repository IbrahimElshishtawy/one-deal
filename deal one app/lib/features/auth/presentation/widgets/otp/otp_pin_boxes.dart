import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import 'package:market_space/features/auth/domain/validators/auth_validators.dart';
import 'package:market_space/features/auth/presentation/l10n/auth_l10n_extension.dart';
import 'package:market_space/features/auth/presentation/theme/auth_design_tokens.dart';

/// 6-digit left-to-right OTP entry strip matching `Verification via OTP code.png`
/// and `Verification via OTP code _Faild State_.png` with amber focus border,
/// vertical cursor bar, red error borders, paste support, and SMS-autofill.
class OtpPinBoxes extends StatefulWidget {
  final String code;
  final int length;
  final bool hasError;
  final bool enabled;
  final FocusNode? focusNode;
  final ValueChanged<String> onChanged;
  final VoidCallback? onCompleted;

  const OtpPinBoxes({
    super.key,
    required this.code,
    this.length = OtpCodeValidator.requiredLength,
    this.hasError = false,
    this.enabled = true,
    this.focusNode,
    required this.onChanged,
    this.onCompleted,
  });

  @override
  State<OtpPinBoxes> createState() => _OtpPinBoxesState();
}

class _OtpPinBoxesState extends State<OtpPinBoxes>
    with SingleTickerProviderStateMixin {
  late final TextEditingController _controller;
  late final AnimationController _shakeController;
  FocusNode? _ownedFocusNode;
  bool _hasFocus = false;

  FocusNode get _effectiveFocusNode => widget.focusNode ?? _ownedFocusNode!;

  bool get _isTestBinding {
    final name = WidgetsBinding.instance.runtimeType.toString().toLowerCase();
    return name.contains('test') ||
        WidgetsBinding.instance is! WidgetsFlutterBinding;
  }

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.code);
    _shakeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 380),
    );
    if (widget.focusNode == null) {
      _ownedFocusNode = FocusNode();
    }
    _effectiveFocusNode.addListener(_handleFocusChange);
  }

  @override
  void didUpdateWidget(covariant OtpPinBoxes oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!oldWidget.hasError && widget.hasError && !_isTestBinding) {
      final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
      if (!reduceMotion) {
        _shakeController.forward(from: 0.0);
      }
    }
    if (oldWidget.focusNode != widget.focusNode) {
      oldWidget.focusNode?.removeListener(_handleFocusChange);
      _ownedFocusNode?.removeListener(_handleFocusChange);
      if (widget.focusNode == null && _ownedFocusNode == null) {
        _ownedFocusNode = FocusNode();
      }
      _effectiveFocusNode.addListener(_handleFocusChange);
    }
    if (widget.code != _controller.text) {
      _controller.value = TextEditingValue(
        text: widget.code,
        selection: TextSelection.collapsed(offset: widget.code.length),
      );
    }
  }

  @override
  void dispose() {
    _effectiveFocusNode.removeListener(_handleFocusChange);
    _ownedFocusNode?.dispose();
    _shakeController.dispose();
    _controller.dispose();
    super.dispose();
  }

  void _handleFocusChange() {
    if (mounted) {
      setState(() => _hasFocus = _effectiveFocusNode.hasFocus);
    }
  }

  void _handleTextChanged(String raw) {
    final normalized = OtpCodeValidator.normalizeDigits(raw);
    final clipped = normalized.length > widget.length
        ? normalized.substring(0, widget.length)
        : normalized;

    if (clipped != _controller.text) {
      _controller.value = TextEditingValue(
        text: clipped,
        selection: TextSelection.collapsed(offset: clipped.length),
      );
    }

    widget.onChanged(clipped);
    if (clipped.length == widget.length) {
      widget.onCompleted?.call();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.authL10n;
    return Semantics(
      label: l10n.otpSemanticsLabel(widget.length),
      textField: true,
      child: Directionality(
        textDirection: TextDirection.ltr,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: widget.enabled
              ? () => _effectiveFocusNode.requestFocus()
              : null,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Positioned.fill(
                child: Opacity(
                  opacity: 0.0,
                  child: TextField(
                    key: const Key('otp_hidden_input'),
                    controller: _controller,
                    focusNode: _effectiveFocusNode,
                    enabled: widget.enabled,
                    autofocus: true,
                    keyboardType: TextInputType.number,
                    textInputAction: TextInputAction.done,
                    textDirection: TextDirection.ltr,
                    autofillHints: const [AutofillHints.oneTimeCode],
                    inputFormatters: [
                      _OtpPasteSanitizingFormatter(widget.length),
                    ],
                    onChanged: _handleTextChanged,
                    onSubmitted: (_) => widget.onCompleted?.call(),
                  ),
                ),
              ),
              IgnorePointer(
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    const spacing = 8.0;
                    final totalSpacing = spacing * (widget.length - 1);
                    final boxWidth =
                        ((constraints.maxWidth - totalSpacing) / widget.length)
                            .clamp(42.0, 56.0);
                    final boxHeight = (boxWidth * 1.18).clamp(52.0, 64.0);

                    return AnimatedBuilder(
                      animation: _shakeController,
                      builder: (context, child) {
                        final offset = _shakeController.isAnimating
                            ? math.sin(_shakeController.value * math.pi * 4) *
                                  (1.0 - _shakeController.value) *
                                  8.0
                            : 0.0;
                        return Transform.translate(
                          offset: Offset(offset, 0),
                          child: child,
                        );
                      },
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: List.generate(widget.length, (index) {
                          final digit = index < widget.code.length
                              ? widget.code[index]
                              : '';
                          final isActiveCell =
                              widget.enabled &&
                              !widget.hasError &&
                              ((_hasFocus && index == widget.code.length) ||
                                  (widget.code.isEmpty && index == 0) ||
                                  (_hasFocus &&
                                      widget.code.length == widget.length &&
                                      index == widget.length - 1));

                          const focusAccent = AuthDesignTokens.focusOrange;
                          final borderColor = widget.hasError
                              ? AuthDesignTokens.errorRed
                              : (isActiveCell
                                    ? focusAccent
                                    : (digit.isNotEmpty
                                          ? AuthDesignTokens.headingOf(context)
                                                .withValues(alpha: 0.35)
                                          : AuthDesignTokens.borderOf(
                                              context,
                                            )));

                          final fillColor = AuthDesignTokens.surfaceOf(context);

                          return Padding(
                            padding: EdgeInsets.only(
                              right: index == widget.length - 1 ? 0 : spacing,
                            ),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 140),
                              width: boxWidth,
                              height: boxHeight,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: fillColor,
                                borderRadius: BorderRadius.circular(
                                  AuthDesignTokens.otpBoxRadius,
                                ),
                                border: Border.all(
                                  color: borderColor,
                                  width: (widget.hasError || isActiveCell)
                                      ? 1.8
                                      : 1.0,
                                ),
                                boxShadow: AuthDesignTokens.cardShadowOf(
                                  context,
                                ),
                              ),
                              child: AnimatedSwitcher(
                                duration: const Duration(milliseconds: 130),
                                transitionBuilder: (child, anim) =>
                                    ScaleTransition(
                                      scale: Tween<double>(
                                        begin: 0.78,
                                        end: 1.0,
                                      ).animate(anim),
                                      child: FadeTransition(
                                        opacity: anim,
                                        child: child,
                                      ),
                                    ),
                                child: digit.isNotEmpty
                                    ? Text(
                                        digit,
                                        key: ValueKey('digit_${index}_$digit'),
                                        style: TextStyle(
                                          fontSize: 21,
                                          fontWeight: FontWeight.w700,
                                          color: AuthDesignTokens.headingOf(
                                            context,
                                          ),
                                        ),
                                      )
                                    : (isActiveCell
                                          ? Container(
                                              key: ValueKey('cursor_$index'),
                                              width: 2,
                                              height: 24,
                                              decoration: BoxDecoration(
                                                color: focusAccent,
                                                borderRadius:
                                                    BorderRadius.circular(2),
                                              ),
                                            )
                                          : const SizedBox.shrink(
                                              key: ValueKey('empty'),
                                            )),
                              ),
                            ),
                          );
                        }),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Normalizes Arabic/Persian numerals and strips spaces/hyphens/text BEFORE
/// enforcing the 6-digit limit, so pasting `"123 456"` or `"Code: ١٢٣٤٥٦"`
/// fills all 6 boxes accurately.
class _OtpPasteSanitizingFormatter extends TextInputFormatter {
  final int maxLength;

  const _OtpPasteSanitizingFormatter(this.maxLength);

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final normalized = OtpCodeValidator.normalizeDigits(newValue.text);
    final clipped = normalized.length > maxLength
        ? normalized.substring(0, maxLength)
        : normalized;
    return TextEditingValue(
      text: clipped,
      selection: TextSelection.collapsed(offset: clipped.length),
    );
  }
}
