import 'dart:io';

import 'package:file_manager_pro/data/local/local_file_repository.dart';
import 'package:file_manager_pro/domain/entities/file_system_node.dart' as domain;
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

void main() {
  late Directory tempDir;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('fmp_repo_test');
    await Directory(p.join(tempDir.path, 'sub')).create();
    await File(p.join(tempDir.path, 'sub', 'a.txt')).writeAsString('aaa');
    await File(p.join(tempDir.path, 'b.txt')).writeAsString('bb');
    await File(p.join(tempDir.path, '.hidden')).writeAsString('h');
  });

  tearDown(() async {
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  final repository = const LocalFileRepository();

  test('listDirectory hides dotfiles unless requested', () async {
    final visible = await repository.listDirectory(
      tempDir.path,
      showHidden: false,
    );
    expect(visible.any((node) => node.name == '.hidden'), isFalse);

    final all = await repository.listDirectory(tempDir.path, showHidden: true);
    expect(all.any((node) => node.name == '.hidden'), isTrue);
  });

  test('transfer copies files and directories', () async {
    final destination = p.join(tempDir.path, 'dest');
    await Directory(destination).create();

    await repository
        .transfer(
          sources: [
            p.join(tempDir.path, 'b.txt'),
            p.join(tempDir.path, 'sub'),
          ],
          destination: destination,
          move: false,
        )
        .drain<void>();

    expect(File(p.join(destination, 'b.txt')).existsSync(), isTrue);
    expect(File(p.join(destination, 'sub', 'a.txt')).existsSync(), isTrue);
    expect(File(p.join(tempDir.path, 'b.txt')).existsSync(), isTrue);
  });

  test('transfer with move removes the source', () async {
    final destination = p.join(tempDir.path, 'dest2');
    await Directory(destination).create();

    await repository
        .transfer(
          sources: [p.join(tempDir.path, 'b.txt')],
          destination: destination,
          move: true,
        )
        .drain<void>();

    expect(File(p.join(destination, 'b.txt')).existsSync(), isTrue);
    expect(File(p.join(tempDir.path, 'b.txt')).existsSync(), isFalse);
  });

  test('rename rejects path separators', () async {
    await expectLater(
      repository.rename(
        p.join(tempDir.path, 'b.txt'),
        'nested/evil.txt',
      ),
      throwsA(isA<domain.FileSystemException>()),
    );
  });

  test('delete removes directories recursively', () async {
    await repository.delete([p.join(tempDir.path, 'sub')]);
    expect(Directory(p.join(tempDir.path, 'sub')).existsSync(), isFalse);
  });

  test('readBytes respects the limit', () async {
    final bytes = await repository.readBytes(
      p.join(tempDir.path, 'b.txt'),
      maxBytes: 1,
    );
    expect(bytes, hasLength(1));
  });
}
