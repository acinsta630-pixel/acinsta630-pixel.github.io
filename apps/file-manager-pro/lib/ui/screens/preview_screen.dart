import 'dart:io';

import 'package:flutter/material.dart';
import 'package:file_manager_pro/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/utils/formatters.dart';
import '../../domain/entities/file_system_node.dart';
import '../../domain/repositories/file_system_repository.dart';
import '../../state/providers.dart';
import '../widgets/file_type.dart';

/// Full-screen preview. Images render directly, text files stream the first
/// chunk, everything else shows metadata plus an "open with system" action.
class PreviewScreen extends ConsumerWidget {
  const PreviewScreen({super.key, required this.node});

  final FileSystemNode node;

  static Route<void> route(FileSystemNode node) =>
      MaterialPageRoute<void>(builder: (_) => PreviewScreen(node: node));

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final locale = Localizations.localeOf(context).languageCode;

    return Scaffold(
      appBar: AppBar(
        title: Text(node.name, maxLines: 1, overflow: TextOverflow.ellipsis),
        actions: [
          IconButton(
            icon: const Icon(Icons.open_in_new),
            tooltip: l10n.openWithSystem,
            onPressed: () async {
              try {
                await ref.read(repositoryProvider).openWithSystem(node.path);
              } catch (_) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(l10n.failed)),
                  );
                }
              }
            },
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(child: _buildBody(context, ref)),
          _MetaCard(node: node, locale: locale, l10n: l10n),
        ],
      ),
    );
  }

  Widget _buildBody(BuildContext context, WidgetRef ref) {
    final ext = node.extension;
    if (node.isVirtual) {
      return _UnsupportedView(
        message: AppLocalizations.of(context)!.previewNotSupported,
      );
    }
    if (imageExtensions.contains(ext)) {
      return InteractiveViewer(
        maxScale: 8,
        child: Center(
          child: Image.file(
            File(node.path),
            fit: BoxFit.contain,
            errorBuilder: (_, __, ___) => _UnsupportedView(
              message: AppLocalizations.of(context)!.previewNotSupported,
            ),
          ),
        ),
      );
    }
    if (textExtensions.contains(ext)) {
      return _TextPreview(
        path: node.path,
        repository: ref.read(repositoryProvider),
      );
    }
    return _UnsupportedView(
      message: AppLocalizations.of(context)!.previewNotSupported,
    );
  }
}

class _TextPreview extends StatefulWidget {
  const _TextPreview({required this.path, required this.repository});

  final String path;
  final FileSystemRepository repository;

  @override
  State<_TextPreview> createState() => _TextPreviewState();
}

class _TextPreviewState extends State<_TextPreview> {
  static const _maxBytes = 256 * 1024;

  String? _text;
  bool _truncated = false;
  Object? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final bytes = await widget.repository.readBytes(
        widget.path,
        maxBytes: _maxBytes,
      );
      setState(() {
        _text = String.fromCharCodes(bytes);
        _truncated = bytes.length >= _maxBytes;
      });
    } catch (error) {
      setState(() => _error = error);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_error != null) {
      return Center(child: Text('$_error'));
    }
    if (_text == null) {
      return const Center(child: CircularProgressIndicator());
    }
    return SingleChildScrollView(
      padding: const EdgeInsets.all(12),
      child: SizedBox(
        width: double.infinity,
        child: SelectableText(
          _truncated ? '$_text\n…' : _text!,
          style: const TextStyle(fontFamily: 'monospace', fontSize: 13),
        ),
      ),
    );
  }
}

class _UnsupportedView extends StatelessWidget {
  const _UnsupportedView({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.insert_drive_file_outlined,
              size: 64, color: Theme.of(context).colorScheme.outline),
          const SizedBox(height: 12),
          Text(message, textAlign: TextAlign.center),
        ],
      ),
    );
  }
}

class _MetaCard extends StatelessWidget {
  const _MetaCard({
    required this.node,
    required this.locale,
    required this.l10n,
  });

  final FileSystemNode node;
  final String locale;
  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      shape: const RoundedRectangleBorder(),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _row(
              l10n.type,
              node.isDirectory
                  ? l10n.folder
                  : (node.extension.isEmpty ? '—' : node.extension.toUpperCase()),
            ),
            if (!node.isDirectory) _row(l10n.size, humanFileSize(node.size)),
            _row(l10n.modified, formatModified(node.modified, locale: locale)),
            _row(l10n.path, node.path),
          ],
        ),
      ),
    );
  }

  Widget _row(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 90,
            child:
                Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
          ),
          Expanded(child: SelectableText(value)),
        ],
      ),
    );
  }
}
