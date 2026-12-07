import 'dart:io';


import 'package:archive/archive.dart';
import 'package:path/path.dart' as p;

import '../../domain/entities/file_system_node.dart';

/// ZIP compression/extraction on top of the `archive` package. SAF
/// (`content://`) locations are out of scope here and are rejected with a
/// clear error instead of failing silently.
class ZipService {
  const ZipService();

  static const _virtualPathError =
      'ZIP operations need real file paths (not SAF URIs)';

  Future<String> compress({
    required List<String> sources,
    required String outputZipPath,
    void Function(double progress)? onProgress,
  }) async {
    _assertRealPaths(sources);
    final archive = Archive();
    final entries = <(String, int)>[];

    for (final source in sources) {
      final type = await FileSystemEntity.type(source, followLinks: true);
      if (type == FileSystemEntityType.notFound) {
        throw FileSystemException('Source not found: $source');
      }
      await _collect(source, p.basename(source), archive, entries);
    }

    final bytes = ZipEncoder().encode(archive);
    await File(outputZipPath).writeAsBytes(bytes, flush: true);
    onProgress?.call(1);
    return outputZipPath;
  }

  Future<void> _collect(
    String source,
    String entryName,
    Archive archive,
    List<(String, int)> entries,
  ) async {
    final type = await FileSystemEntity.type(source, followLinks: true);
    if (type == FileSystemEntityType.directory) {
      archive.add(ArchiveFile.directory(entryName));
      final children =
          await Directory(source).list(followLinks: false).toList();
      for (final child in children) {
        await _collect(
          child.path,
          '$entryName/${p.basename(child.path)}',
          archive,
          entries,
        );
      }
      return;
    }
    if (type != FileSystemEntityType.file) return;
    final bytes = await File(source).readAsBytes();
    final file = ArchiveFile.bytes(entryName, bytes)
      ..lastModTime =
          (await File(source).stat()).modified.millisecondsSinceEpoch ~/ 1000;
    archive.add(file);
    entries.add((entryName, bytes.length));
  }

  Future<String> extract({
    required String zipPath,
    required String destinationDir,
    void Function(double progress)? onProgress,
  }) async {
    if (zipPath.startsWith('content://') ||
        destinationDir.startsWith('content://')) {
      throw const FileSystemException(_virtualPathError);
    }
    final bytes = await File(zipPath).readAsBytes();
    final archive = ZipDecoder().decodeBytes(bytes);
    await Directory(destinationDir).create(recursive: true);

    var done = 0;
    for (final entry in archive) {
      final target = _safeJoin(destinationDir, entry.name);
      if (entry.isFile) {
        final file = File(target);
        await file.create(recursive: true);
        await file.writeAsBytes(entry.content as List<int>, flush: true);
      } else {
        await Directory(target).create(recursive: true);
      }
      done++;
      onProgress?.call(done / archive.length);
    }
    return destinationDir;
  }

  /// Guards against zip-slip: entries may not escape the destination.
  String _safeJoin(String destinationDir, String entryName) {
    final normalized = p.normalize(entryName);
    if (normalized.startsWith('..') || p.isAbsolute(normalized)) {
      throw FileSystemException('Unsafe archive entry: $entryName');
    }
    return p.join(destinationDir, normalized);
  }

  void _assertRealPaths(List<String> paths) {
    if (paths.any((path) => path.startsWith('content://'))) {
      throw const FileSystemException(_virtualPathError);
    }
  }
}
