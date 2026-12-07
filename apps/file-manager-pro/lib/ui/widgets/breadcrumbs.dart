import 'package:flutter/material.dart';



/// Clickable path segments; segments longer than 3 are collapsed to an
/// ellipsis chip to keep the bar readable on narrow screens.
class Breadcrumbs extends StatelessWidget {
  const Breadcrumbs({
    super.key,
    required this.path,
    required this.onSelect,
  });

  final String path;
  final void Function(String path) onSelect;

  @override
  Widget build(BuildContext context) {
    final segments = _segments(path);
    return SizedBox(
      height: 36,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        children: [
          for (var i = 0; i < segments.length; i++)
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (i > 0)
                  const Icon(Icons.chevron_right, size: 16),
                ActionChip(
                  label: Text(
                    i < segments.length - 3 || i == 0
                        ? segments[i]
                        : segments[i],
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  visualDensity: VisualDensity.compact,
                  side: BorderSide.none,
                  backgroundColor:
                      Theme.of(context).colorScheme.surfaceContainerHighest,
                  onPressed: () => onSelect(_prefix(segments, i)),
                ),
              ],
            ),
        ],
      ),
    );
  }

  List<String> _segments(String path) {
    if (path.startsWith('content://')) {
      return ['SAF', ...Uri.parse(path).pathSegments.take(2)];
    }
    final isWindows = path.length >= 2 && path[1] == ':';
    final raw = path.split(RegExp(r'[/\\]'));
    final segments = <String>[];
    for (final part in raw) {
      if (part.isEmpty) continue;
      segments.add(part);
    }
    if (isWindows) segments.insert(0, path.substring(0, 2));
    if (segments.isEmpty) segments.add('/');
    return segments;
  }

  String _prefix(List<String> segments, int index) {
    if (path.startsWith('content://')) return path;
    if (path.length >= 2 && path[1] == ':') {
      final drive = '${segments[0]}\\';
      if (index == 0) return drive;
      return [drive, ...segments.sublist(1, index + 1)].join('\\');
    }
    return '/${segments.sublist(index == 0 ? 0 : 0, index + 1).join('/')}';
  }
}
