import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app.dart';

/// Keys come from `--dart-define-from-file=env.json` (see env.example.json).
const _url = String.fromEnvironment('SUPABASE_URL');
const _key = String.fromEnvironment('SUPABASE_ANON_KEY');

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (_url.isEmpty || _key.isEmpty) {
    runApp(
      const MaterialApp(
        home: Scaffold(body: Center(child: Text('Run with --dart-define-from-file=env.json'))),
      ),
    );
    return;
  }
  await Supabase.initialize(url: _url, publishableKey: _key);
  runApp(UniversalApp(await SharedPreferences.getInstance()));
}
