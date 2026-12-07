import 'dart:io';

import 'package:file_manager_pro/application/services/zip_service.dart';
import 'package:file_manager_pro/domain/entities/file_system_node.dart' as domain;
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

void main() {
  late Directory tempDir;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('fmp_zip_test');
  });

  tearDown(() async {
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  test('compress and extract round-trip preserves content', () async {
    final sourceDir = Directory(p.join(tempDir.path, 'src'));
    await sourceDir.create();
    await File(p.join(sourceDir.path, 'hello.txt'))
        .writeAsString('hello file manager');
    await Directory(p.join(sourceDir.path, 'nested')).create();
    await File(p.join(sourceDir.path, 'nested', 'deep.txt'))
        .writeAsString('deep content');

    final zipPath = p.join(tempDir.path, 'out.zip');
    final zip = const ZipService();

    await zip.compress(
      sources: [sourceDir.path],
      outputZipPath: zipPath,
    );
    expect(File(zipPath).existsSync(), isTrue);

    final extractDir = p.join(tempDir.path, 'extracted');
    await zip.extract(zipPath: zipPath, destinationDir: extractDir);

    final hello = File(p.join(extractDir, 'src', 'hello.txt'));
    expect(hello.existsSync(), isTrue);
    expect(hello.readAsStringSync(), 'hello file manager');
    expect(
      File(p.join(extractDir, 'src', 'nested', 'deep.txt')).readAsStringSync(),
      'deep content',
    );
  });

  test('missing source throws FileSystemException', () async {
    final zip = const ZipService();
    await expectLater(
      zip.compress(
        sources: [p.join(tempDir.path, 'missing.txt')],
        outputZipPath: p.join(tempDir.path, 'x.zip'),
      ),
      throwsA(isA<domain.FileSystemException>()),
    );
  });
}
