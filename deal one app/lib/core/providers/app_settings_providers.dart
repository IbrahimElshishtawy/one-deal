import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:market_space/core/network/api_endpoints.dart';
import 'package:market_space/core/storage/storage_keys.dart';
import 'package:market_space/core/providers/core_providers.dart';

class LocaleNotifier extends Notifier<Locale> {
  bool _userUpdated = false;

  @override
  Locale build() {
    _userUpdated = false;
    _loadSaved();
    return const Locale('ar');
  }

  Future<void> _loadSaved() async {
    final prefs = ref.read(preferencesServiceProvider);
    final savedCode = await prefs.getString(StorageKeys.languageCode);
    if (_userUpdated) return;
    if (savedCode != null && savedCode.isNotEmpty) {
      state = Locale(savedCode);
    }
  }

  Future<void> setLocale(
    Locale newLocale, {
    bool syncWithBackend = true,
  }) async {
    _userUpdated = true;
    state = newLocale;
    final prefs = ref.read(preferencesServiceProvider);
    await prefs.setString(StorageKeys.languageCode, newLocale.languageCode);

    if (syncWithBackend && ref.read(sessionProvider).isAuthenticated) {
      unawaited(_syncLanguageToBackend(newLocale.languageCode));
    }
  }

  Future<void> _syncLanguageToBackend(String languageCode) async {
    try {
      await ref
          .read(apiClientProvider)
          .patch<dynamic>(
            ApiEndpoints.userSettings,
            data: {'preferredLanguage': languageCode},
          );
    } catch (_) {
      // Local persistence already succeeded; avoid breaking UX if offline.
    }
  }

  Future<void> applyFromBackend(String? languageCode) async {
    if (languageCode == null ||
        (languageCode != 'ar' && languageCode != 'en')) {
      return;
    }
    if (state.languageCode == languageCode) return;
    await setLocale(Locale(languageCode), syncWithBackend: false);
  }
}

final appLocaleProvider = NotifierProvider<LocaleNotifier, Locale>(() {
  return LocaleNotifier();
});

class ThemeModeNotifier extends Notifier<ThemeMode> {
  bool _userUpdated = false;

  @override
  ThemeMode build() {
    _userUpdated = false;
    _loadSaved();
    return ThemeMode.system;
  }

  Future<void> _loadSaved() async {
    final prefs = ref.read(preferencesServiceProvider);
    final savedMode = await prefs.getString(StorageKeys.themeMode);
    if (_userUpdated) return;
    if (savedMode == 'dark') {
      state = ThemeMode.dark;
    } else if (savedMode == 'light') {
      state = ThemeMode.light;
    }
  }

  Future<void> setThemeMode(
    ThemeMode mode, {
    bool syncWithBackend = true,
  }) async {
    _userUpdated = true;
    state = mode;
    final prefs = ref.read(preferencesServiceProvider);
    await prefs.setString(StorageKeys.themeMode, mode.name);

    if (syncWithBackend && ref.read(sessionProvider).isAuthenticated) {
      unawaited(_syncThemeToBackend(mode.name));
    }
  }

  Future<void> _syncThemeToBackend(String themeName) async {
    try {
      await ref
          .read(apiClientProvider)
          .patch<dynamic>(
            ApiEndpoints.userSettings,
            data: {'preferredTheme': themeName},
          );
    } catch (_) {
      // Local persistence already succeeded; avoid breaking UX if offline.
    }
  }

  Future<void> applyFromBackend(String? themeName) async {
    final parsed = switch (themeName) {
      'dark' => ThemeMode.dark,
      'light' => ThemeMode.light,
      'system' => ThemeMode.system,
      _ => null,
    };
    if (parsed == null || state == parsed) return;
    await setThemeMode(parsed, syncWithBackend: false);
  }
}

final appThemeModeProvider = NotifierProvider<ThemeModeNotifier, ThemeMode>(() {
  return ThemeModeNotifier();
});
