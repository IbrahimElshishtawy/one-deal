import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:market_space/core/providers/core_providers.dart';
import 'package:market_space/core/storage/preferences_service.dart';
import 'package:market_space/core/storage/storage_keys.dart';

/// Display mode for Real Estate property cards on the buyer home screen.
enum PropertyViewMode {
  large,
  list,
  grid,
}

/// Manages and persists the buyer's selected [PropertyViewMode] without
/// triggering any API requests or resetting feed filters.
class PropertyViewModeNotifier extends StateNotifier<PropertyViewMode> {
  final PreferencesService? _prefs;

  PropertyViewModeNotifier(this._prefs) : super(PropertyViewMode.large) {
    unawaited(_loadSavedMode());
  }

  Future<void> _loadSavedMode() async {
    final prefs = _prefs;
    if (prefs == null) return;
    try {
      final raw = await prefs.getString(StorageKeys.realEstateViewMode);
      if (!mounted || raw == null) return;
      final parsed = PropertyViewMode.values.where((m) => m.name == raw);
      if (parsed.isNotEmpty && parsed.first != state) {
        state = parsed.first;
      }
    } catch (_) {
      // Keep default mode if storage read fails.
    }
  }

  Future<void> setMode(PropertyViewMode mode) async {
    if (state == mode) return;
    state = mode;
    final prefs = _prefs;
    if (prefs == null) return;
    try {
      await prefs.setString(StorageKeys.realEstateViewMode, mode.name);
    } catch (_) {
      // Non-fatal persistence error; in-memory state remains updated.
    }
  }
}

final propertyViewModeProvider =
    StateNotifierProvider<PropertyViewModeNotifier, PropertyViewMode>((ref) {
      PreferencesService? prefs;
      try {
        prefs = ref.watch(preferencesServiceProvider);
      } catch (_) {
        prefs = null;
      }
      return PropertyViewModeNotifier(prefs);
    });

/// Tracks whether the buyer has dismissed the inline Real Estate seller
/// promotion card so it does not reappear during the session or future visits.
class RealEstatePromoDismissedNotifier extends StateNotifier<bool> {
  final PreferencesService? _prefs;

  RealEstatePromoDismissedNotifier(this._prefs) : super(false) {
    unawaited(_load());
  }

  Future<void> _load() async {
    final prefs = _prefs;
    if (prefs == null) return;
    try {
      final dismissed = await prefs.getBool(
        StorageKeys.realEstatePromoDismissed,
      );
      if (!mounted || dismissed == null) return;
      if (dismissed != state) {
        state = dismissed;
      }
    } catch (_) {
      // Non-fatal.
    }
  }

  Future<void> dismiss() async {
    if (state) return;
    state = true;
    final prefs = _prefs;
    if (prefs == null) return;
    try {
      await prefs.setBool(StorageKeys.realEstatePromoDismissed, true);
    } catch (_) {
      // Non-fatal.
    }
  }
}

final realEstatePromoDismissedProvider =
    StateNotifierProvider<RealEstatePromoDismissedNotifier, bool>((ref) {
      PreferencesService? prefs;
      try {
        prefs = ref.watch(preferencesServiceProvider);
      } catch (_) {
        prefs = null;
      }
      return RealEstatePromoDismissedNotifier(prefs);
    });
