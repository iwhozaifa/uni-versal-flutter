import 'package:material_ui/material_ui.dart';

import '../../../app.dart';
import '../../../core/theme.dart';
import '../../../core/widgets.dart';
import '../../matching/matches_screen.dart';
import '../routes/routes.dart';

/// Profile tab: academic results (no account needed), then who is signed in, their role, and sign out.
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  Future<void> _signOut(BuildContext context) async {
    final app = AppScope.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Sign out?'),
        content: const Text('Your saved list stays on this phone.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(c, true), child: const Text('Sign out')),
        ],
      ),
    );
    if (ok ?? false) await app.signOut();
  }

  Future<void> _deleteResults(BuildContext context) async {
    final app = AppScope.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Delete your results?'),
        content: const Text('Your marks, grades and interests are removed from this phone.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(c, true), child: const Text('Delete')),
        ],
      ),
    );
    if (ok ?? false) app.setStudent(null);
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final nav = Navigator.of(context);
    final p = app.profile;
    final s = app.student;
    final t = Theme.of(context).textTheme;
    void editResults() => nav.pushNamed(Routes.onboarding);
    return ListView(
      padding: EdgeInsets.fromLTRB(20, 12, 20, dockSpace(context)),
      children: [
        Text('Profile', style: t.headlineMedium),
        const SizedBox(height: 20),
        if (p == null)
          _signIn(nav, t)
        else
          Row(
            children: [
              Initials(p.name, size: 56),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(p.name, style: t.titleLarge),
                    Text(app.auth.currentUser?.email ?? '', style: const TextStyle(color: AppTheme.muted)),
                  ],
                ),
              ),
            ],
          ),
        const SizedBox(height: 4),
        if (s != null && s.ready) ResultsCard(s, editResults) else AddResultsCard(started: s != null),
        _group([
          if (s != null && s.ready)
            _row(
              Icons.interests_outlined,
              'Interests and cities',
              () => nav.pushNamed(Routes.onboarding, arguments: 3),
              detail: [...s.fields.map((f) => f.label), ...s.cities.map((c) => c.label)].join(', '),
            ),
          if (p != null)
            _row(
              Icons.bookmark_border,
              'Saved',
              () => app.goTab(3),
              detail: app.savedCount == 0 ? 'Nothing yet' : '${app.savedCount} available offline',
            ),
        ]),
        if (p?.isAdmin ?? false)
          _group([_row(Icons.fact_check_outlined, 'Review queue', () => nav.pushNamed(Routes.admin))], title: 'Admin'),
        _group([
          if (p != null) _row(Icons.refresh, 'Refresh account', app.reloadProfile, opens: false),
          if (p != null) _row(Icons.logout, 'Sign out', () => _signOut(context), opens: false),
          if (s != null)
            _row(
              Icons.delete_outline,
              'Delete my results',
              () => _deleteResults(context),
              opens: false,
              color: Theme.of(context).colorScheme.error,
            ),
        ], title: 'Account and data'),
      ],
    );
  }

  Widget _signIn(NavigatorState nav, TextTheme t) => Card(
    margin: EdgeInsets.zero,
    child: Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Keep a shortlist', style: t.titleMedium),
          const SizedBox(height: 4),
          const Text(
            'Sign in to save universities and programs and open them offline.',
            style: TextStyle(color: AppTheme.muted, height: 1.4),
          ),
          const SizedBox(height: 16),
          Row(
            spacing: 12,
            children: [
              Expanded(
                child: FilledButton(onPressed: () => nav.pushNamed(Routes.login), child: const Text('Sign in')),
              ),
              Expanded(
                child: OutlinedButton(
                  onPressed: () => nav.pushNamed(Routes.login, arguments: true),
                  child: const Text('Sign up'),
                ),
              ),
            ],
          ),
        ],
      ),
    ),
  );

  /// Rows in one card, under an optional title. Nothing at all when there are no rows.
  Widget _group(List<Widget> rows, {String? title}) => rows.isEmpty
      ? const SizedBox.shrink()
      : Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (title != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(4, 12, 4, 8),
                child: Text(
                  title,
                  style: const TextStyle(color: AppTheme.muted, fontWeight: FontWeight.w600),
                ),
              ),
            GroupCard(rows, indent: 56),
          ],
        );

  /// [opens] adds the arrow of a row that leads to another screen.
  Widget _row(IconData icon, String label, VoidCallback onTap, {String? detail, bool opens = true, Color? color}) =>
      ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
        horizontalTitleGap: 16,
        minLeadingWidth: 24,
        iconColor: color,
        textColor: color,
        leading: Icon(icon),
        title: Text(label),
        subtitle: detail == null || detail.isEmpty ? null : Text(detail, maxLines: 1, overflow: TextOverflow.ellipsis),
        trailing: opens ? const Icon(Icons.chevron_right, color: AppTheme.muted) : null,
        onTap: onTap,
      );
}
