import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';
import '../theme/tokens.dart';
import 'editorial.dart';

/// Written, designed empty/error state. Left-aligned, editorial — never a lone spinner.
class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.kicker,
    required this.title,
    this.body,
    this.action,
    this.secondary,
    this.glyph,
  });

  final String kicker;
  final String title;
  final String? body;
  final Widget? action;
  final Widget? secondary;

  /// A big typographic mark above the text, e.g. "∅" or "§".
  final String? glyph;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final pal = Palette.of(context);
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(Space.gutter + 8, Space.xl, Space.gutter + 8, Space.xl),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (glyph != null)
                Text(
                  glyph!,
                  style: t.displayLarge!.copyWith(
                    fontSize: 88,
                    color: pal.accent.withValues(alpha: 0.85),
                    fontStyle: FontStyle.italic,
                    height: 1,
                  ),
                ),
              if (glyph != null) const SizedBox(height: Space.m),
              Kicker(kicker, dot: true),
              const SizedBox(height: Space.s + 2),
              Text(title, style: t.headlineLarge),
              if (body != null) ...[const SizedBox(height: Space.s + 2), Text(body!, style: t.bodyMedium)],
              if (action != null) ...[const SizedBox(height: Space.l), action!],
              if (secondary != null) ...[const SizedBox(height: Space.s), secondary!],
            ],
          ),
        ),
      ),
    );
  }
}

/// True for socket / DNS / timeout failures.
bool isOfflineError(Object e) {
  final s = e.toString().toLowerCase();
  return s.contains('socketexception') ||
      s.contains('failed host lookup') ||
      s.contains('network is unreachable') ||
      s.contains('connection refused') ||
      s.contains('connection closed') ||
      s.contains('clientexception') ||
      s.contains('timeout');
}

/// Standard error state with an offline-aware message and a Saved shortcut.
class LoadError extends StatelessWidget {
  const LoadError({super.key, required this.error, required this.onRetry, this.onOpenSaved});

  final Object error;
  final VoidCallback onRetry;
  final VoidCallback? onOpenSaved;

  @override
  Widget build(BuildContext context) {
    final offline = isOfflineError(error);
    return EmptyState(
      glyph: offline ? '≈' : '§',
      kicker: offline ? 'You\'re offline' : 'Couldn\'t load',
      title: offline ? 'The catalogue needs a connection.' : 'Something went sideways.',
      body: offline
          ? 'Your saved universities and programs are stored on this phone — they open without internet.'
          : 'The server didn\'t answer the way we expected. Try again in a moment.',
      action: FilledButton(onPressed: onRetry, child: const Text('Try again')),
      secondary: offline && onOpenSaved != null
          ? OutlinedButton(onPressed: onOpenSaved, child: const Text('Open my saved list'))
          : null,
    );
  }
}
