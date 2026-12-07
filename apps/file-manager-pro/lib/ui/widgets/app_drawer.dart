import 'package:flutter/material.dart';
import 'package:file_manager_pro/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/utils/formatters.dart';
import '../../state/browse_controller.dart';
import '../../state/providers.dart';
import 'search_sheet.dart';

/// Navigation drawer: search entry, storage roots, bookmarks and recents.
class AppDrawer extends ConsumerWidget {
  const AppDrawer({super.key, required this.paneId});

  final int paneId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final bookmarks = ref.watch(bookmarksProvider);
    final recents = ref.watch(recentsProvider);
    final roots = ref.watch(browseProvider(paneId)).roots;

    void navigate(String path) {
      ref.read(browseProvider(paneId).notifier).open(path);
      Navigator.of(context).pop();
    }

    return Drawer(
      child: SafeArea(
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                l10n.appName,
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ),
            const Divider(),
            ListTile(
              leading: const Icon(Icons.search),
              title: Text(l10n.search),
              onTap: () {
                Navigator.of(context).pop();
                SearchSheet.show(context, paneId);
              },
            ),
            const Divider(),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Text(l10n.storage,
                  style: Theme.of(context).textTheme.labelLarge),
            ),
            for (final root in roots)
              ListTile(
                leading: const Icon(Icons.storage_outlined),
                title: Text(root.name),
                subtitle: root.totalBytes == null
                    ? null
                    : Row(
                        children: [
                          Expanded(
                            child: LinearProgressIndicator(
                              value: root.usageRatio,
                              minHeight: 4,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            '${humanFileSize(root.freeBytes ?? 0)} / ${humanFileSize(root.totalBytes ?? 0)}',
                            style: Theme.of(context).textTheme.labelSmall,
                          ),
                        ],
                      ),
                onTap: () => navigate(root.path),
              ),
            const Divider(),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Text(l10n.bookmarks,
                  style: Theme.of(context).textTheme.labelLarge),
            ),
            if (bookmarks.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 16),
                child: Text('—'),
              ),
            for (final path in bookmarks)
              ListTile(
                leading: const Icon(Icons.star),
                title: Text(
                  path,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                trailing: IconButton(
                  icon: const Icon(Icons.close, size: 18),
                  onPressed: () =>
                      ref.read(bookmarksProvider.notifier).remove(path),
                ),
                onTap: () => navigate(path),
              ),
            const Divider(),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Text(l10n.recents,
                  style: Theme.of(context).textTheme.labelLarge),
            ),
            if (recents.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 16),
                child: Text('—'),
              ),
            for (final path in recents)
              ListTile(
                leading: const Icon(Icons.history),
                title: Text(
                  path,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                onTap: () => navigate(path),
              ),
          ],
        ),
      ),
    );
  }
}
