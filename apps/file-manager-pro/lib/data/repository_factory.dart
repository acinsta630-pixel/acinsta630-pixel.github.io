import 'dart:io';

import '../domain/repositories/file_system_repository.dart';
import 'android/android_file_repository.dart';
import 'local/local_file_repository.dart';
import 'windows/windows_file_repository.dart';

/// Single place where the platform adapter is chosen. Everything upstream
/// depends on [FileSystemRepository] only.
FileSystemRepository createRepository() {
  if (Platform.isWindows) return const WindowsFileRepository();
  if (Platform.isAndroid) return AndroidFileRepository();
  return const LocalFileRepository();
}
