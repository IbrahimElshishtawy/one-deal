import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'package:market_space/core/design_system/deal_one_design_tokens.dart';
import 'package:market_space/core/design_system/loading/deal_one_loading_button.dart';
import 'package:market_space/core/theme/app_colors.dart';

/// Premium full-screen loading presentation for operations that genuinely require
/// blocking the screen (initial bootstrap, critical auth initialization, session
/// restoration).
///
/// Features:
/// - Deal One brand identity (`logo_mark.png`).
/// - Subtle animated pulse (respects reduced motion).
/// - Short contextual Arabic/English loading text.
/// - Built-in timeout & failure handling so users are never stuck indefinitely.
class DealOneFullScreenLoader extends StatefulWidget {
  final String? message;
  final String? subtitle;
  final Duration timeout;
  final VoidCallback? onRetry;
  final VoidCallback? onContinueOffline;

  const DealOneFullScreenLoader({
    super.key,
    this.message,
    this.subtitle,
    this.timeout = const Duration(seconds: 15),
    this.onRetry,
    this.onContinueOffline,
  });

  @override
  State<DealOneFullScreenLoader> createState() =>
      _DealOneFullScreenLoaderState();
}

class _DealOneFullScreenLoaderState extends State<DealOneFullScreenLoader>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulseController;
  Timer? _timeoutTimer;
  bool _timedOut = false;

  bool get _isTestBinding {
    final name = WidgetsBinding.instance.runtimeType.toString().toLowerCase();
    return name.contains('test') ||
        WidgetsBinding.instance is! WidgetsFlutterBinding;
  }

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    );
    _startTimeoutTimer();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    if (!disableAnimations && !_isTestBinding && !_pulseController.isAnimating) {
      _pulseController.repeat(reverse: true);
    }
  }

  void _startTimeoutTimer() {
    _timeoutTimer?.cancel();
    if (widget.timeout <= Duration.zero || _isTestBinding) return;
    _timeoutTimer = Timer(widget.timeout, () {
      if (mounted) {
        setState(() => _timedOut = true);
      }
    });
  }

  void _handleRetry() {
    setState(() => _timedOut = false);
    _startTimeoutTimer();
    widget.onRetry?.call();
  }

  @override
  void dispose() {
    _timeoutTimer?.cancel();
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final defaultMessage =
        isArabic ? 'جاري تجهيز ديل ون...' : 'Preparing Deal One...';
    final textPrimary =
        isDark ? AppColors.darkTextPrimary : DealOneTokens.textPrimaryOf(context);
    final textSecondary = isDark
        ? AppColors.darkTextSecondary
        : DealOneTokens.textSecondaryOf(context);

    return Scaffold(
      backgroundColor:
          isDark ? const Color(0xFF0B101D) : DealOneTokens.pageBgOf(context),
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 28),
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 260),
              child: _timedOut
                  ? _buildTimeoutState(
                      isArabic: isArabic,
                      textPrimary: textPrimary,
                      textSecondary: textSecondary,
                    )
                  : Column(
                      key: const ValueKey('loader_active'),
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        AnimatedBuilder(
                          animation: _pulseController,
                          builder: (context, child) {
                            final scale =
                                0.96 + (_pulseController.value * 0.06);
                            final glowAlpha =
                                0.10 + (_pulseController.value * 0.14);
                            return Transform.scale(
                              scale: scale,
                              child: Container(
                                width: 96,
                                height: 96,
                                padding: const EdgeInsets.all(18),
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: isDark
                                      ? const Color(0xFF151F33)
                                      : Colors.white,
                                  boxShadow: [
                                    BoxShadow(
                                      color: DealOneTokens.amber
                                          .withValues(alpha: glowAlpha),
                                      blurRadius: 28,
                                      spreadRadius: 4,
                                    ),
                                  ],
                                ),
                                child: child,
                              ),
                            );
                          },
                          child: Image.asset(
                            'assets/image/logo_mark.png',
                            fit: BoxFit.contain,
                            gaplessPlayback: true,
                          ),
                        ),
                        const SizedBox(height: 24),
                        Text(
                          widget.message ?? defaultMessage,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: textPrimary,
                          ),
                        ),
                        if (widget.subtitle != null &&
                            widget.subtitle!.isNotEmpty) ...[
                          const SizedBox(height: 6),
                          Text(
                            widget.subtitle!,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 13,
                              color: textSecondary,
                            ),
                          ),
                        ],
                        const SizedBox(height: 20),
                        SizedBox(
                          width: 120,
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(999),
                            child: LinearProgressIndicator(
                              minHeight: 3,
                              backgroundColor: isDark
                                  ? Colors.white.withValues(alpha: 0.10)
                                  : DealOneTokens.navy.withValues(alpha: 0.12),
                              valueColor: AlwaysStoppedAnimation<Color>(
                                isDark
                                    ? DealOneTokens.amberWarm
                                    : DealOneTokens.navy,
                              ),
                            ),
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

  Widget _buildTimeoutState({
    required bool isArabic,
    required Color textPrimary,
    required Color textSecondary,
  }) {
    return Column(
      key: const ValueKey('loader_timeout'),
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          Icons.wifi_tethering_error_rounded,
          size: 48,
          color: DealOneTokens.amber,
        ),
        const SizedBox(height: 16),
        Text(
          isArabic
              ? 'الاتصال أبطأ من المعتاد'
              : 'Connection is taking longer than expected',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: textPrimary,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          isArabic
              ? 'يرجى التحقق من الإنترنت أو إعادة المحاولة.'
              : 'Please check your internet connection or try again.',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 13, color: textSecondary),
        ),
        const SizedBox(height: 20),
        if (widget.onRetry != null)
          SizedBox(
            width: 220,
            child: DealOneLoadingButton(
              label: isArabic ? 'إعادة المحاولة' : 'Retry',
              icon: Icons.refresh_rounded,
              onPressed: _handleRetry,
            ),
          ),
        if (widget.onContinueOffline != null) ...[
          const SizedBox(height: 10),
          TextButton(
            onPressed: widget.onContinueOffline,
            child: Text(
              isArabic ? 'المتابعة دون اتصال' : 'Continue offline',
              style: TextStyle(color: textSecondary),
            ),
          ),
        ],
      ],
    );
  }
}
