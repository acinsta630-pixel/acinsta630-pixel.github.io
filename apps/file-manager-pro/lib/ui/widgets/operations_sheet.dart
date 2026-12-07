import 'package:flutter/material.dart';
import 'package:file_manager_pro/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/entities/file_system_node.dart';
import '../../state/operations_controller.dart';

/// Bottom sheet listing queued/running/finished operations with progress.
class OperationsSheet extends ConsumerWidget {
  const OperationsSheet({super.key});

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (_) => const OperationsSheet(),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final items = ref.watch(operationsProvider);

    return SafeArea(
      child: SizedBox(
        height: 360,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  Text(l10n.operations,
                      style: Theme.of(context).textTheme.titleMedium),
                  const Spacer(),
                  TextButton(
                    onPressed: () => ref
                        .read(operationsProvider.notifier)
                        .clearFinished(),
                    child: Text(l10n.clearSelection),
                  ),
                ],
              ),
            ),
            const Divider(),
            Expanded(
              child: items.isEmpty
                  ? Center(child: Text(l10n.noOperations))
                  : ListView.builder(
                      itemCount: items.length,
                      itemBuilder: (context, index) =>
                          _OperationTile(item: items[index]),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OperationTile extends StatelessWidget {
  const _OperationTile({required this.item});

  final OperationItem item;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final kindLabel = switch (item.kind) {
      FileOpKind.copy => l10n.copying,
      FileOpKind.move => l10n.moving,
      FileOpKind.delete => l10n.deleting,
      FileOpKind.compress => l10n.compressing,
      FileOpKind.extract => l10n.extracting,
    };
    final statusLabel = switch (item.status) {
      OperationStatus.queued => l10n.queued,
      OperationStatus.running => l10n.running,
      OperationStatus.done => l10n.done,
      OperationStatus.failed => l10n.failed,
    };
    final color = switch (item.status) {
      OperationStatus.done => Colors.green,
      OperationStatus.failed => Theme.of(context).colorScheme.error,
      _ => Theme.of(context).colorScheme.primary,
    };

    return ListTile(
      leading: Icon(_icon, color: color),
      title: Text(kindLabel, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (item.detail.isNotEmpty)
            Text(
              item.detail,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          if (item.status == OperationStatus.running ||
              item.status == OperationStatus.done)
            LinearProgressIndicator(value: item.progress.value),
          if (item.error != null)
            Text(
              item.error!,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
        ],
      ),
      trailing: Text(statusLabel,
          style: TextStyle(color: color, fontWeight: FontWeight.w600)),
    );
  }

  IconData get _icon => switch (item.kind) {
        FileOpKind.copy => Icons.copy,
        FileOpKind.move => Icons.drive_file_move_outline,
        FileOpKind.delete => Icons.delete_outline,
        FileOpKind.compress => Icons.folder_zip_outlined,
        FileOpKind.extract => Icons.unarchive_outlined,
      };
}
