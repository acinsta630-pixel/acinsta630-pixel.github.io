import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/services.dart';

import '../../domain/entities/file_system_node.dart';
import '../local/local_file_repository.dart';

/// Android adapter. Paths that are real files (app dirs, public storage once
/// the ALL_FILES_ACCESS permission is granted) fall through to dart:io;
/// `content://` URIs coming from the SAF tree picker are handled by the
/// Kotlin side over a method channel.
class AndroidFileRepository extends LocalFileRepository {
  AndroidFileRepository({this.channel = _defaultChannel});

  static const _defaultChannel =
      MethodChannel('file_manager_pro/platform', StandardMethodCodec());

  final MethodChannel channel;

  @override
  Future<List<DriveInfo>> listRoots() async {
    final roots = <DriveInfo>[
      const DriveInfo(path: '/storage/emulated/0', name: 'Internal storage'),
      const DriveInfo(path: '/storage/emulated/0/Download', name: 'Download'),
      const DriveInfo(path: '/storage/emulated/0/DCIM', name: 'DCIM'),
      const DriveInfo(
          path: '/storage/emulated/0/Documents', name: 'Documents'),
    ];
    try {
      final safRoots = await channel.invokeListMethod<Map>('listSafRoots');
      if (safRoots != null) {
        roots.addAll(safRoots.map((root) => DriveInfo(
              path: root['path'] as String,
              name: root['name'] as String? ?? 'SAF',
            )));
      }
    } on PlatformException {
      // SAF bridges are optional; keep the plain roots.
    }
    return roots;
  }

  @override
  Future<List<FileSystemNode>> listDirectory(
    String path, {
    required bool showHidden,
  }) async {
    if (!path.startsWith('content://')) {
      return super.listDirectory(path, showHidden: showHidden);
    }
    final raw = await channel.invokeListMethod<Map>(
      'safList',
      {'uri': path, 'hidden': showHidden},
    );
    return (raw ?? const <Map>[])
        .map(_nodeFromMap)
        .where((node) => showHidden || !node.hidden)
        .toList();
  }

  @override
  Future<FileSystemNode> stat(String path) async {
    if (!path.startsWith('content://')) return super.stat(path);
    final raw = await channel
        .invokeMapMethod<String, dynamic>('safStat', {'uri': path});
    if (raw == null) {
      throw FileSystemException('SAF entry not found: $path');
    }
    return _nodeFromMap(raw);
  }

  @override
  Future<void> createDirectory(String parentPath, String name) async {
    if (!parentPath.startsWith('content://')) {
      return super.createDirectory(parentPath, name);
    }
    await channel.invokeMethod(
      'safMkdir',
      {'parent': parentPath, 'name': name},
    );
  }

  @override
  Future<void> rename(String path, String newName) async {
    if (!path.startsWith('content://')) return super.rename(path, newName);
    await channel.invokeMethod('safRename', {'uri': path, 'name': newName});
  }

  @override
  Future<void> delete(
    List<String> paths, {
    bool toTrash = true,
    void Function(int done, int total)? onProgress,
  }) async {
    final saf = paths.where((path) => path.startsWith('content://')).toList();
    final local =
        paths.where((path) => !path.startsWith('content://')).toList();
    if (saf.isNotEmpty) {
      await channel.invokeMethod('safDelete', {'uris': saf});
      onProgress?.call(saf.length, saf.length);
    }
    if (local.isNotEmpty) {
      await super.delete(local, toTrash: false, onProgress: onProgress);
    }
  }

  @override
  Stream<FileProgress> transfer({
    required List<String> sources,
    required String destination,
    required bool move,
  }) async* {
    final safSources =
        sources.where((path) => path.startsWith('content://')).toList();
    final localSources =
        sources.where((path) => !path.startsWith('content://')).toList();

    if (safSources.isEmpty && !destination.startsWith('content://')) {
      yield* super.transfer(
        sources: sources,
        destination: destination,
        move: move,
      );
      return;
    }

    final progress = FileProgress(
      kind: move ? FileOpKind.move : FileOpKind.copy,
      filesTotal: sources.length,
    );
    yield progress;
    if (safSources.isNotEmpty) {
      await channel.invokeMethod('safTransfer', {
        'uris': safSources,
        'destination': destination,
        'move': move,
      });
    }
    if (localSources.isNotEmpty) {
      await for (final _ in super.transfer(
        sources: localSources,
        destination: destination,
        move: move,
      )) {
        // Drain.
      }
    }
    yield progress.copyWith(filesDone: sources.length);
  }

  @override
  Future<List<FileSystemNode>> search(
    String root,
    String query, {
    int limit = 500,
  }) async {
    if (root.startsWith('content://')) {
      final raw = await channel.invokeListMethod<Map>(
        'safSearch',
        {'uri': root, 'query': query, 'limit': limit},
      );
      return (raw ?? const <Map>[]).map(_nodeFromMap).toList();
    }
    return super.search(root, query, limit: limit);
  }

  @override
  Future<Uint8List> readBytes(String path, {int maxBytes = 256 * 1024}) async {
    if (!path.startsWith('content://')) {
      return super.readBytes(path, maxBytes: maxBytes);
    }
    final bytes = await channel.invokeMethod<Uint8List>(
      'safRead',
      {'uri': path, 'maxBytes': maxBytes},
    );
    return bytes ?? Uint8List(0);
  }

  @override
  Future<void> openWithSystem(String path) async {
    await channel.invokeMethod('openWithSystem', {'path': path});
  }

  FileSystemNode _nodeFromMap(Map raw) {
    final name = raw['name'] as String? ?? '';
    return FileSystemNode(
      path: raw['path'] as String,
      name: name,
      type: (raw['isDir'] as bool? ?? false)
          ? FsNodeType.directory
          : FsNodeType.file,
      size: (raw['size'] as num?)?.toInt() ?? 0,
      modified: raw['modified'] == null
          ? null
          : DateTime.fromMillisecondsSinceEpoch(
              (raw['modified'] as num).toInt(),
            ),
      hidden: name.startsWith('.'),
    );
  }

  /// Asks the user to pick a SAF tree; returns the tree URI or null.
  Future<String?> pickSafTree() async {
    return channel.invokeMethod<String>('pickSafTree');
  }

  /// Opens the system settings page that grants the all-files permission.
  Future<void> requestAllFilesAccess() async {
    try {
      await channel.invokeMethod('requestAllFilesAccess');
    } on PlatformException {
      // Older Android versions do not need this flow.
    }
  }
}
