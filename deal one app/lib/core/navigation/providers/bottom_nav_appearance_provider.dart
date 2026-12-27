import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Visual rendering mode for the floating bottom navigation bar.
enum BottomNavAppearanceMode {
  /// Standard opaque/solid theme surface used across normal marketplace tabs.
  solid,

  /// Translucent frosted-glass mode used on full-bleed immersive Video Tours.
  translucentGlass,
}

@immutable
class BottomNavAppearanceState {
  final BottomNavAppearanceMode mode;

  /// Target opacity when the bar is visible (1.0 when revealed, ~0.38 when
  /// auto-dimmed during uninterrupted video playback).
  final double opacity;

  /// Whether the bar is currently in its ghosted/dimmed playback state.
  final bool isDimmed;

  /// Whether the hosting shell Scaffold should enable `extendBody: true` so
  /// video content renders full-bleed behind the translucent bar.
  final bool extendBody;

  const BottomNavAppearanceState({
    this.mode = BottomNavAppearanceMode.solid,
    this.opacity = 1.0,
    this.isDimmed = false,
    this.extendBody = false,
  });

  const BottomNavAppearanceState.solid()
    : mode = BottomNavAppearanceMode.solid,
      opacity = 1.0,
      isDimmed = false,
      extendBody = false;

  bool get isTranslucentGlass =>
      mode == BottomNavAppearanceMode.translucentGlass;

  BottomNavAppearanceState copyWith({
    BottomNavAppearanceMode? mode,
    double? opacity,
    bool? isDimmed,
    bool? extendBody,
  }) {
    return BottomNavAppearanceState(
      mode: mode ?? this.mode,
      opacity: opacity ?? this.opacity,
      isDimmed: isDimmed ?? this.isDimmed,
      extendBody: extendBody ?? this.extendBody,
    );
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is BottomNavAppearanceState &&
            runtimeType == other.runtimeType &&
            mode == other.mode &&
            opacity == other.opacity &&
            isDimmed == other.isDimmed &&
            extendBody == other.extendBody;
  }

  @override
  int get hashCode => Object.hash(mode, opacity, isDimmed, extendBody);
}

/// Controls the adaptive translucent & auto-dimming appearance of the floating
/// bottom navigation bar when entering/exiting Video Tours (`جولات`).
class BottomNavAppearanceController
    extends StateNotifier<BottomNavAppearanceState> {
  BottomNavAppearanceController()
    : super(const BottomNavAppearanceState.solid());

  static const double dimmedOpacity = 0.38;

  /// Switches the bottom navigation bar to full-bleed translucent frosted-glass
  /// mode at full clarity (`1.0` opacity).
  void enterVideoToursMode() {
    if (!mounted) return;
    state = const BottomNavAppearanceState(
      mode: BottomNavAppearanceMode.translucentGlass,
      opacity: 1.0,
      isDimmed: false,
      extendBody: true,
    );
  }

  /// Gently dims the bar to a subtle ghosted state during active playback
  /// (keeping hit-testing active), or restores it to full clarity.
  void setDimmed(bool dimmed) {
    if (!mounted || !state.isTranslucentGlass) return;
    if (state.isDimmed == dimmed) return;
    state = state.copyWith(
      isDimmed: dimmed,
      opacity: dimmed ? dimmedOpacity : 1.0,
    );
  }

  /// Immediately reveals the bar to full clarity (`1.0` opacity) on user
  /// interaction (tap, pause, scroll, or touching the bar).
  void reveal() {
    setDimmed(false);
  }

  /// Restores the standard solid dark/light bottom navigation bar style when
  /// leaving Video Tours.
  void restoreSolidMode() {
    if (!mounted) return;
    if (state.mode == BottomNavAppearanceMode.solid) return;
    state = const BottomNavAppearanceState.solid();
  }
}

final bottomNavAppearanceProvider =
    StateNotifierProvider<
      BottomNavAppearanceController,
      BottomNavAppearanceState
    >((ref) => BottomNavAppearanceController());
