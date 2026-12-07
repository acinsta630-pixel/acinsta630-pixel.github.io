import 'package:flutter_test/flutter_test.dart';
import 'package:file_manager_pro/core/utils/formatters.dart';
import 'package:file_manager_pro/domain/entities/file_system_node.dart';

void main() {
  group('humanFileSize', () {
    test('formats bytes', () {
      expect(humanFileSize(0), '0 B');
      expect(humanFileSize(512), '512 B');
    });

    test('formats kilobytes and megabytes', () {
      expect(humanFileSize(1024), '1.0 KB');
      expect(humanFileSize(1536), '1.5 KB');
      expect(humanFileSize(5 * 1024 * 1024), '5.0 MB');
    });

    test('negative sizes render as dash', () {
      expect(humanFileSize(-1), '—');
    });
  });

  group('sortNodes', () {
    FileSystemNode dir(String name) => FileSystemNode(
          path: '/$name',
          name: name,
          type: FsNodeType.directory,
        );

    FileSystemNode file(String name, {int size = 0}) => FileSystemNode(
          path: '/$name',
          name: name,
          type: FsNodeType.file,
          size: size,
        );

    test('directories come first', () {
      final sorted = sortNodes(
        [file('b.txt'), dir('a'), dir('c'), file('a.txt')],
        SortField.name,
        SortOrder.ascending,
      );
      expect(sorted.take(2).every((node) => node.isDirectory), isTrue);
    });

    test('natural ordering puts photo2 before photo10', () {
      final sorted = sortNodes(
        [file('photo10.png'), file('photo2.png')],
        SortField.name,
        SortOrder.ascending,
      );
      expect(sorted.first.name, 'photo2.png');
    });

    test('size sorting respects order', () {
      final sorted = sortNodes(
        [file('a', size: 3), file('b', size: 1), file('c', size: 2)],
        SortField.size,
        SortOrder.descending,
      );
      expect(sorted.map((node) => node.name).toList(), ['a', 'c', 'b']);
    });
  });

  group('FileSystemNode', () {
    test('extension extraction', () {
      const node = FileSystemNode(
        path: '/tmp/archive.tar.gz',
        name: 'archive.tar.gz',
        type: FsNodeType.file,
      );
      expect(node.extension, 'gz');
      expect(node.isVirtual, isFalse);
    });

    test('content URIs are virtual', () {
      const node = FileSystemNode(
        path: 'content://com.android.providers/document/abc',
        name: 'abc',
        type: FsNodeType.file,
      );
      expect(node.isVirtual, isTrue);
    });
  });
}
