import 'package:intl/intl.dart';

import '../../domain/entities/file_system_node.dart';

String humanFileSize(int bytes) {
  if (bytes < 0) return '—';
  const units = ['B', 'KB', 'MB', 'GB', 'TB'];
  var value = bytes.toDouble();
  var unit = 0;
  while (value >= 1024 && unit < units.length - 1) {
    value /= 1024;
    unit++;
  }
  final text = value >= 100 || unit == 0
      ? value.toStringAsFixed(0)
      : value.toStringAsFixed(1);
  return '$text ${units[unit]}';
}

String formatModified(DateTime? time, {String? locale}) {
  if (time == null) return '—';
  final formatter = DateFormat.yMMMd(locale).add_jm();
  return formatter.format(time);
}

/// Directories first, then the chosen field, honoring [order].
List<FileSystemNode> sortNodes(
  List<FileSystemNode> nodes,
  SortField field,
  SortOrder order,
) {
  final sorted = List<FileSystemNode>.of(nodes);
  final flip = order == SortOrder.descending ? -1 : 1;
  int compare(FileSystemNode a, FileSystemNode b) {
    if (a.isDirectory != b.isDirectory) return a.isDirectory ? -1 : 1;
    final result = switch (field) {
      SortField.name =>
        _compareNatural(a.name.toLowerCase(), b.name.toLowerCase()),
      SortField.size => a.size.compareTo(b.size),
      SortField.modified =>
        (a.modified ?? DateTime.fromMillisecondsSinceEpoch(0)).compareTo(
            b.modified ?? DateTime.fromMillisecondsSinceEpoch(0)),
      SortField.type => a.extension.compareTo(b.extension) != 0
          ? a.extension.compareTo(b.extension)
          : a.name.toLowerCase().compareTo(b.name.toLowerCase()),
    };
    return result * flip;
  }

  sorted.sort(compare);
  return sorted;
}

/// Human-friendly ordering: numbers inside names compare numerically
/// (photo2 before photo10).
int _compareNatural(String a, String b) {
  var i = 0, j = 0;
  while (i < a.length && j < b.length) {
    final ca = a.codeUnitAt(i);
    final cb = b.codeUnitAt(j);
    final aDigit = _isDigit(ca);
    final bDigit = _isDigit(cb);
    if (aDigit && bDigit) {
      var ia = i;
      while (ia < a.length && _isDigit(a.codeUnitAt(ia))) {
        ia++;
      }
      var jb = j;
      while (jb < b.length && _isDigit(b.codeUnitAt(jb))) {
        jb++;
      }
      final na = int.tryParse(a.substring(i, ia)) ?? 0;
      final nb = int.tryParse(b.substring(j, jb)) ?? 0;
      if (na != nb) return na.compareTo(nb);
      i = ia;
      j = jb;
    } else {
      if (ca != cb) return ca.compareTo(cb);
      i++;
      j++;
    }
  }
  return (a.length - i).compareTo(b.length - j);
}

bool _isDigit(int code) => code >= 0x30 && code <= 0x39;
