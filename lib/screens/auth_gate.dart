import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../services/auth_service.dart';
import 'choose_role_screen.dart';
import 'login_screen.dart';
import 'owner/owner_shell.dart';
import 'sitter/sitter_shell.dart';

/// Not logged in        → LoginScreen
/// Logged in, no role   → ChooseRoleScreen
/// Logged in, has role  → Home
class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<AuthState>(
      stream: AuthService.authStateChanges,
      builder: (context, snapshot) {
        final session = AuthService.currentSession;

        if (session == null) {
          return const LoginScreen();
        }

        // The key makes RoleGate start fresh if a different user logs in.
        return RoleGate(key: ValueKey(session.user.id));
      },
    );
  }
}

class RoleGate extends StatefulWidget {
  const RoleGate({super.key});

  @override
  State<RoleGate> createState() => _RoleGateState();
}

class _RoleGateState extends State<RoleGate> {
  late Future<String?> _roleFuture = AuthService.fetchRole();

  void _reloadRole() {
    setState(() {
      _roleFuture = AuthService.fetchRole();
    });
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<String?>(
      future: _roleFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        if (snapshot.hasError) {
          return Scaffold(
            body: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      AuthService.friendlyError(snapshot.error!),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 16),
                    FilledButton(
                      onPressed: _reloadRole,
                      child: const Text('Try again'),
                    ),
                    TextButton(
                      onPressed: AuthService.signOut,
                      child: const Text('Log out'),
                    ),
                  ],
                ),
              ),
            ),
          );
        }

        final role = snapshot.data;
        if (role == null) {
          return ChooseRoleScreen(onRoleSaved: _reloadRole);
        }

        if (role == 'owner') {
          return const OwnerShell();
        }
        if (role == 'sitter') {
          return const SitterShell();
        }

        // 'admin' (or anything unexpected): admin works in the Supabase
        // dashboard for v1, so just offer a way to log out.
        return Scaffold(
          body: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('Signed in as $role. Use the Supabase dashboard for admin tasks.'),
                const SizedBox(height: 12),
                FilledButton(
                  onPressed: AuthService.signOut,
                  child: const Text('Log out'),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
