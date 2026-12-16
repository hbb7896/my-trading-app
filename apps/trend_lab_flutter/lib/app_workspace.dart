import 'package:flutter/material.dart';

import 'api.dart';
import 'app_theme.dart';
import 'main.dart' show JournalScreen;
import 'trading_master.dart';

/// Both workspaces use the same authenticated API and trade collection.
class AppWorkspace extends StatefulWidget {
  final TradingApi? api;
  const AppWorkspace({super.key, this.api});
  @override
  State<AppWorkspace> createState() => _AppWorkspaceState();
}

class _AppWorkspaceState extends State<AppWorkspace> {
  int selected = 1;
  @override
  Widget build(BuildContext context) => Scaffold(
    body: IndexedStack(
      index: selected,
      children: [
        JournalScreen(
          initialApi: widget.api,
          openMaster: () => setState(() => selected = 1),
        ),
        TradingMasterScreen(api: widget.api),
      ],
    ),
    bottomNavigationBar: DecoratedBox(
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: borderHairline)),
      ),
      child: NavigationBar(
        selectedIndex: selected,
        onDestinationSelected: (value) => setState(() => selected = value),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.show_chart_rounded),
            label: '트렌드랩',
          ),
          NavigationDestination(
            icon: Icon(Icons.space_dashboard_outlined),
            selectedIcon: Icon(Icons.space_dashboard),
            label: '트레이딩 마스터',
          ),
        ],
      ),
    ),
  );
}
