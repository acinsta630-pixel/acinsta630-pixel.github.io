import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:path/path.dart' as p;

import '../../domain/entities/file_system_node.dart';
import '../../domain/repositories/file_system_repository.dart';

/// Plain dart:io adapter. Works out of the box on Linux, Windows and on
/// Android for paths the app is allowed to touch (app dirs and, once the
/// user grants the storage permission, public storage).
class LocalFileRepository implements FileSystemRepository {
  const LocalFileRepository();

  @override
  bool get supportsTrash => false;

  @override
  Future<List<DriveInfo>> listRoots() async {
    if (Platform.isWindows) {
      return const <DriveInfo>[];
    }
    final home = Platform.environment['HOME'] ?? '/';
    return [
      DriveInfo(path: p.dirname(home), name: p.basename(home)),
      const DriveInfo(path: '/', name: '/'),
    ];
  }

  @override
  Future<List<FileSystemNode>> listDirectory(
    String path, {
    required bool showHidden,
  }) async {
    final dir = Directory(path);
    final entities = await dir.list(followLinks: false).toList();
    final nodes = <FileSystemNode>[];
    for (final entity in entities) {
      final name = p.basename(entity.path);
      final hidden = name.startsWith('.');
      if (hidden && !showHidden) continue;
      nodes.add(await _statEntity(entity, name, hidden));
    }
    return nodes;
  }

  Future<FileSystemNode> _statEntity(
    FileSystemEntity entity,
    String name,
    bool hidden,
  ) async {
    try {
      final stat = await entity.stat();
      final type = switch (stat.type) {
        FileSystemEntityType.directory => FsNodeType.directory,
        FileSystemEntityType.file => FsNodeType.file,
        _ => FsNodeType.other,
      };
      return FileSystemNode(
        path: entity.path,
        name: name,
        type: type,
        size: stat.size,
        modified: stat.modified,
        hidden: hidden,
      );
    } on FileSystemException {
      rethrow;
    } catch (_) {
      return FileSystemNode(
        path: entity.path,
        name: name,
        type: FsNodeType.other,
        hidden: hidden,
      );
    }
  }

  @override
  Future<FileSystemNode> stat(String path) async {
    final entity = FileSystemEntity.typeSync(path) ==
            FileSystemEntityType.directory
        ? Directory(path)
        : File(path);
    final name = p.basename(path);
    return _statEntity(entity, name, name.startsWith('.'));
  }

  @override
  Future<void> createDirectory(String parentPath, String name) async {
    await Directory(p.join(parentPath, name)).create(recursive: true);
  }

  @override
  Future<void> rename(String path, String newName) async {
    if (newName.contains('/') || newName.contains('\\')) {
      throw const FileSystemException('Invalid name');
    }
    final target = p.join(p.dirname(path), newName);
    final targetType = await FileSystemEntity.type(target);
    if (targetType != FileSystemEntityType.notFound) {
      throw const FileSystemException('Target already exists');
    }
    final type = await FileSystemEntity.type(path);
    if (type == FileSystemEntityType.directory) {
      await Directory(path).rename(target);
    } else {
      await File(path).rename(target);
    }
  }

  @override
  Future<void> delete(
    List<String> paths, {
    bool toTrash = true,
    void Function(int done, int total)? onProgress,
  }) async {
    for (var i = 0; i < paths.length; i++) {
      final path = paths[i];
      final type = await FileSystemEntity.type(path, followLinks: true);
      if (type == FileSystemEntityType.notFound) continue;
      if (type == FileSystemEntityType.directory) {
        await Directory(path).delete(recursive: true);
      } else {
        await File(path).delete();
      }
      onProgress?.call(i + 1, paths.length);
    }
  }

