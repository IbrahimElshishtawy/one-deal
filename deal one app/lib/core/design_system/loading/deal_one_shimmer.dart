import 'package:material_ui/material_ui.dart';

import 'package:market_space/core/design_system/deal_one_design_tokens.dart';
import 'package:market_space/core/theme/app_colors.dart';

/// Low-overhead, dark-theme-aware, reduced-motion-aware shimmer container.
///
/// - Respects [MediaQuery.disableAnimationsOf] (renders a calm static surface).
/// - Respects [TickerMode] so off-screen or inactive tabs pause automatically.
/// - Automatically disables infinite repeating animation in Flutter test bindings
///   to avoid `pumpAndSettle` timeouts.
class DealOneShimmer extends StatefulWidget {
  final Widget child;
  final bool enabled;
  final Duration period;
  final Color? baseColor;
  final Color? highlightColor;

  const DealOneShimmer({
    super.key,
    required this.child,
    this.enabled = true,
    this.period = const Duration(milliseconds: 1400),
    this.baseColor,
    this.highlightColor,
  });

  @override
  State<DealOneShimmer> createState() => _DealOneShimmerState();
}

class _DealOneShimmerState extends State<DealOneShimmer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  bool get _isTestBinding {
    final name = WidgetsBinding.instance.runtimeType.toString().toLowerCase();
    return name.contains('test') ||
        WidgetsBinding.instance is! WidgetsFlutterBinding;
  }

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: widget.period);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncAnimationState();
  }

  @override
  void didUpdateWidget(covariant DealOneShimmer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.period != widget.period) {
      _controller.duration = widget.period;
    }
    _syncAnimationState();
  }

  void _syncAnimationState() {
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    final tickerEnabled = TickerMode.valuesOf(context).enabled;
    final shouldAnimate =
        widget.enabled && !disableAnimations && tickerEnabled && !_isTestBinding;

    if (shouldAnimate) {
      if (!_controller.isAnimating) {
        _controller.repeat();
      }
    } else {
      if (_controller.isAnimating) {
        _controller.stop();
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final disableAnimations = MediaQuery.disableAnimationsOf(context);

    if (!widget.enabled || disableAnimations || _isTestBinding) {
      return widget.child;
    }

    final base = widget.baseColor ??
        (isDark
            ? AppColors.darkSurfaceSecondary
            : const Color(0xFFE8ECF2));
    final highlight = widget.highlightColor ??
        (isDark
            ? const Color(0xFF343B48)
            : const Color(0xFFF6F8FC));

    return RepaintBoundary(
      child: AnimatedBuilder(
        animation: _controller,
        child: widget.child,
        builder: (context, child) {
          final slide = -1.5 + (_controller.value * 3.0);
          return ShaderMask(
            blendMode: BlendMode.srcATop,
            shaderCallback: (bounds) {
              return LinearGradient(
                begin: Alignment(slide, -0.25),
                end: Alignment(slide + 1.2, 0.25),
                colors: [base, highlight, base],
                stops: const [0.15, 0.5, 0.85],
              ).createShader(bounds);
            },
            child: child,
          );
        },
      ),
    );
  }
}

/// Atomic rounded placeholder block designed to be composed inside [DealOneShimmer]
/// or used standalone as a subtle skeleton surface.
class DealOneShimmerBox extends StatelessWidget {
  final double? width;
  final double? height;
  final BorderRadiusGeometry? borderRadius;
  final BoxShape shape;
  final Color? color;

  const DealOneShimmerBox({
    super.key,
    this.width,
    this.height,
    this.borderRadius,
    this.shape = BoxShape.rectangle,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final fillColor = color ??
        (isDark
            ? AppColors.darkSurfaceSecondary
            : DealOneTokens.softTileBgOf(context));

    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: fillColor,
        shape: shape,
        borderRadius: shape == BoxShape.circle
            ? null
            : (borderRadius ?? BorderRadius.circular(10)),
      ),
    );
  }
}
