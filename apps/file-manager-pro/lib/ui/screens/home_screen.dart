import 'package:flutter/material.dart';
import 'package:file_manager_pro/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../state/operations_controller.dart';

import '../widgets/app_drawer.dart';
import '../widgets/browser_pane.dart';
import '../widgets/operations_sheet.dart';
import '../widgets/search_sheet.dart';

/// Adaptive shell: two synchronized panes on wide screens (desktop), a single
/// pane with drawer navigation on narrow screens (phone).
class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  bool _dualPane = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _dualPane = MediaQuery.of(context).size.width >= 1000;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final operations = ref.watch(operationsProvider);
    final activeOperations = operations
        .where((item) =>
            item.status == OperationStatus.running ||
            item.status == OperationStatus.queued)
        .length;

    final wide = MediaQuery.of(context).size.width >= 1000;

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.appName),
        actions: [
          if (wide)
            IconButton(
              icon: Icon(_dualPane ? Icons.view_column : Icons.view_day),
              tooltip: l10n.dualPane,
              onPressed: () => setState(() => _dualPane = !_dualPane),
            ),
          IconButton(
            icon: const Icon(Icons.search),
            tooltip: l10n.search,
            onPressed: () => SearchSheet.show(context, 0),
          ),
          Stack(
            alignment: Alignment.center,
            children: [
              IconButton(
                icon: const Icon(Icons.fact_check_outlined),
                tooltip: l10n.operations,
                onPressed: () => OperationsSheet.show(context),
              ),
              if (activeOperations > 0)
                Positioned(
                  top: 8,
                  right: 8,
                  child: Badge(label: Text('$activeOperations')),
                ),
            ],
          ),
          const SizedBox(width: 8),
        ],
      ),
      drawer: AppDrawer(paneId: 0),
      body: _dualPane
          ? const Row(
              children: [
                Expanded(child: BrowserPane(paneId: 0)),
                VerticalDivider(width: 1),
                Expanded(child: BrowserPane(paneId: 1)),
              ],
            )
          : const BrowserPane(paneId: 0),
    );
  }
}
