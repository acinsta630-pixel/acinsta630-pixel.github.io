enum FsNodeType { directory, file, other }

enum SortField { name, size, modified, type }

enum SortOrder { ascending, descending }

class FileSystemNode {
  const FileSystemNode({
    required this.path,
    required this.name,
    required this.type,
    this.size = 0,
    this.modified,
    this.hidden = false,
  });

  final String path;
  final String name;
  final FsNodeType type;
  final int size;
  final DateTime? modified;
  final bool hidden;

  bool get isDirectory => type == FsNodeType.directory;

  bool get isVirtual => path.startsWith('content://');

  String get extension {
    if (isDirectory) return '';
    final dot = name.lastIndexOf('.');
    if (dot <= 0 || dot == name.length - 1) return '';
    return name.substring(dot + 1).toLowerCase();
  }

  FileSystemNode copyWith({
    String? path,
    String? name,
    FsNodeType? type,
    int? size,
    DateTime? modified,
    bool? hidden,
  }) {
    return FileSystemNode(
      path: path ?? this.path,
      name: name ?? this.name,
      type: type ?? this.type,
      size: size ?? this.size,
      modified: modified ?? this.modified,
      hidden: hidden ?? this.hidden,
    );
  }

  @override
  bool operator ==(Object other) => other is FileSystemNode && other.path == path;

  @override
  int get hashCode => path.hashCode;

  @override
  String toString() => 'FileSystemNode($path)';
}

class DriveInfo {
  const DriveInfo({
    required this.path,
    required this.name,
    this.totalBytes,
    this.freeBytes,
  });

  final String path;
  final String name;
  final int? totalBytes;
  final int? freeBytes;

  double? get usageRatio {
    if (totalBytes == null || totalBytes == 0 || freeBytes == null) return null;
    return 1 - freeBytes! / totalBytes!;
  }
}

enum FileOpKind { copy, move, delete, compress, extract }

enum FileOpStatus { queued, running, done, failed }

class FileProgress {
  const FileProgress({
    required this.kind,
    this.currentPath = '',
    this.filesDone = 0,
    this.filesTotal = 0,
    this.bytesDone = 0,
    this.bytesTotal = 0,
  });

  final FileOpKind kind;
  final String currentPath;
  final int filesDone;
  final int filesTotal;
  final int bytesDone;
  final int bytesTotal;

  double get value {
    if (filesTotal > 0) return filesDone / filesTotal;
    if (bytesTotal > 0) return bytesDone / bytesTotal;
    return 0;
  }

  FileProgress copyWith({
    String? currentPath,
    int? filesDone,
    int? filesTotal,
    int? bytesDone,
    int? bytesTotal,
  }) {
    return FileProgress(
      kind: kind,
      currentPath: currentPath ?? this.currentPath,
      filesDone: filesDone ?? this.filesDone,
      filesTotal: filesTotal ?? this.filesTotal,
      bytesDone: bytesDone ?? this.bytesDone,
      bytesTotal: bytesTotal ?? this.bytesTotal,
    );
  }
}

class FileSystemException implements Exception {
  const FileSystemException(this.message, [this.cause]);

  final String message;
  final Object? cause;

  @override
  String toString() =>
      'FileSystemException: $message${cause == null ? '' : ' ($cause)'}';
}
