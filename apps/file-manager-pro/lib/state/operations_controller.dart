import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';

import '../application/services/zip_service.dart';
import '../domain/entities/file_system_node.dart';
import '../domain/repositories/file_system_repository.dart';
import 'providers.dart';

enum OperationStatus { queued, running, done, failed }

class OperationItem {
  const OperationItem({
    required this.id,
    required this.kind,
    required this.status,
    required this.progress,
    this.error,
    this.detail = '',
  });

  final String id;
  final FileOpKind kind;
  final OperationStatus status;
  final FileProgress progress;
  final String detail;
  final String? error;

  OperationItem copyWith({
    OperationStatus? status,
    FileProgress? progress,
    String? detail,
    String? error,
  }) {
    return OperationItem(
      id: id,
      kind: kind,
      status: status ?? this.status,
      progress: progress ?? this.progress,
      detail: detail ?? this.detail,
      error: error ?? this.error,
    );
  }
}

/// Emitted after any operation settles so panes can refresh themselves.
class OperationsSettled {
  const OperationsSettled(this.at);
  final DateTime at;
}

final settledControllerProvider =
    Provider<StreamController<OperationsSettled>>((ref) {
  final controller = StreamController<OperationsSettled>.broadcast();
  ref.onDispose(controller.close);
  return controller;
});

final settledStreamProvider = StreamProvider<OperationsSettled>((ref) {
  return ref.watch(settledControllerProvider).stream;
});

final operationsProvider =
    StateNotifierProvider<OperationsController, List<OperationItem>>((ref) {
  return OperationsController(
    ref.watch(repositoryProvider),
    ref.watch(zipServiceProvider),
    ref.watch(settledControllerProvider),
  );
});

class OperationsController extends StateNotifier<List<OperationItem>> {
  OperationsController(
    this._repository,
    this._zip,
    this._settledSink,
  ) : super(const <OperationItem>[]);

  final FileSystemRepository _repository;
  final ZipService _zip;
  final StreamController<OperationsSettled> _settledSink;
  var _counter = 0;

  String _nextId(String prefix) => '$prefix-${_counter++}';

  void _push(OperationItem item) {
    state = [...state, item];
  }

  void _update(OperationItem item) {
    state = [
      for (final existing in state)
        if (existing.id == item.id) item else existing,
    ];
  }

  void _settle(OperationItem item) {
    _update(item);
    _settledSink.add(OperationsSettled(DateTime.now()));
  }

  void clearFinished() {
    state = state
        .where((item) =>
            item.status == OperationStatus.queued ||
            item.status == OperationStatus.running)
        .toList();
  }

  Future<void> runTransfer({
    required List<String> sources,
    required String destination,
    required bool move,
  }) async {
    if (sources.isEmpty) return;
    final item = OperationItem(
      id: _nextId('op'),
      kind: move ? FileOpKind.move : FileOpKind.copy,
      status: OperationStatus.running,
      progress: FileProgress(
        kind: move ? FileOpKind.move : FileOpKind.copy,
        filesTotal: sources.length,
      ),
      detail: destination,
    );
    _push(item);
    try {
      await for (final progress in _repository.transfer(
        sources: sources,
        destination: destination,
        move: move,
      )) {
        _update(item.copyWith(progress: progress));
      }
      _settle(item.copyWith(status: OperationStatus.done));
    } catch (error) {
      _settle(item.copyWith(status: OperationStatus.failed, error: '$error'));
    }
  }

  Future<void> runDelete({
    required List<String> paths,
    required bool toTrash,
  }) async {
    if (paths.isEmpty) return;
    final item = OperationItem(
      id: _nextId('del'),
      kind: FileOpKind.delete,
      status: OperationStatus.running,
      progress: FileProgress(
        kind: FileOpKind.delete,
        filesTotal: paths.length,
      ),
    );
    _push(item);
    try {
      await _repository.delete(paths, toTrash: toTrash,
          onProgress: (done, total) {
        _update(item.copyWith(
          progress:
              item.progress.copyWith(filesDone: done, filesTotal: total),
        ));
      });
      _settle(item.copyWith(status: OperationStatus.done));
    } catch (error) {
      _settle(item.copyWith(status: OperationStatus.failed, error: '$error'));
    }
  }

  Future<void> runCompress({
    required List<String> sources,
    required String outputZipPath,
  }) async {
    final item = OperationItem(
      id: _nextId('zip'),
      kind: FileOpKind.compress,
      status: OperationStatus.running,
      progress: const FileProgress(kind: FileOpKind.compress),
      detail: outputZipPath,
    );
    _push(item);
    try {
      await _zip.compress(sources: sources, outputZipPath: outputZipPath);
      _settle(item.copyWith(
        status: OperationStatus.done,
        progress: const FileProgress(
            kind: FileOpKind.compress, filesDone: 1, filesTotal: 1),
      ));
    } catch (error) {
      _settle(item.copyWith(status: OperationStatus.failed, error: '$error'));
    }
  }

  Future<void> runExtract({
    required String zipPath,
    required String destinationDir,
  }) async {
    final item = OperationItem(
      id: _nextId('unzip'),
      kind: FileOpKind.extract,
      status: OperationStatus.running,
      progress: const FileProgress(kind: FileOpKind.extract),
      detail: destinationDir,
    );
    _push(item);
    try {
      await _zip.extract(zipPath: zipPath, destinationDir: destinationDir);
      _settle(item.copyWith(
        status: OperationStatus.done,
        progress: const FileProgress(
            kind: FileOpKind.extract, filesDone: 1, filesTotal: 1),
      ));
    } catch (error) {
      _settle(item.copyWith(status: OperationStatus.failed, error: '$error'));
    }
  }
}
