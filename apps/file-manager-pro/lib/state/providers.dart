import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../application/services/zip_service.dart';
import '../data/repository_factory.dart';
import '../domain/entities/file_system_node.dart';
import '../domain/repositories/file_system_repository.dart';
import 'bookmarks_provider.dart';
import 'clipboard_provider.dart';
import 'recents_provider.dart';
import 'search_provider.dart';
import 'selection_provider.dart';
import 'settings_provider.dart';

/// Overridden in `main()` with the real instance after async init.
final sharedPrefsProvider = Provider<SharedPreferences>(
  (ref) => throw UnimplementedError('override sharedPrefsProvider in main'),
);

final repositoryProvider = Provider<FileSystemRepository>(
  (ref) => createRepository(),
);

final zipServiceProvider = Provider<ZipService>((ref) => const ZipService());

final settingsProvider =
    StateNotifierProvider<SettingsController, SettingsState>((ref) {
  return SettingsController(ref.watch(sharedPrefsProvider));
});

final bookmarksProvider =
    StateNotifierProvider<BookmarksController, List<String>>((ref) {
  return BookmarksController(ref.watch(sharedPrefsProvider));
});

final recentsProvider =
    StateNotifierProvider<RecentsController, List<String>>((ref) {
  return RecentsController(ref.watch(sharedPrefsProvider));
});

final clipboardProvider =
    StateNotifierProvider<ClipboardController, ClipboardState>((ref) {
  return ClipboardController();
});

final selectionProvider =
    StateNotifierProvider.family<SelectionController, Set<String>, int>(
        (ref, pane) => SelectionController());

final searchProvider =
    StateNotifierProvider<SearchController, SearchState>((ref) {
  return SearchController(ref.watch(repositoryProvider));
});

FileSystemNode? findNode(List<FileSystemNode> nodes, String path) {
  for (final node in nodes) {
    if (node.path == path) return node;
  }
  return null;
}
