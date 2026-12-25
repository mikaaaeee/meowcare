import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'config/secrets.dart';
import 'screens/auth_gate.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Supabase.initialize(
    url: supabaseUrl,
    publishableKey: supabasePublishableKey,
  );

  runApp(const MeowCareApp());
}

class MeowCareApp extends StatelessWidget {
  const MeowCareApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'MeowCare',
      debugShowCheckedModeBanner: false,
      // Pink glass theme (see lib/theme/app_theme.dart)
      theme: AppTheme.light,
      // AuthGate decides which screen to show: login, choose role, or home.
      home: const AuthGate(),
    );
  }
}
