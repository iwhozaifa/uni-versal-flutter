import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app.dart';
import 'core/theme/app_theme.dart';
import 'core/widgets/empty_state.dart';

/// Keys come from `--dart-define-from-file=env.json` (see env.example.json).
const _supabaseUrl = String.fromEnvironment('SUPABASE_URL');

/// Accepts either the new publishable key or the legacy anon key.
const _supabaseKey = String.fromEnvironment(
  'SUPABASE_PUBLISHABLE_KEY',
  defaultValue: String.fromEnvironment('SUPABASE_ANON_KEY'),
);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  if (_supabaseUrl.isEmpty || _supabaseKey.isEmpty) {
    runApp(const _MissingConfigApp());
    return;
  }

  await Supabase.initialize(url: _supabaseUrl, publishableKey: _supabaseKey);
  runApp(const UniversalApp());
}

/// Shown when the app was started without Supabase keys, instead of crashing.
class _MissingConfigApp extends StatelessWidget {
  const _MissingConfigApp();

  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: AppTheme.build(Brightness.light),
    darkTheme: AppTheme.build(Brightness.dark),
    home: const Scaffold(
      body: SafeArea(
        child: EmptyState(
          glyph: '?',
          kicker: 'Setup needed',
          title: 'Uni-versal has no Supabase keys.',
          body:
              'Copy env.example.json to env.json, fill in SUPABASE_URL and SUPABASE_ANON_KEY, '
              'then run:\n\nflutter run --dart-define-from-file=env.json',
        ),
      ),
    ),
  );
}
