import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Scoped-token controller for Floating Bottom Navigation visibility.
///
/// Instead of an uncontrolled boolean that any screen can accidentally leave
/// stuck as `false`, each immersive surface (e.g. Real Estate Explore Reels tab
/// or standalone Reels viewer) registers a unique [scopeId] while active and
/// releases it on tab switch or widget dispose.
class BottomNavVisibilityController extends StateNotifier<Set<String>> {
  BottomNavVisibilityController() : super(const <String>{});

  void hideForScope(String scopeId) {
    if (!mounted || state.contains(scopeId)) return;
    state = {...state, scopeId};
  }

  void showForScope(String scopeId) {
    if (!mounted || !state.contains(scopeId)) return;
    final next = Set<String>.from(state)..remove(scopeId);
    state = next;
  }

  void clearAll() {
    if (!mounted || state.isEmpty) return;
    state = const <String>{};
  }
}

final bottomNavVisibilityControllerProvider =
    StateNotifierProvider<BottomNavVisibilityController, Set<String>>(
      (ref) => BottomNavVisibilityController(),
    );

/// Whether the Floating Bottom Navigation Bar should currently be visible.
/// True whenever no immersive scope (such as Reels) holds an active hide lock.
final isBottomNavVisibleProvider = Provider<bool>((ref) {
  return ref.watch(bottomNavVisibilityControllerProvider).isEmpty;
});
