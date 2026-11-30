import 'package:flutter/material.dart';
import 'package:market_space/core/design_system/deal_one_design_tokens.dart';
import 'package:market_space/core/theme/app_radii.dart';

/// Visual password strength meter with clear feedback in Arabic and English.
class PasswordStrengthIndicator extends StatelessWidget {
  final String password;

  const PasswordStrengthIndicator({super.key, required this.password});

  int _calculateScore(String value) {
    if (value.isEmpty) return 0;
    var score = 0;
    if (value.length >= 8) score++;
    if (RegExp(r'[A-Z]').hasMatch(value) && RegExp(r'[a-z]').hasMatch(value)) {
      score++;
    }
    if (RegExp(r'[0-9]').hasMatch(value)) score++;
    if (RegExp(r'[!@#\$%^&*(),.?":{}|<>_\-]').hasMatch(value)) score++;
    return score;
  }

  @override
  Widget build(BuildContext context) {
    if (password.isEmpty) return const SizedBox.shrink();

    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final score = _calculateScore(password);

    final (label, color) = switch (score) {
      <= 1 => (isArabic ? 'ضعيفة' : 'Weak', DealOneTokens.dangerRed),
      2 => (isArabic ? 'متوسطة' : 'Fair', DealOneTokens.amber),
      3 => (isArabic ? 'جيدة' : 'Good', const Color(0xFF0284C7)),
      _ => (isArabic ? 'قوية' : 'Strong', DealOneTokens.successGreen),
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: List.generate(4, (index) {
            final active = index < score;
            return Expanded(
              child: Container(
                height: 5,
                margin: EdgeInsetsDirectional.only(end: index < 3 ? 6 : 0),
                decoration: BoxDecoration(
                  color: active
                      ? color
                      : DealOneTokens.cardBorderOf(context),
                  borderRadius: AppRadii.full,
                ),
              ),
            );
          }),
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            Text(
              isArabic ? 'قوة كلمة المرور: ' : 'Password strength: ',
              style: TextStyle(
                fontSize: 12,
                color: DealOneTokens.textSecondaryOf(context),
              ),
            ),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: color,
              ),
            ),
          ],
        ),
      ],
    );
  }
}
