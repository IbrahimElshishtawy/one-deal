import 'package:flutter/material.dart';
import 'package:market_space/core/design_system/deal_one_design_tokens.dart';
import 'package:market_space/core/theme/app_radii.dart';

/// Compact verification badge used across Account Management and Personal Info screens.
class VerificationStatusBadge extends StatelessWidget {
  final bool isVerified;
  final String? customLabel;

  const VerificationStatusBadge({
    super.key,
    required this.isVerified,
    this.customLabel,
  });

  @override
  Widget build(BuildContext context) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final color = isVerified
        ? DealOneTokens.successGreen
        : DealOneTokens.amber;
    final label = customLabel ??
        (isVerified
            ? (isArabic ? 'موثق' : 'Verified')
            : (isArabic ? 'غير موثق' : 'Unverified'));

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: AppRadii.full,
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            isVerified ? Icons.verified_rounded : Icons.schedule_rounded,
            size: 14,
            color: color,
          ),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
