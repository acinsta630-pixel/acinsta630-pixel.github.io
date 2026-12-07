import 'dart:ffi';


import 'package:ffi/ffi.dart';
import 'package:win32/win32.dart';

import '../../domain/entities/file_system_node.dart';
import '../local/local_file_repository.dart';

/// Windows adapter: real drive enumeration via GetLogicalDrives /
/// GetDiskFreeSpaceExW and deletion into the Recycle Bin via
/// SHFileOperation. Everything else is inherited from the dart:io adapter.
class WindowsFileRepository extends LocalFileRepository {
  const WindowsFileRepository();

  @override
  bool get supportsTrash => true;

  @override
  Future<List<DriveInfo>> listRoots() async {
    final mask = GetLogicalDrives();
    final drives = <DriveInfo>[];
    for (var bit = 0; bit < 26; bit++) {
      if ((mask >> bit) & 1 == 0) continue;
      final letter = String.fromCharCode(65 + bit);
      final root = '$letter:\\';
      final type = GetDriveType(TEXT(root));
      if (type == DRIVE_UNKNOWN || type == DRIVE_NO_ROOT_DIR) continue;
      final sizes = _driveSize(root);
      drives.add(DriveInfo(
        path: root,
        name: type == DRIVE_REMOVABLE
            ? '$letter: (removable)'
            : type == DRIVE_CDROM
                ? '$letter: (optical)'
                : type == DRIVE_REMOTE
                    ? '$letter: (network)'
                    : '$letter: (local)',
        totalBytes: sizes.$1,
        freeBytes: sizes.$2,
      ));
    }
    return drives;
  }

  (int?, int?) _driveSize(String root) {
    final rootPtr = TEXT(root);
    final free = calloc<Uint64>();
    final total = calloc<Uint64>();
    final totalFree = calloc<Uint64>();
    try {
      final ok = GetDiskFreeSpaceEx(rootPtr, free, total, totalFree);
      if (ok == 0) return (null, null);
      return (total.value, free.value);
    } finally {
      calloc.free(rootPtr);
      calloc.free(free);
      calloc.free(total);
      calloc.free(totalFree);
    }
  }

  @override
  Future<void> delete(
    List<String> paths, {
    bool toTrash = true,
    void Function(int done, int total)? onProgress,
  }) async {
    if (!toTrash) {
      await super.delete(paths, toTrash: false, onProgress: onProgress);
      return;
    }
    final from = paths.map((path) => '$path\x00').join() + '\x00';
    final fromPtr = TEXT(from);
    final op = calloc<SHFILEOPSTRUCT>();
    try {
      op.ref
        ..hwnd = NULL
        ..wFunc = FO_DELETE
        ..pFrom = fromPtr
        ..pTo = nullptr
        ..fFlags = FOF_ALLOWUNDO | FOF_NOCONFIRMATION | FOF_SILENT;
      final rc = SHFileOperation(op);
      if (rc != 0) {
        throw FileSystemException('Recycle Bin delete failed', rc);
      }
      onProgress?.call(paths.length, paths.length);
    } finally {
      calloc.free(op);
      calloc.free(fromPtr);
    }
  }

  @override
  Future<void> openWithSystem(String path) async {
    final ptr = TEXT(path);
    try {
      final rc = ShellExecute(
        NULL,
        TEXT('open'),
        ptr,
        nullptr,
        nullptr,
        SW_SHOWNORMAL,
      );
      if (rc <= 32) {
        throw FileSystemException('ShellExecute failed', rc);
      }
    } finally {
      calloc.free(ptr);
    }
  }
}
