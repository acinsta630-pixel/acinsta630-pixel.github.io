import 'package:flutter_riverpod/legacy.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Persisted list of bookmarked paths, most recently added last.
class BookmarksController extends StateNotifier<List<String>> {
  BookmarksController(this._prefs)
      : super(_prefs.getStringList(_key) ?? const <String>[]) {
    state = List<String>.of(state);
  }

  static const _key = 'bookmarks';
  final SharedPreferences _prefs;

  bool contains(String path) => state.contains(path);

  Future<void> add(String path) async {
    if (state.contains(path)) return;
    state = [...state, path];
    await _prefs.setStringList(_key, state);
  }

  Future<void> remove(String path) async {
    state = state.where((item) => item != path).toList();
    await _prefs.setStringList(_key, state);
  }

  Future<void> toggle(String path) async {
    if (contains(path)) {
      await remove(path);
    } else {
      await add(path);
    }
  }
}
