import 'dart:typed_data';

import '../entities/file_system_node.dart';

/// Contract every platform adapter must fulfil. Dependency rule: only the
/// infrastructure layer knows about dart:io, SAF or Win32 — the rest of the
/// app depends on this interface.
abstract class FileSystemRepository {
  bool get supportsTrash;

  Future<List<DriveInfo>> listRoots();

  Future<List<FileSystemNode>> listDirectory(
    String path, {
    required bool showHidden,
  });

  Future<FileSystemNode> stat(String path);

  Future<void> createDirectory(String parentPath, String name);

  Future<void> rename(String path, String newName);

  Future<void> delete(
    List<String> paths, {
    bool toTrash = true,
    void Function(int done, int total)? onProgress,
  });

  Stream<FileProgress> transfer({
    required List<String> sources,
    required String destination,
    required bool move,
  });

  Future<List<FileSystemNode>> search(
    String root,
    String query, {
    int limit = 500,
  });

  Future<Uint8List> readBytes(String path, {int maxBytes = 256 * 1024});

  Future<void> openWithSystem(String path);
}

/// Intentionally pure: the UI never imports dart:io, it resolves paths
/// through this interface as well.
abstract class AppDirectories {
  /// A sensible start location for the current platform.
  Future<String> homePath();

  /// Writable scratch directory used for temporary operations.
  Future<String> tempPath();
}
