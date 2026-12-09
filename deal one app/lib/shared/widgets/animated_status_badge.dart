import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

enum AnimatedStatusType {
  success,
  blocked,
}

/// Reusable, multi-stage animated status badge (Checkmark for success, X for blocked/error).
///
/// Animation timeline:
/// 1. Circular outline appears (0.00 -> 0.18)
/// 2. Circle draws smoothly 360° (0.18 -> 0.56)
/// 3. Checkmark or X strokes draw progressively (0.56 -> 0.86)
/// 4. Subtle glow and scale pulse settle (0.86 -> 1.00)
class AnimatedStatusBadge extends StatefulWidget {
  final AnimatedStatusType type;
  final double size;
  final Duration duration;
  final Color? color;
  final VoidCallback? onCompleted;

  const AnimatedStatusBadge({
    super.key,
    required this.type,
    this.size = 148,
    this.duration = const Duration(milliseconds: 1150),
    this.color,
    this.onCompleted,
  });

  const AnimatedStatusBadge.success({
    super.key,
    this.size = 148,
    this.duration = const Duration(milliseconds: 1150),
    this.color,
    this.onCompleted,
  }) : type = AnimatedStatusType.success;

  const AnimatedStatusBadge.blocked({
    super.key,
    this.size = 148,
    this.duration = const Duration(milliseconds: 1150),
    this.color,
    this.onCompleted,
  }) : type = AnimatedStatusType.blocked;

  @override
  State<AnimatedStatusBadge> createState() => _AnimatedStatusBadgeState();
}

