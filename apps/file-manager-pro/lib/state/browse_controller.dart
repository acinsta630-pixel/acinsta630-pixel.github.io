import 'package:flutter_riverpod/legacy.dart';

import '../domain/entities/file_system_node.dart';
import '../domain/repositories/file_system_repository.dart';
import 'operations_controller.dart';
import 'providers.dart';

/// Full state of one browser pane. `path == ''` means "not initialized yet".
class BrowseState {
  const BrowseState({
    this.path = '',
    this.loading = false,
    this.error,
    this.entries = const <FileSystemNode>[],
    this.roots = const <DriveInfo>[],
    this.sortField = SortField.name,
    this.sortOrder = SortOrder.ascending,
    this.showHidden = false,
    this.backStack = const <String>[],
    this.forwardStack = const <String>[],
  });

  final String path;
  final bool loading;
  final Object? error;
  final List<FileSystemNode> entries;
  final List<DriveInfo> roots;
  final SortField sortField;
  final SortOrder sortOrder;
  final bool showHidden;
  final List<String> backStack;
  final List<String> forwardStack;

  bool get canGoUp =>
      path.isNotEmpty && !roots.any((root) => root.path == path);

  bool get canGoBack => backStack.isNotEmpty;
  bool get canGoForward => forwardStack.isNotEmpty;

  List<FileSystemNode> get sortedEntries =>
      BrowseState.sortEntries(entries, sortField, sortOrder);

  static List<FileSystemNode> sortEntries(
    List<FileSystemNode> entries,
    SortField field,
    SortOrder order,
  ) {
    final sorted = List<FileSystemNode>.of(entries);
    final flip = order == SortOrder.descending ? -1 : 1;
    sorted.sort((a, b) {
      if (a.isDirectory != b.isDirectory) return a.isDirectory ? -1 : 1;
      final result = switch (field) {
        SortField.name =>
          a.name.toLowerCase().compareTo(b.name.toLowerCase()),
        SortField.size => a.size.compareTo(b.size),
        SortField.modified => (a.modified ?? DateTime(0))
            .compareTo(b.modified ?? DateTime(0)),
        SortField.type => a.extension.compareTo(b.extension),
      };
      return result * flip;
    });
    return sorted;
  }

  BrowseState copyWith({
    String? path,
    bool? loading,
    Object? error,
    bool clearError = false,
    List<FileSystemNode>? entries,
    List<DriveInfo>? roots,
    SortField? sortField,
    SortOrder? sortOrder,
    bool? showHidden,
    List<String>? backStack,
    List<String>? forwardStack,
  }) {
    return BrowseState(
      path: path ?? this.path,
      loading: loading ?? this.loading,
      error: clearError ? null : error ?? this.error,
      entries: entries ?? this.entries,
      roots: roots ?? this.roots,
      sortField: sortField ?? this.sortField,
      sortOrder: sortOrder ?? this.sortOrder,
      showHidden: showHidden ?? this.showHidden,
      backStack: backStack ?? this.backStack,
      forwardStack: forwardStack ?? this.forwardStack,
    );
  }
}

/// One controller instance per pane (pane 0 and pane 1).
class BrowseController extends StateNotifier<BrowseState> {
  BrowseController(this._repository) : super(const BrowseState());

  final FileSystemRepository _repository;
  bool _initialized = false;

  Future<void> ensureInitialized() async {
    if (_initialized) return;
    _initialized = true;
    try {
      final roots = await _repository.listRoots();
      final start = roots.isNotEmpty ? roots.first.path : '/';
      state = state.copyWith(roots: roots, loading: true, clearError: true);
      final entries =
          await _repository.listDirectory(start, showHidden: state.showHidden);
      state = state.copyWith(
        path: start,
        entries: entries,
        loading: false,
      );
    } catch (error) {
      state = state.copyWith(loading: false, error: error);
    }
  }

  Future<void> open(String path) async {
    if (path.isEmpty || path == state.path) return;
    state = state.copyWith(
      loading: true,
      clearError: true,
      backStack: [...state.backStack, state.path],
      forwardStack: const <String>[],
    );
    await _load(path);
  }

  Future<void> refresh() async {
    if (state.path.isEmpty) return;
    state = state.copyWith(loading: true, clearError: true);
    await _load(state.path);
  }

  Future<void> up() async {
    if (!state.canGoUp) return;
    final segments = _splitPath(state.path);
    if (segments.length <= 1) {
      await open(_rootOf(state.path));
      return;
    }
    await open(segments.sublist(0, segments.length - 1).join('/'));
  }

  Future<void> back() async {
    if (!state.canGoBack) return;
    final target = state.backStack.last;
    state = state.copyWith(
      backStack: state.backStack.sublist(0, state.backStack.length - 1),
      forwardStack: [state.path, ...state.forwardStack],
      loading: true,
      clearError: true,
    );
    await _load(target);
  }

  Future<void> forward() async {
    if (!state.canGoForward) return;
    final target = state.forwardStack.first;
    state = state.copyWith(
      forwardStack: state.forwardStack.sublist(1),
      backStack: [...state.backStack, state.path],
      loading: true,
      clearError: true,
    );
    await _load(target);
  }

  Future<void> setSort(SortField field) async {
    if (field == state.sortField) {
      state = state.copyWith(
        sortOrder: state.sortOrder == SortOrder.ascending
            ? SortOrder.descending
            : SortOrder.ascending,
      );
    } else {
      state = state.copyWith(sortField: field);
    }
  }

  Future<void> toggleHidden() async {
    state = state.copyWith(showHidden: !state.showHidden, loading: true);
    await _load(state.path);
  }

  Future<void> createDirectory(String name) async {
    await _repository.createDirectory(state.path, name);
    await refresh();
  }

  Future<void> rename(String path, String newName) async {
    await _repository.rename(path, newName);
    await refresh();
  }

  Future<void> _load(String path) async {
    try {
      final entries = await _repository.listDirectory(
        path,
        showHidden: state.showHidden,
      );
      state = state.copyWith(
        path: path,
        entries: entries,
        loading: false,
      );
    } catch (error) {
      state = state.copyWith(
        path: path,
        loading: false,
        error: error,
        entries: const <FileSystemNode>[],
      );
    }
  }

  List<String> _splitPath(String path) {
    final segments =
        path.split(RegExp(r'[/\\]')).where((s) => s.isNotEmpty).toList();
    return segments;
  }

  String _rootOf(String path) {
    if (path.startsWith('content://')) return path;
    if (path.length >= 3 && path[1] == ':') return path.substring(0, 3);
    return '/';
  }
}

final browseProvider =
    StateNotifierProvider.family<BrowseController, BrowseState, int>(
        (ref, pane) {
  final controller = BrowseController(ref.watch(repositoryProvider));
  controller.ensureInitialized();
  ref.listen(settledStreamProvider, (_, __) {
    controller.refresh();
  });
  return controller;
});
