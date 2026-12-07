import 'package:flutter/material.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Locale + theme, persisted through SharedPreferences so the app restores
/// the user's language and appearance on next launch.
class SettingsState {
  const SettingsState({
    this.localeCode = 'fa',
    this.themeMode = ThemeMode.system,
  });

  final String localeCode;
  final ThemeMode themeMode;

  Locale get locale => Locale(localeCode);

  SettingsState copyWith({String? localeCode, ThemeMode? themeMode}) {
    return SettingsState(
      localeCode: localeCode ?? this.localeCode,
      themeMode: themeMode ?? this.themeMode,
    );
  }
}

class SettingsController extends StateNotifier<SettingsState> {
  SettingsController(this._prefs) : super(_load(_prefs)) {
    _persist();
  }

  final SharedPreferences _prefs;

  static SettingsState _load(SharedPreferences prefs) {
    final code = prefs.getString('locale') ?? 'fa';
    final modeIndex = prefs.getInt('themeMode') ?? ThemeMode.system.index;
    return SettingsState(
      localeCode: code,
      themeMode: ThemeMode
          .values[modeIndex.clamp(0, ThemeMode.values.length - 1)],
    );
  }

  Future<void> _persist() async {
    await _prefs.setString('locale', state.localeCode);
    await _prefs.setInt('themeMode', state.themeMode.index);
  }

  Future<void> setLocale(String code) async {
    state = state.copyWith(localeCode: code);
    await _persist();
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    state = state.copyWith(themeMode: mode);
    await _persist();
  }

  Future<void> toggleTheme() async {
    await setThemeMode(
      state.themeMode == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark,
    );
  }
}
