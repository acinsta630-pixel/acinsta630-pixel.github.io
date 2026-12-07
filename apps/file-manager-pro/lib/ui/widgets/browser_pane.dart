import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:file_manager_pro/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;

import '../../domain/entities/file_system_node.dart';
import '../../state/browse_controller.dart';
import '../../state/operations_controller.dart';
import '../../state/clipboard_provider.dart';
import '../../state/providers.dart';
import 'breadcrumbs.dart';
import 'dialogs.dart';
import 'file_tile.dart';
import 'file_type.dart';
import '../screens/preview_screen.dart';

class BrowserPane extends ConsumerWidget {
  const BrowserPane({super.key, required this.paneId});

  final int paneId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final state = ref.watch(browseProvider(paneId));
    final selection = ref.watch(selectionProvider(paneId));
    final clipboard = ref.watch(clipboardProvider);

    return Column(
      children: [
        _Toolbar(paneId: paneId, state: state),
        Breadcrumbs(
          path: state.path,
          onSelect: (path) =>
              ref.read(browseProvider(paneId).notifier).open(path),
        ),
        Expanded(
          child: state.loading
              ? const Center(child: CircularProgressIndicator())
              : state.error != null
                  ? _ErrorView(
                      message: l10n.errorLoading,
                      onRetry: () =>
                          ref.read(browseProvider(paneId).notifier).refresh(),
                    )
                  : state.entries.isEmpty
                      ? Center(child: Text(l10n.emptyFolder))
                      : _EntryList(paneId: paneId, state: state),
        ),
        if (selection.isNotEmpty)
          _SelectionBar(paneId: paneId, selection: selection, state: state),
        if (!clipboard.isEmpty) _PasteBar(paneId: paneId, clipboard: clipboard),
      ],
    );
  }
}

class _Toolbar extends ConsumerWidget {
  const _Toolbar({required this.paneId, required this.state});

  final int paneId;
  final BrowseState state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final controller = ref.read(browseProvider(paneId).notifier);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
      child: Wrap(
        spacing: 0,
        children: [
          IconButton(
            icon: const Icon(Icons.arrow_back),
            onPressed: state.canGoBack ? controller.back : null,
          ),
          IconButton(
            icon: const Icon(Icons.arrow_forward),
            onPressed: state.canGoForward ? controller.forward : null,
          ),
          IconButton(
            icon: const Icon(Icons.arrow_upward),
            onPressed: state.canGoUp ? controller.up : null,
            tooltip: l10n.up,
          ),
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: controller.refresh,
            tooltip: l10n.refresh,
          ),
          IconButton(
            icon: const Icon(Icons.create_new_folder_outlined),
            onPressed: () async {
              final name = await showNameDialog(
                context,
                title: l10n.newFolder,
                label: l10n.folderName,
              );
              if (name != null && name.isNotEmpty) {
                await controller.createDirectory(name);
              }
            },
            tooltip: l10n.newFolder,
          ),
          PopupMenuButton<SortField>(
            icon: const Icon(Icons.sort),
            tooltip: l10n.sortBy,
            onSelected: controller.setSort,
            initialValue: state.sortField,
            itemBuilder: (context) => [
              for (final field in SortField.values)
                CheckedPopupMenuItem(
                  value: field,
                  checked: field == state.sortField,
                  child: Text(_sortLabel(l10n, field)),
                ),
            ],
          ),
          IconButton(
            icon: Icon(
                state.showHidden ? Icons.visibility : Icons.visibility_off),
            onPressed: controller.toggleHidden,
            tooltip: l10n.showHidden,
          ),
          PopupMenuButton<String>(
            icon: const Icon(Icons.language),
            tooltip: l10n.language,
            onSelected: (code) =>
                ref.read(settingsProvider.notifier).setLocale(code),
            itemBuilder: (context) => [
              PopupMenuItem(value: 'en', child: Text(l10n.english)),
              PopupMenuItem(value: 'fa', child: Text(l10n.persian)),
            ],
          ),
          IconButton(
            icon: const Icon(Icons.brightness_6_outlined),
            onPressed: () =>
                ref.read(settingsProvider.notifier).toggleTheme(),
            tooltip: l10n.theme,
          ),
          IconButton(
            icon: Icon(state.path.isNotEmpty &&
                    ref.watch(bookmarksProvider).contains(state.path)
                ? Icons.star
                : Icons.star_border),
            onPressed: () =>
                ref.read(bookmarksProvider.notifier).toggle(state.path),
            tooltip: l10n.addToBookmarks,
          ),
        ],
      ),
    );
  }

  String _sortLabel(AppLocalizations l10n, SortField field) {
    return switch (field) {
      SortField.name => l10n.name,
      SortField.size => l10n.size,
      SortField.modified => l10n.date,
      SortField.type => l10n.type,
    };
  }
}

