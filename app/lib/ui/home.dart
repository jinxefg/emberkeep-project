import 'package:flutter/material.dart';

import '../store/store.dart';
import '../sync/sync_service.dart';
import '../theme.dart';
import 'account_screen.dart';
import 'badday_screen.dart';
import 'capture.dart';
import 'embers_screen.dart';
import 'stats_screen.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key, required this.store, this.sync});

  final EmberStore store;
  final SyncService? sync;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.store,
      builder: (context, _) => Scaffold(
        body: HearthBackground(
          child: IndexedStack(
            index: _tab,
            children: [
              EmbersScreen(store: widget.store),
              BadDayScreen(store: widget.store),
              StatsScreen(store: widget.store),
              AccountScreen(sync: widget.sync),
            ],
          ),
        ),
        // The front door: logging a win is the one-tap default everywhere.
        floatingActionButton: _tab == 0
            ? FloatingActionButton.extended(
                onPressed: () => showCaptureSheet(context, widget.store),
                icon: const Icon(Icons.add),
                label: const Text('Log a win'),
              )
            : null,
        bottomNavigationBar: NavigationBar(
          selectedIndex: _tab,
          onDestinationSelected: (i) => setState(() => _tab = i),
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.local_fire_department_outlined),
              selectedIcon: Icon(Icons.local_fire_department),
              label: 'Embers',
            ),
            NavigationDestination(
              icon: Icon(Icons.nightlight_outlined),
              selectedIcon: Icon(Icons.nightlight),
              label: 'Bad day',
            ),
            NavigationDestination(
              icon: Icon(Icons.auto_graph_outlined),
              selectedIcon: Icon(Icons.auto_graph),
              label: 'Record',
            ),
            NavigationDestination(
              icon: Icon(Icons.person_outline),
              selectedIcon: Icon(Icons.person),
              label: 'Account',
            ),
          ],
        ),
      ),
    );
  }
}
