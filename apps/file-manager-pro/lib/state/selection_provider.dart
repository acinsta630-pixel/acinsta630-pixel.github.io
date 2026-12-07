import 'package:flutter_riverpod/legacy.dart';

/// Selection state of one browser pane, keyed by absolute path.
class SelectionController extends StateNotifier<Set<String>> {
  SelectionController() : super(const <String>{});

  bool isSelected(String path) => state.contains(path);

  void toggle(String path) {
    final next = Set<String>.of(state);
    if (!next.remove(path)) next.add(path);
    state = next;
  }

  void selectAll(Iterable<String> paths) => state = Set<String>.of(paths);

  void clear() => state = const <String>{};
}