class _ErrorView extends StatelessWidget {
  const _ErrorView({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.error_outline, size: 40),
          const SizedBox(height: 8),
          Text(message),
          TextButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh),
            label: const Text('↻'),
          ),
        ],
      ),
    );
  }
}

class _EntryList extends ConsumerWidget {
  const _EntryList({required this.paneId, required this.state});

  final int paneId;
  final BrowseState state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final entries = state.sortedEntries;
    final selection = ref.watch(selectionProvider(paneId));
    return ListView.builder(
      itemCount: entries.length,
      itemExtent: 56,
      itemBuilder: (context, index) {
        final node = entries[index];
        return FileTile(
          node: node,
          selected: selection.contains(node.path),
          selectionActive: selection.isNotEmpty,
          onOpen: () => _open(context, ref, node),
          onToggleSelect: () =>
              ref.read(selectionProvider(paneId).notifier).toggle(node.path),
          onMenu: (bounds) => _showEntryMenu(context, ref, node, bounds),
        );
      },
    );
  }

  void _open(BuildContext context, WidgetRef ref, FileSystemNode node) {
    if (node.isDirectory) {
      ref.read(browseProvider(paneId).notifier).open(node.path);
      ref.read(selectionProvider(paneId).notifier).clear();
    } else {
      ref.read(recentsProvider.notifier).add(node.path);
      Navigator.of(context).push(PreviewScreen.route(node));
    }
  }

  void _showEntryMenu(
    BuildContext context,
    WidgetRef ref,
    FileSystemNode node,
    Rect bounds,
  ) {
    final l10n = AppLocalizations.of(context)!;
    showMenu<String>(
      context: context,
      position: RelativeRect.fromLTRB(
          bounds.left, bounds.top, bounds.left + 1, bounds.top + 1),
      items: [
        PopupMenuItem(value: 'open', child: Text(l10n.openWithSystem)),
        PopupMenuItem(value: 'rename', child: Text(l10n.rename)),
        PopupMenuItem(value: 'delete', child: Text(l10n.delete)),
        PopupMenuItem(value: 'copyPath', child: Text(l10n.copyPath)),
      ],
    ).then((value) async {
      if (value == null || !context.mounted) return;
      switch (value) {
        case 'open':
          await ref.read(repositoryProvider).openWithSystem(node.path);
        case 'rename':
          final name = await showNameDialog(context,
              title: l10n.rename, label: l10n.newName, initial: node.name);
          if (name != null && name.isNotEmpty) {
            await ref
                .read(browseProvider(paneId).notifier)
                .rename(node.path, name);
          }
        case 'delete':
          await confirmAndDelete(context, ref, paneId, [node]);
        case 'copyPath':
          await Clipboard.setData(ClipboardData(text: node.path));
          if (context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(l10n.copiedPath),
                duration: const Duration(seconds: 1),
              ),
            );
          }
      }
    });
  }
}

class _SelectionBar extends ConsumerWidget {
  const _SelectionBar({
    required this.paneId,
    required this.selection,
    required this.state,
  });

  final int paneId;
  final Set<String> selection;
  final BrowseState state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final selectedNodes = [
      for (final node in state.entries) if (selection.contains(node.path)) node,
    ];
    final singleZip = selectedNodes.length == 1 &&
        archiveExtensions.contains(selectedNodes.first.extension);

