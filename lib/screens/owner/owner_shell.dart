import 'package:material_ui/material_ui.dart';

import '../common/coming_soon_screen.dart';
import '../common/profile_screen.dart';
import 'my_cats_screen.dart';

/// The owner's main screen with the bottom navigation bar:
/// Find · Bookings · My cats · Profile
class OwnerShell extends StatefulWidget {
  const OwnerShell({super.key});

  @override
  State<OwnerShell> createState() => _OwnerShellState();
}

class _OwnerShellState extends State<OwnerShell> {
  // Start on "My cats" for now, since it is the first tab that works.
  int _index = 2;

  static const _tabs = <Widget>[
    ComingSoonScreen(
      title: 'Find a sitter',
      icon: Icons.search,
      message: 'Sitter search is coming soon.',
    ),
    ComingSoonScreen(
      title: 'My bookings',
      icon: Icons.event_note,
      message: 'Your bookings will show up here.',
    ),
    MyCatsScreen(),
    ProfileScreen(role: 'owner'),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // IndexedStack keeps each tab's state when you switch tabs.
      body: IndexedStack(index: _index, children: _tabs),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.search), label: 'Find'),
          NavigationDestination(
            icon: Icon(Icons.event_note_outlined),
            selectedIcon: Icon(Icons.event_note),
            label: 'Bookings',
          ),
          NavigationDestination(
            icon: Icon(Icons.pets_outlined),
            selectedIcon: Icon(Icons.pets),
            label: 'My cats',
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
