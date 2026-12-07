import 'package:file_manager_pro/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/entities/file_system_node.dart';
import '../../state/operations_controller.dart';
import '../../state/providers.dart';

Future<String?> showNameDialog(
  BuildContext context, {
  required String title,
  required String label,
  String initial = '',
  String suffix = '',
}) {
  final controller = TextEditingController(text: initial);
  return showDialog<String>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title),
      content: TextField(
        controller: controller,
        autofocus: true,
        decoration: InputDecoration(
          labelText: label,
          suffixText: suffix.isEmpty ? null : suffix,
          border: const OutlineInputBorder(),
        ),
        onSubmitted: (value) => Navigator.of(context)
            .pop(value.trim().isEmpty ? null : value.trim()),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(AppLocalizations.of(context)!.cancel),
        ),
        FilledButton(
          onPressed: () {
            final value = controller.text.trim();
            Navigator.of(context).pop(value.isEmpty ? null : value);
          },
          child: Text(AppLocalizations.of(context)!.ok),
        ),
      ],
    ),
  );
}

Future<void> confirmAndDelete(
  BuildContext context,
  WidgetRef ref,
  int paneId,
  List<FileSystemNode> nodes,
) async {
  final l10n = AppLocalizations.of(context)!;
  final repository = ref.read(repositoryProvider);
  final trashSupported = repository.supportsTrash;

  final result = await showDialog<(bool, bool)>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(l10n.confirmDeleteTitle),
      content: Text(l10n.confirmDeleteBody(nodes.length)),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.cancel),
        ),
        if (trashSupported)
          FilledButton.tonalIcon(
            onPressed: () => Navigator.of(context).pop((true, true)),
            icon: const Icon(Icons.delete_outline),
            label: Text(l10n.deleteToTrash),
          ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop((true, false)),
          child: Text(l10n.deletePermanently),
        ),
      ],
    ),
  );

  if (result == null || !result.$1 || !context.mounted) return;
  await ref.read(operationsProvider.notifier).runDelete(
        paths: nodes.map((node) => node.path).toList(),
        toTrash: trashSupported && result.$2,
      );
  ref.read(selectionProvider(paneId).notifier).clear();
}
