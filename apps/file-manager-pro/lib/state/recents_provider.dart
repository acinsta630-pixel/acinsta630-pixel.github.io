import 'package:flutter_riverpod/legacy.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Recently opened/previewed paths (most recent first, capped).
class RecentsController extends StateNotifier<List<String>> {
  RecentsController(this._prefs)
      : super(_prefs.getStringList(_key) ?? const <String>[]);

  static const _key = 'recents';
  static const _cap = 20;
  final SharedPreferences _prefs;

  Future<void> add(String path) async {
    state =
        [path, ...state.where((item) => item != path)].take(_cap).toList();
    await _prefs.setStringList(_key, state);
  }

  Future<void> clear() async {
    state = const <String>[];
    await _prefs.setStringList(_key, state);
  }
}
