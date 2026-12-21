import 'package:material_ui/material_ui.dart';

import '../services/auth_service.dart';

/// Temporary home screen. We will replace this with
/// Owner Home (find a sitter) and Sitter Home (requests) next.
class HomePlaceholder extends StatelessWidget {
  const HomePlaceholder({super.key, required this.role});

  final String role;

  @override
  Widget build(BuildContext context) {
    final label = role == 'sitter' ? 'Sitter' : 'Pawrent';

    return Scaffold(
      appBar: AppBar(
        title: const Text('MeowCare'),
        actions: [
          TextButton(
            onPressed: AuthService.signOut,
            child: const Text('Log out'),
          ),
        ],
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.pets, size: 64),
              const SizedBox(height: 16),
              Text(
                'Logged in as $label 🐾',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 8),
              const Text(
                'Home screen coming next.',
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