    return Material(
      elevation: 4,
      color: Theme.of(context).colorScheme.surfaceContainer,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        child: Row(
          children: [
            Text(l10n.itemsSelected(selection.length)),
            const Spacer(),
            IconButton(
              icon: const Icon(Icons.select_all),
              tooltip: l10n.selectAll,
              onPressed: () => ref
                  .read(selectionProvider(paneId).notifier)
                  .selectAll(state.entries.map((e) => e.path)),
            ),
            IconButton(
              icon: const Icon(Icons.copy),
              tooltip: l10n.copy,
              onPressed: () {
                ref.read(clipboardProvider.notifier).copy(selection.toList());
                ref.read(selectionProvider(paneId).notifier).clear();
              },
            ),
            IconButton(
              icon: const Icon(Icons.content_cut),
              tooltip: l10n.cut,
              onPressed: () {
                ref.read(clipboardProvider.notifier).cut(selection.toList());
                ref.read(selectionProvider(paneId).notifier).clear();
              },
            ),
            if (singleZip)
              IconButton(
                icon: const Icon(Icons.unarchive_outlined),
                tooltip: l10n.extract,
                onPressed: () => _extract(context, ref, selectedNodes.first),
              ),
            IconButton(
              icon: const Icon(Icons.folder_zip_outlined),
              tooltip: l10n.compress,
              onPressed: () => _compress(context, ref, selectedNodes),
            ),
            IconButton(
              icon: const Icon(Icons.delete_outline),
              tooltip: l10n.delete,
              onPressed: () =>
                  confirmAndDelete(context, ref, paneId, selectedNodes),
            ),
            IconButton(
              icon: const Icon(Icons.close),
              tooltip: l10n.clearSelection,
              onPressed: () =>
                  ref.read(selectionProvider(paneId).notifier).clear(),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _compress(
    BuildContext context,
    WidgetRef ref,
    List<FileSystemNode> nodes,
  ) async {
    final l10n = AppLocalizations.of(context)!;
    final name = await showNameDialog(
      context,
      title: l10n.compress,
      label: l10n.archiveName,
      initial: 'archive',
      suffix: '.zip',
    );
    if (name == null || name.isEmpty) return;
    final zipPath = p.join(state.path, '$name.zip');
    await ref.read(operationsProvider.notifier).runCompress(
          sources: nodes.map((node) => node.path).toList(),
          outputZipPath: zipPath,
        );
    if (context.mounted) {
      ref.read(selectionProvider(paneId).notifier).clear();
    }
  }

  Future<void> _extract(
    BuildContext context,
    WidgetRef ref,
    FileSystemNode zipNode,
  ) async {
    final l10n = AppLocalizations.of(context)!;
    final base = p.basenameWithoutExtension(zipNode.name);
    final target = p.join(state.path, base);
    await ref.read(operationsProvider.notifier).runExtract(
          zipPath: zipNode.path,
          destinationDir: target,
        );
    if (context.mounted) {
      ref.read(selectionProvider(paneId).notifier).clear();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${l10n.extract}: $target'),
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }
}

class _PasteBar extends ConsumerWidget {
  const _PasteBar({required this.paneId, required this.clipboard});

  final int paneId;
  final ClipboardState clipboard;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    return Material(
      color: Theme.of(context).colorScheme.primaryContainer,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        child: Row(
          children: [
            Icon(clipboard.move ? Icons.content_cut : Icons.copy, size: 18),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                clipboard.paths.join(', '),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            FilledButton.tonalIcon(
              onPressed: () async {
                final destination = ref.read(browseProvider(paneId)).path;
                await ref.read(operationsProvider.notifier).runTransfer(
                      sources: clipboard.paths,
                      destination: destination,
                      move: clipboard.move,
                    );
                if (clipboard.move) {
                  ref.read(clipboardProvider.notifier).clear();
                }
                ref.read(selectionProvider(paneId).notifier).clear();
              },
              icon: const Icon(Icons.paste),
              label: Text(l10n.paste),
            ),
            IconButton(
              icon: const Icon(Icons.close),
              onPressed: () => ref.read(clipboardProvider.notifier).clear(),
            ),
          ],
        ),
      ),
    );
  }
}