class _AnimatedStatusBadgeState extends State<AnimatedStatusBadge>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: widget.duration,
    );
    _controller.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        widget.onCompleted?.call();
      }
    });
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final accentColor = widget.color ??
        (widget.type == AnimatedStatusType.success
            ? const Color(0xFF16A34A)
            : const Color(0xFFDC2626));

    return Semantics(
      label: widget.type == AnimatedStatusType.success
          ? 'Success checkmark animation'
          : 'Blocked account X animation',
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          final t = _controller.value;

          // Stage 1: subtle outline fade in
          final outlineAlpha =
              Curves.easeOut.transform((t / 0.18).clamp(0.0, 1.0));

          // Stage 2: circle arc sweep
          final circleProgress = Curves.easeInOutCubic.transform(
            ((t - 0.14) / 0.44).clamp(0.0, 1.0),
          );

          // Stage 3: glyph strokes draw progressively
          final glyphProgress = Curves.easeOutCubic.transform(
            ((t - 0.54) / 0.32).clamp(0.0, 1.0),
          );

          // Stage 4: subtle scale & glow pulse
          final pulseRaw = ((t - 0.84) / 0.16).clamp(0.0, 1.0);
          final scale = 1.0 + math.sin(pulseRaw * math.pi) * 0.06;
          final glowIntensity = Curves.easeOut.transform(
            ((t - 0.72) / 0.28).clamp(0.0, 1.0),
          );

          return Transform.scale(
            scale: scale,
            child: SizedBox(
              width: widget.size,
              height: widget.size,
              child: CustomPaint(
                painter: _StatusBadgePainter(
                  type: widget.type,
                  accentColor: accentColor,
                  outlineAlpha: outlineAlpha,
                  circleProgress: circleProgress,
                  glyphProgress: glyphProgress,
                  glowIntensity: glowIntensity,
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _StatusBadgePainter extends CustomPainter {
  final AnimatedStatusType type;
  final Color accentColor;
  final double outlineAlpha;
  final double circleProgress;
  final double glyphProgress;
  final double glowIntensity;

  const _StatusBadgePainter({
    required this.type,
    required this.accentColor,
    required this.outlineAlpha,
    required this.circleProgress,
    required this.glyphProgress,
    required this.glowIntensity,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = size.width * 0.39;
    final strokeWidth = math.max(5.5, size.width * 0.052);

    // Soft radial glow behind the circle once drawn
    if (glowIntensity > 0) {
      final glowPaint = Paint()
        ..color = accentColor.withValues(alpha: 0.18 * glowIntensity)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 18);
      canvas.drawCircle(center, radius * 1.12, glowPaint);

      final fillPaint = Paint()
        ..color = accentColor.withValues(alpha: 0.10 * glowIntensity)
        ..style = PaintingStyle.fill;
      canvas.drawCircle(center, radius, fillPaint);
    }

    // Subtle track outline that appears first
    if (outlineAlpha > 0) {
      final trackPaint = Paint()
        ..color = accentColor.withValues(alpha: 0.22 * outlineAlpha)
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth;
      canvas.drawCircle(center, radius, trackPaint);
    }

    // Progressive 360-degree circle stroke
    if (circleProgress > 0) {
      final arcPaint = Paint()
        ..color = accentColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round;

      final rect = Rect.fromCircle(center: center, radius: radius);
      canvas.drawArc(
        rect,
        -math.pi / 2,
        2 * math.pi * circleProgress,
        false,
        arcPaint,
      );
    }

    // Progressive inner glyph (Checkmark or X)
    if (glyphProgress > 0) {
      final glyphPaint = Paint()
        ..color = accentColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth * 1.05
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;

      if (type == AnimatedStatusType.success) {
        _paintCheckmark(canvas, center, radius, glyphProgress, glyphPaint);
      } else {
        _paintCross(canvas, center, radius, glyphProgress, glyphPaint);
      }
    }
  }

  void _paintCheckmark(
    Canvas canvas,
    Offset center,
    double radius,
    double progress,
    Paint paint,
  ) {
    final p1 = Offset(center.dx - radius * 0.36, center.dy + radius * 0.02);
    final p2 = Offset(center.dx - radius * 0.08, center.dy + radius * 0.30);
    final p3 = Offset(center.dx + radius * 0.40, center.dy - radius * 0.26);

    final path = Path()..moveTo(p1.dx, p1.dy);
    const split = 0.38;
    if (progress <= split) {
      final segT = progress / split;
      final cur = Offset.lerp(p1, p2, segT)!;
      path.lineTo(cur.dx, cur.dy);
    } else {
      path.lineTo(p2.dx, p2.dy);
      final segT = (progress - split) / (1.0 - split);
      final cur = Offset.lerp(p2, p3, segT)!;
      path.lineTo(cur.dx, cur.dy);
    }
    canvas.drawPath(path, paint);
  }

  void _paintCross(
    Canvas canvas,
    Offset center,
    double radius,
    double progress,
    Paint paint,
  ) {
    final d = radius * 0.34;
    final a1 = Offset(center.dx - d, center.dy - d);
    final a2 = Offset(center.dx + d, center.dy + d);
    final b1 = Offset(center.dx + d, center.dy - d);
    final b2 = Offset(center.dx - d, center.dy + d);

    // First diagonal stroke (0.0 -> 0.5)
    final firstT = (progress / 0.5).clamp(0.0, 1.0);
    if (firstT > 0) {
      final end1 = Offset.lerp(a1, a2, firstT)!;
      canvas.drawLine(a1, end1, paint);
    }

    // Second diagonal stroke (0.5 -> 1.0)
    final secondT = ((progress - 0.5) / 0.5).clamp(0.0, 1.0);
    if (secondT > 0) {
      final end2 = Offset.lerp(b1, b2, secondT)!;
      canvas.drawLine(b1, end2, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _StatusBadgePainter oldDelegate) {
    return oldDelegate.outlineAlpha != outlineAlpha ||
        oldDelegate.circleProgress != circleProgress ||
        oldDelegate.glyphProgress != glyphProgress ||
        oldDelegate.glowIntensity != glowIntensity ||
        oldDelegate.accentColor != accentColor ||
        oldDelegate.type != type;
  }
}
