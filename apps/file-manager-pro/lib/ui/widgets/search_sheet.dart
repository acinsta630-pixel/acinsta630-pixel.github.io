import 'package:flutter/material.dart';
import 'package:file_manager_pro/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';


import '../../state/browse_controller.dart';
import '../../state/providers.dart';

/// Search overlay for one pane: queries the repository recursively and lists
/// matches; directories jump the pane to that folder.
class SearchSheet extends ConsumerStatefulWidget {
  const SearchSheet({super.key, required this.paneId});

  final int paneId;

  static Future<void> show(BuildContext context, int paneId) {
    return showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (_) => Padding(
        padding:
            EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
        child: SearchSheet(paneId: paneId),
      ),
    );
  }

  @override
  ConsumerState<SearchSheet> createState() => _SearchSheetState();
}

class _SearchSheetState extends ConsumerState<SearchSheet> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final search = ref.watch(searchProvider);

    return SafeArea(
      child: SizedBox(
        height: 480,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _controller,
                      autofocus: true,
                      decoration: InputDecoration(
                        hintText: l10n.searchHint,
                        prefixIcon: const Icon(Icons.search),
                        border: const OutlineInputBorder(),
                      ),
                      onSubmitted: (_) => _run(),
                    ),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(
                    onPressed: search.running ? null : _run,
                    child: Text(l10n.search),
                  ),
                ],
              ),
            ),
            const Divider(),
            Expanded(
              child: search.running
                  ? const Center(child: CircularProgressIndicator())
                  : search.error != null
                      ? Center(child: Text('${search.error}'))
                      : search.results.isEmpty
                          ? Center(
                              child: Text(search.hasQuery
                                  ? l10n.noResults
                                  : l10n.searchHint))
                          : ListView.builder(
                              itemCount: search.results.length,
                              itemExtent: 52,
                              itemBuilder: (context, index) {
                                final node = search.results[index];
                                return ListTile(
                                  dense: true,
                                  leading: Icon(
                                    node.isDirectory
                                        ? Icons.folder_outlined
                                        : Icons.insert_drive_file_outlined,
                                  ),
                                  title: Text(node.name,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis),
                                  subtitle: Text(
                                    node.path,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style:
                                        Theme.of(context).textTheme.bodySmall,
                                  ),
                                  onTap: () {
                                    if (node.isDirectory) {
                                      ref
                                          .read(browseProvider(widget.paneId)
                                              .notifier)
                                          .open(node.path);
                                    }
                                    Navigator.of(context).pop(node);
                                  },
                                );
                              },
                            ),
            ),
          ],
        ),
      ),
    );
  }

  void _run() {
    final root = ref.read(browseProvider(widget.paneId)).path;
    if (root.isEmpty) return;
    ref.read(searchProvider.notifier).setQuery(_controller.text);
    ref.read(searchProvider.notifier).run(root);
  }
}
