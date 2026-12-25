import 'package:material_ui/material_ui.dart';

import '../services/auth_service.dart';

/// Asks "Log out of MeowCare?" first, so nobody logs out by accident.
Future<void> confirmAndSignOut(BuildContext context) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: const Text('Log out of MeowCare?'),
      content: const Text('You can log back in any time.'),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(false),
          child: const Text('Stay'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(dialogContext).pop(true),
          child: const Text('Log out'),
        ),
      ],
    ),
  );
  if (ok == true) await AuthService.signOut();
}
