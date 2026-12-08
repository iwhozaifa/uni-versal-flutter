import 'package:material_ui/material_ui.dart';

import '../../../app.dart';
import '../routes/routes.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/widgets/editorial.dart';
import '../../../core/widgets/top_bar.dart';

/// "You" tab: account, theme, admin entry, sign out.
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key, this.standalone = false});
  final bool standalone;

  @override
  Widget build(BuildContext context) {
    final body = _content(context);
    return standalone ? Scaffold(body: body) : body;
  }

  Widget _content(BuildContext context) {
    final app = AppScope.of(context);
    final t = Theme.of(context).textTheme;
    final pal = Palette.of(context);
    final p = app.profile;

    return ListView(
      padding: const EdgeInsets.only(bottom: Space.xxl),
      children: [
        const TopBar(),
        Padding(
          padding: const EdgeInsets.fromLTRB(Space.gutter, Space.s, Space.gutter, Space.l),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Kicker(p == null ? 'Guest' : (p.isAdmin ? 'Admin account' : 'Student account'), dot: true),
              const SizedBox(height: Space.s + 2),
              Text(p == null ? 'Browsing as a guest.' : p.displayName, style: t.displayMedium),
              if (p != null) ...[const SizedBox(height: Space.xs), Text(p.email, style: t.bodyMedium)],
              if (p == null) ...[
                const SizedBox(height: Space.m),
                Text(
                  'You can explore everything. Sign in to save a shortlist offline and compare universities.',
                  style: t.bodyMedium,
                ),
                const SizedBox(height: Space.l),
                Row(
                  children: [
                    Expanded(
                      child: FilledButton(
                        onPressed: () => Navigator.of(context).pushNamed(Routes.login),
                        child: const Text('Sign in'),
                      ),
                    ),
                    const SizedBox(width: Space.s + 2),
                    Expanded(
                      child: OutlinedButton(
                        style: OutlinedButton.styleFrom(minimumSize: const Size(64, 52)),
                        onPressed: () => Navigator.of(context).pushNamed(Routes.signup),
                        child: const Text('Create account'),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
        const Rule(),
        const _Heading('Appearance'),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: Space.gutter),
          child: SegmentedButton<ThemeMode>(
            style: SegmentedButton.styleFrom(
              selectedBackgroundColor: pal.text1,
              selectedForegroundColor: Theme.of(context).scaffoldBackgroundColor,
              side: BorderSide(color: pal.text1.withValues(alpha: 0.2)),
            ),
            showSelectedIcon: false,
            segments: const [
              ButtonSegment(
                value: ThemeMode.light,
                label: Text('Paper'),
                icon: Icon(Icons.light_mode_outlined, size: 18),
              ),
              ButtonSegment(
                value: ThemeMode.dark,
                label: Text('Night'),
                icon: Icon(Icons.dark_mode_outlined, size: 18),
              ),
              ButtonSegment(
                value: ThemeMode.system,
                label: Text('Auto'),
                icon: Icon(Icons.brightness_auto_outlined, size: 18),
              ),
            ],
            selected: {app.themeMode},
            onSelectionChanged: (s) => app.setThemeMode(s.first),
          ),
        ),
        if (p != null) ...[
          const _Heading('Account'),
          if (app.isAdmin)
            ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: Space.gutter),
              leading: const Icon(Icons.fact_check_outlined),
              title: const Text('Admin desk'),
              subtitle: const Text('Review, edit and remove crawled records'),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => Navigator.of(context).pushNamed(Routes.admin),
            ),
          ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: Space.gutter),
            leading: const Icon(Icons.refresh_rounded),
            title: const Text('Refresh my role'),
            subtitle: const Text('Use after an admin has promoted your account'),
            onTap: () async {
              await app.reloadProfile();
              app.toast(app.isAdmin ? 'You have admin access.' : 'You have a student account.');
            },
          ),
          ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: Space.gutter),
            leading: Icon(Icons.logout_rounded, color: Theme.of(context).colorScheme.error),
            title: Text('Sign out', style: TextStyle(color: Theme.of(context).colorScheme.error)),
            onTap: () async {
              final ok = await showDialog<bool>(
                context: context,
                builder: (ctx) => AlertDialog(
                  title: const Text('Sign out?'),
                  content: const Text('Your saved list stays on this phone and comes back when you sign in again.'),
                  actions: [
                    TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
                    FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Sign out')),
                  ],
                ),
              );
              if (ok == true) {
                await app.signOut();
                app.toast('Signed out');
              }
            },
          ),
        ],
        const _Heading('About'),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: Space.gutter),
          child: Text(
            'Uni-versal lists HEC-recognised universities in Islamabad, Lahore and Multan. '
            'A crawler collects programs, fees and admission dates from official websites twice a month, '
            'and admins check every record before it appears.',
            style: t.bodyMedium,
          ),
        ),
      ],
    );
  }
}

class _Heading extends StatelessWidget {
  const _Heading(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(Space.gutter, Space.xl, Space.gutter, Space.s + 2),
    child: Kicker(text),
  );
}
