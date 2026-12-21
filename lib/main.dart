import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Supabase.initialize(
    url: 'https://vgcytitjtakxznbnmfag.supabase.co',
    publishableKey: 'sb_publishable_MBN4Qgxz474FIBWCizrwEg_8jQwj6ON',
  );
  runApp(
    const MaterialApp(
      home: Scaffold(body: Center(child: Text('MeowCare connected 🐾'))),
    ),
  );
}
