import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'package:market_space/features/auth/presentation/theme/auth_design_tokens.dart';

/// Concentric dashed-ring success emblem matching `Success State Screen.png`.
class SuccessBadgeWidget extends StatelessWidget {
  const SuccessBadgeWidget({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = AuthDesignTokens.isDark(context);

    return Center(
      child: SizedBox(
        width: 184,
        height: 184,
        child: CustomPaint(
          painter: _ConcentricDashedRingsPainter(
            ringColor: AuthDesignTokens.successGreen.withValues(
              alpha: isDark ? 0.35 : 0.25,
            ),
          ),
          child: Center(
            child: Container(
              width: 122,
              height: 122,
              decoration: BoxDecoration(
                color: AuthDesignTokens.surfaceOf(context),
                shape: BoxShape.circle,
                border: Border.all(
                  color: AuthDesignTokens.successGreen.withValues(alpha: 0.25),
                  width: 1.5,
                ),
                boxShadow: [
                  BoxShadow(
                    color: AuthDesignTokens.successGreen.withValues(
                      alpha: isDark ? 0.22 : 0.14,
                    ),
                    blurRadius: 28,
                    spreadRadius: 2,
                  ),
                ],
              ),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Positioned(
                    top: 10,
                    child: Container(
                      width: 7,
                      height: 7,
                      decoration: BoxDecoration(
                        color: AuthDesignTokens.primaryActionOf(context),
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                  Positioned(
                    bottom: 10,
                    child: Container(
                      width: 7,
                      height: 7,
                      decoration: const BoxDecoration(
                        color: AuthDesignTokens.successGreen,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                  Container(
                    width: 72,
                    height: 72,
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          AuthDesignTokens.successGreen,
                          AuthDesignTokens.successTealDot,
                        ],
                      ),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.check_rounded,
                      size: 38,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ConcentricDashedRingsPainter extends CustomPainter {
  final Color ringColor;

  const _ConcentricDashedRingsPainter({required this.ringColor});

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final paint = Paint()
      ..color = ringColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..strokeCap = StrokeCap.round;

    _drawDashedCircle(canvas, center, size.width * 0.48, paint, dashCount: 44);
    _drawDashedCircle(canvas, center, size.width * 0.39, paint, dashCount: 36);
  }

  void _drawDashedCircle(
    Canvas canvas,
    Offset center,
    double radius,
    Paint paint, {
    required int dashCount,
  }) {
    final step = (2 * math.pi) / dashCount;
    final sweep = step * 0.45;
    final rect = Rect.fromCircle(center: center, radius: radius);
    for (var i = 0; i < dashCount; i++) {
      canvas.drawArc(rect, i * step, sweep, false, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _ConcentricDashedRingsPainter oldDelegate) =>
      oldDelegate.ringColor != ringColor;
}
