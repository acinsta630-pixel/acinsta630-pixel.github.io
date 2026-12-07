import 'dart:io';

import 'package:file_manager_pro/application/services/search_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

void main() {
  late Directory tempDir;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('fmp_search_test');
    await Directory(p.join(tempDir.path, 'docs')).create();
    await File(p.join(tempDir.path, 'docs', 'report-2024.pdf'))
        .writeAsString('x');
    await File(p.join(tempDir.path, 'notes.txt')).writeAsString('y');
    await File(p.join(tempDir.path, 'photo.png')).writeAsString('z');
  });

  tearDown(() async {
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  test('finds files by substring recursively', () async {
    final results =
        await SearchService.searchIsolated(tempDir.path, 'report');
    expect(results, hasLength(1));
    expect(results.first.name, 'report-2024.pdf');
  });

  test('case-insensitive matching', () async {
    final results = await SearchService.searchIsolated(tempDir.path, 'NOTES');
    expect(results, hasLength(1));
    expect(results.first.name, 'notes.txt');
  });

  test('respects the result limit', () async {
    final results =
        await SearchService.searchIsolated(tempDir.path, '', limit: 2);
    expect(results.length, 2);
  });
}
