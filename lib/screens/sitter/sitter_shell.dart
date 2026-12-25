import 'package:material_ui/material_ui.dart';

import 'sitter_bookings_screen.dart';
import 'sitter_profile_tab.dart';

/// The sitter's main screen with the bottom navigation bar:
/// Requests · Schedule · Profile
class SitterShell extends StatefulWidget {
  const SitterShell({super.key});

  @override
  State<SitterShell> createState() => _SitterShellState();
}

class _SitterShellState extends State<SitterShell> {
  // Start on Requests: the first thing a sitter checks.
  int _index = 0;

  static const _tabs = <Widget>[
    SitterBookingsScreen(view: SitterBookingsView.requests),
    SitterBookingsScreen(view: SitterBookingsView.schedule),
    SitterProfileTab(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(index: _index, children: _tabs),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.inbox_outlined),
            selectedIcon: Icon(Icons.inbox),
            label: 'Requests',
          ),
          NavigationDestination(
            icon: Icon(Icons.calendar_month_outlined),
            selectedIcon: Icon(Icons.calendar_month),
            label: 'Schedule',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}
