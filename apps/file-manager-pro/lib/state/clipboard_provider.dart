import 'package:flutter_riverpod/legacy.dart';

/// Internal clipboard used for copy/cut + paste inside the app.
class ClipboardState {
  const ClipboardState({this.paths = const <String>[], this.move = false});

  final List<String> paths;
  final bool move;

  bool get isEmpty => paths.isEmpty;
}

class ClipboardController extends StateNotifier<ClipboardState> {
  ClipboardController() : super(const ClipboardState());

  void copy(List<String> paths) {
    if (paths.isEmpty) return;
    state = ClipboardState(paths: List<String>.of(paths), move: false);
  }

  void cut(List<String> paths) {
    if (paths.isEmpty) return;
    state = ClipboardState(paths: List<String>.of(paths), move: true);
  }

  void clear() => state = const ClipboardState();
}
