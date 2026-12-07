import 'dart:io';
import 'dart:isolate';

import 'package:path/path.dart' as p;

import '../../domain/entities/file_system_node.dart';

/// Recursive name search executed off the UI isolate so that deep trees do
/// not block rendering.
class SearchService {
  const SearchService();

  static Future<List<FileSystemNode>> searchIsolated(
    String root,
    String query, {
    int limit = 500,
  }) {
    return Isolate.run(() => _searchSync(root, query, limit));
  }

  static List<FileSystemNode> _searchSync(
    String root,
    String query,
    int limit,
  ) {
    final needle = query.toLowerCase();
    final results = <FileSystemNode>[];
    final stack = <String>[root];
    while (stack.isNotEmpty && results.length < limit) {
      final current = stack.removeLast();
      List<FileSystemEntity> entities;
      try {
        entities = Directory(current).listSync(followLinks: false);
      } on FileSystemException {
        continue;
      }
      for (final entity in entities) {
        final name = p.basename(entity.path);
        final hidden = name.startsWith('.');
        final type = FileSystemEntity.typeSync(entity.path);
        if (type == FileSystemEntityType.directory) {
          stack.add(entity.path);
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
            final stat = FileStat.statSync(entity.path);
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
}
