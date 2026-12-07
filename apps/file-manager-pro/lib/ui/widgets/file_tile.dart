import 'dart:io';

import 'package:flutter/material.dart';

import '../../core/utils/formatters.dart';
import '../../domain/entities/file_system_node.dart';
import 'file_type.dart';

class FileTile extends StatelessWidget {
  const FileTile({
    super.key,
    required this.node,
    required this.selected,
    required this.selectionActive,
    required this.onOpen,
    required this.onToggleSelect,
    required this.onMenu,
    this.thumbnailEnabled = true,
  });

  final FileSystemNode node;
  final bool selected;
  final bool selectionActive;
  final VoidCallback onOpen;
  final VoidCallback onToggleSelect;
  final void Function(Rect tileBounds) onMenu;
  final bool thumbnailEnabled;

  @override
  Widget build(BuildContext context) {
    final subtitleParts = <String>[
      if (!node.isDirectory) humanFileSize(node.size),
      formatModified(node.modified,
          locale: Localizations.localeOf(context).languageCode),
    ];

    return Tooltip(
      message: node.name,
      waitDuration: const Duration(milliseconds: 600),
      child: Builder(
        builder: (tileContext) => InkWell(
          onTap: onOpen,
          onLongPress: onToggleSelect,
          onSecondaryTapUp: (details) => onMenu(Rect.fromLTWH(
              details.globalPosition.dx, details.globalPosition.dy, 1, 1)),
          child: Container(
            color: selected
                ? Theme.of(context)
                    .colorScheme
                    .primaryContainer
                    .withValues(alpha: 0.45)
                : null,
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Row(
              children: [
                if (selectionActive || selected)
                  Checkbox(value: selected, onChanged: (_) => onToggleSelect()),
                _LeadingWidget(node: node, enabled: thumbnailEnabled),
                const SizedBox(width: 4),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        node.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w500),
                      ),
                      Text(
                        subtitleParts.join('  •  '),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                if (node.hidden)
                  Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: Icon(Icons.visibility_off_outlined,
                        size: 14, color: Theme.of(context).hintColor),
                  ),
                IconButton(
                  icon: const Icon(Icons.more_vert, size: 20),
                  onPressed: () {
                    final box = tileContext.findRenderObject()! as RenderBox;
                    onMenu(box.localToGlobal(Offset.zero) & box.size);
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _LeadingWidget extends StatelessWidget {
  const _LeadingWidget({required this.node, required this.enabled});

  final FileSystemNode node;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final ext = node.extension;
    Widget content;
    if (enabled &&
        !node.isDirectory &&
        !node.isVirtual &&
        imageExtensions.contains(ext) &&
        node.size < 8 * 1024 * 1024) {
      content = ClipRRect(
        borderRadius: BorderRadius.circular(6),
        child: Image.file(
          File(node.path),
          width: 44,
          height: 44,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => Icon(iconForNode(node), size: 30),
        ),
      );
    } else {
      content = Icon(
        iconForNode(node),
        size: 30,
        color: node.isDirectory
            ? Theme.of(context).colorScheme.primary
            : Theme.of(context).colorScheme.secondary,
      );
    }
    return SizedBox(width: 48, height: 48, child: Center(child: content));
  }
}
