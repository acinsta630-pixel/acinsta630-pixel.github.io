import 'package:flutter_riverpod/legacy.dart';

import '../domain/entities/file_system_node.dart';
import '../domain/repositories/file_system_repository.dart';

class SearchState {
  const SearchState({
    this.query = '',
    this.running = false,
    this.results = const <FileSystemNode>[],
    this.error,
  });

  final String query;
  final bool running;
  final List<FileSystemNode> results;
  final Object? error;

  bool get hasQuery => query.trim().isNotEmpty;

  SearchState copyWith({
    String? query,
    bool? running,
    List<FileSystemNode>? results,
    Object? error,
    bool clearError = false,
  }) {
    return SearchState(
      query: query ?? this.query,
      running: running ?? this.running,
      results: results ?? this.results,
      error: clearError ? null : error ?? this.error,
    );
  }
}

class SearchController extends StateNotifier<SearchState> {
  SearchController(this._repository) : super(const SearchState());

  final FileSystemRepository _repository;

  void setQuery(String query) => state = state.copyWith(query: query);

  Future<void> run(String root) async {
    final query = state.query.trim();
    if (query.isEmpty) return;
    state = state.copyWith(running: true, clearError: true);
    try {
      final results = await _repository.search(root, query);
      state = state.copyWith(running: false, results: results);
    } catch (error) {
      state = state.copyWith(running: false, error: error);
    }
  }

  void reset() => state = const SearchState();
}
