import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/widgets/editorial.dart';

/// Shared frame for login / sign-up: masthead, big serif line, then the form.
class AuthLayout extends StatelessWidget {
  const AuthLayout({
    super.key,
    required this.kicker,
    required this.headline,
    required this.italic,
    required this.children,
    this.note,
  });

  final String kicker;

  /// Roman part of the headline, followed by [italic] in italics.
  final String headline;
  final String italic;
  final String? note;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final pal = Palette.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text.rich(
          TextSpan(
            children: [
              const TextSpan(text: 'Uni'),
              TextSpan(
                text: '—',
                style: TextStyle(color: pal.accent),
              ),
              const TextSpan(text: 'versal'),
            ],
          ),
        ),
      ),
      body: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(Space.gutter, Space.l, Space.gutter, Space.xl),
          children: [
            StaggerIn(index: 0, child: Kicker(kicker, dot: true)),
            const SizedBox(height: Space.m),
            StaggerIn(
              index: 1,
              child: Text.rich(
                TextSpan(
                  children: [
                    TextSpan(text: headline),
                    TextSpan(
                      text: italic,
                      style: TextStyle(fontStyle: FontStyle.italic, color: pal.accent),
                    ),
                  ],
                ),
                style: t.displayMedium,
              ),
            ),
            if (note != null) ...[
              const SizedBox(height: Space.m),
              StaggerIn(index: 2, child: Text(note!, style: t.bodyMedium)),
            ],
            const SizedBox(height: Space.xl - 8),
            const Rule(),
            const SizedBox(height: Space.l),
            ...children,
          ],
        ),
      ),
    );
  }
}

abstract final class Validators {
  static final _email = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  static String? email(String? v) {
    final s = v?.trim() ?? '';
    if (s.isEmpty) return 'Enter your email';
    if (!_email.hasMatch(s)) return 'That doesn\'t look like an email';
    return null;
  }

  static String? password(String? v) {
    if (v == null || v.isEmpty) return 'Enter a password';
    if (v.length < 8) return 'Use at least 8 characters';
    return null;
  }

  static String? required(String? v, [String what = 'This field']) =>
      (v == null || v.trim().isEmpty) ? '$what is required' : null;
}