  @override
  Stream<FileProgress> transfer({
    required List<String> sources,
    required String destination,
    required bool move,
  }) async* {
    final progress = FileProgress(
      kind: move ? FileOpKind.move : FileOpKind.copy,
      filesTotal: sources.length,
    );
    yield progress;

    for (final source in sources) {
      final target = p.join(destination, p.basename(source));
      final type = await FileSystemEntity.type(source, followLinks: true);
      if (type == FileSystemEntityType.notFound) {
        throw FileSystemException('Source not found: $source');
      }
      if (type == FileSystemEntityType.directory) {
        await _copyDirectory(source, target, progress);
      } else {
        await _copyFile(source, target, progress);
      }
      if (move) {
        await (type == FileSystemEntityType.directory
                ? Directory(source)
                : File(source))
            .delete(recursive: true);
      }
      yield progress.copyWith(
        filesDone: progress.filesDone + 1,
        currentPath: target,
      );
    }
  }

  Future<void> _copyDirectory(
    String source,
    String target,
    FileProgress progress,
  ) async {
    await Directory(target).create(recursive: true);
    final entities =
        await Directory(source).list(followLinks: false).toList();
    for (final entity in entities) {
      final name = p.basename(entity.path);
      final childTarget = p.join(target, name);
      final type = await FileSystemEntity.type(entity.path);
      if (type == FileSystemEntityType.directory) {
        await _copyDirectory(entity.path, childTarget, progress);
      } else if (type == FileSystemEntityType.file) {
        await _copyFile(entity.path, childTarget, progress);
      }
    }
  }

  Future<void> _copyFile(
    String source,
    String target,
    FileProgress progress,
  ) async {
    final file = File(source);
    final sink = File(target).openWrite();
    try {
      await for (final chunk in file.openRead()) {
        sink.add(chunk);
      }
      await sink.flush();
    } finally {
      await sink.close();
    }
  }

  @override
  Future<List<FileSystemNode>> search(
    String root,
    String query, {
    int limit = 500,
  }) async {
    final needle = query.toLowerCase();
    final results = <FileSystemNode>[];
    final dirs = <Directory>[Directory(root)];
    for (var i = 0; i < dirs.length && results.length < limit; i++) {
      final List<FileSystemEntity> entities;
      try {
        entities = await dirs[i].list(followLinks: false).toList();
      } catch (_) {
        continue;
      }
      for (final entity in entities) {
        final name = p.basename(entity.path);
        final hidden = name.startsWith('.');
        final type = await FileSystemEntity.type(entity.path);
        if (type == FileSystemEntityType.directory) {
          dirs.add(Directory(entity.path));
          if (name.toLowerCase().contains(needle)) {
            results.add(FileSystemNode(
              path: entity.path,
              name: name,
              type: FsNodeType.directory,
              hidden: hidden,
            ));
          }
        } else if (type == FileSystemEntityType.file) {
          if (name.toLowerCase().contains(needle)) {
            final stat = await File(entity.path).stat();
            results.add(FileSystemNode(
              path: entity.path,
              name: name,
              type: FsNodeType.file,
              size: stat.size,
              modified: stat.modified,
              hidden: hidden,
            ));
          }
        }
        if (results.length >= limit) break;
      }
    }
    return results;
  }

  @override
  Future<Uint8List> readBytes(String path, {int maxBytes = 256 * 1024}) async {
    final raf = await File(path).open();
    try {
      final length = await raf.length();
      final count = length > maxBytes ? maxBytes : length;
      return await raf.read(count);
    } finally {
      await raf.close();
    }
  }

  @override
  Future<void> openWithSystem(String path) async {
    if (Platform.isLinux) {
      await Process.run('xdg-open', [path], runInShell: true);
      return;
    }
    throw const FileSystemException('openWithSystem not supported here');
  }
}

class LocalAppDirectories implements AppDirectories {
  const LocalAppDirectories();

  @override
  Future<String> homePath() async {
    if (Platform.isAndroid) {
      final ext = await getExternalStorageDir();
      return ext ?? '/data/local/tmp';
    }
    return Platform.environment['HOME'] ?? '/';
  }

  @override
  Future<String> tempPath() async =>
      Directory.systemTemp.createTempSync('fmp').path;

  static Future<String?> getExternalStorageDir() async {
    try {
      final dir = Directory('/storage/emulated/0');
      if (await dir.exists()) return dir.path;
    } catch (_) {}
    return null;
  }
}
