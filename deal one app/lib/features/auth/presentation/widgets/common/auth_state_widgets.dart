import 'package:material_ui/material_ui.dart';

import 'package:market_space/features/auth/presentation/theme/auth_design_tokens.dart';

/// Inline validation feedback message for authentication form fields.
class AuthValidationMessage extends StatelessWidget {
  final String message;
  final bool isError;

  const AuthValidationMessage({
    super.key,
    required this.message,
    this.isError = true,
  });

  @override
  Widget build(BuildContext context) {
    final color = isError
        ? AuthDesignTokens.errorTextOf(context)
        : AuthDesignTokens.successTextOf(context);

    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            isError
                ? Icons.error_outline_rounded
                : Icons.check_circle_outline_rounded,
            size: 15,
            color: color,
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              message,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: color,
                height: 1.35,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Compact, accessible loading indicator for authentication flows.
class AuthLoadingState extends StatelessWidget {
  final String? label;

  const AuthLoadingState({super.key, this.label});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AuthDesignTokens.spaceLg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 24,
              height: 24,
              child: CircularProgressIndicator(
                strokeWidth: 2.4,
                color: AuthDesignTokens.primaryActionOf(context),
              ),
            ),
            if (label != null && label!.isNotEmpty) ...[
              const SizedBox(height: AuthDesignTokens.spaceMd),
              Text(
                label!,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13,
                  color: AuthDesignTokens.mutedOf(context),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Structured error banner for authentication failures with optional retry CTA.
class AuthErrorState extends StatelessWidget {
  final String message;
  final VoidCallback? onRetry;
  final String? retryLabel;

  const AuthErrorState({
    super.key,
    required this.message,
    this.onRetry,
    this.retryLabel,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AuthDesignTokens.spaceMd),
      decoration: BoxDecoration(
        color: AuthDesignTokens.errorTintOf(context),
        borderRadius: BorderRadius.circular(AuthDesignTokens.inputRadius),
        border: Border.all(
          color: AuthDesignTokens.errorBorder.withValues(alpha: 0.6),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.error_outline_rounded,
            size: 18,
            color: AuthDesignTokens.errorForegroundOf(context),
          ),
          const SizedBox(width: AuthDesignTokens.spaceSm),
          Expanded(
            child: Text(
              message,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w500,
                color: AuthDesignTokens.errorForegroundOf(context),
                height: 1.4,
              ),
            ),
          ),
          if (onRetry != null) ...[
            const SizedBox(width: AuthDesignTokens.spaceSm),
            TextButton(
              onPressed: onRetry,
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                minimumSize: const Size(0, 32),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: Text(
                retryLabel ?? 'Retry',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: AuthDesignTokens.errorForegroundOf(context),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
