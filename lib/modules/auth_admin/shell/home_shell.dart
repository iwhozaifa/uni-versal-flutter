import 'package:material_ui/material_ui.dart';

import '../../../app.dart';
import '../routes/routes.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/city_palette.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/widgets/editorial.dart';
import '../../browsing/compare/compare_screen.dart';
import '../../browsing/explore/city_select_screen.dart';
import '../profile/profile_screen.dart';
import '../../browsing/saved/saved_screen.dart';
import '../../browsing/search/search_screen.dart';

enum ShellTab { explore, search, saved, compare, profile }

/// Main frame: Drawer + bottom navigation bar around five tabs.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  /// Switch tab from anywhere under the shell.
  static void go(BuildContext context, ShellTab tab) =>
      context.findAncestorStateOfType<_HomeShellState>()?._select(tab.index);

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;

  void _select(int i) {
    if (i == _index) return;
    setState(() => _index = i);
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final pal = Palette.of(context);
    final t = Theme.of(context).textTheme;

    return PopScope(
      canPop: _index == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _select(0);
      },
      child: Scaffold(
        drawer: const _ShellDrawer(),
        body: IndexedStack(
          index: _index,
          children: const [CitySelectScreen(), SearchScreen(), SavedScreen(), CompareScreen(), ProfileScreen()],
        ),
        bottomNavigationBar: DecoratedBox(
          decoration: BoxDecoration(
            border: Border(top: BorderSide(color: pal.rule)),
          ),
          child: BottomNavigationBar(
            currentIndex: _index,
            onTap: _select,
            type: BottomNavigationBarType.fixed,
            elevation: 0,
            backgroundColor: Theme.of(context).scaffoldBackgroundColor,
            selectedItemColor: pal.text1,
            unselectedItemColor: pal.text3,
            selectedLabelStyle: t.labelMedium!.copyWith(fontSize: 11, letterSpacing: 0.3),
            unselectedLabelStyle: t.labelMedium!.copyWith(fontSize: 11, letterSpacing: 0.3),
            items: [
              _item(Icons.explore_outlined, Icons.explore, 'Explore', pal),
              _item(Icons.search_rounded, Icons.search_rounded, 'Search', pal),
              _item(Icons.bookmark_border_rounded, Icons.bookmark_rounded, 'Saved', pal),
              BottomNavigationBarItem(
                icon: Badge(
                  isLabelVisible: app.compare.isNotEmpty,
                  label: Text('${app.compare.length}'),
                  backgroundColor: pal.accent,
                  child: const Icon(Icons.view_column_outlined),
                ),
                activeIcon: Badge(
                  isLabelVisible: app.compare.isNotEmpty,
                  label: Text('${app.compare.length}'),
                  backgroundColor: pal.accent,
                  child: Icon(Icons.view_column, color: pal.accent),
                ),
                label: 'Compare',
              ),
              _item(Icons.person_outline_rounded, Icons.person_rounded, 'You', pal),
            ],
          ),
        ),
      ),
    );
  }

  BottomNavigationBarItem _item(IconData icon, IconData active, String label, Palette pal) => BottomNavigationBarItem(
    icon: Padding(padding: const EdgeInsets.only(bottom: 2), child: Icon(icon)),
    activeIcon: Padding(
      padding: const EdgeInsets.only(bottom: 2),
      child: Icon(active, color: pal.accent),
    ),
    label: label,
  );
}

class _ShellDrawer extends StatelessWidget {
  const _ShellDrawer();

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final pal = Palette.of(context);
    final t = Theme.of(context).textTheme;
    final dark = Theme.of(context).brightness == Brightness.dark;

    void goTab(ShellTab tab) {
      Navigator.of(context).pop();
      HomeShell.go(context, tab);
    }

    return Drawer(
      child: SafeArea(
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(Space.l, Space.l, Space.l, Space.m),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text.rich(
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
                    style: t.displaySmall,
                  ),
                  const SizedBox(height: 6),
                  Text('A prospectus for the country.', style: t.bodyMedium!.copyWith(fontStyle: FontStyle.italic)),
                  const SizedBox(height: Space.l),
                  if (app.signedIn)
                    Row(
                      children: [
                        CircleAvatar(
                          radius: 18,
                          backgroundColor: pal.accent.withValues(alpha: 0.14),
                          child: Text(
                            app.profile!.displayName.characters.first.toUpperCase(),
                            style: t.titleLarge!.copyWith(color: pal.accent),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(app.profile!.displayName, style: t.titleMedium, overflow: TextOverflow.ellipsis),
                              Kicker(app.isAdmin ? 'Admin' : 'Student'),
                            ],
                          ),
                        ),
                      ],
                    )
                  else
                    OutlinedButton(
                      onPressed: () {
                        Navigator.of(context).pop();
                        Navigator.of(context).pushNamed(Routes.login);
                      },
                      child: const Text('Sign in or create account'),
                    ),
                ],
              ),
            ),
            const Rule(),
            const SizedBox(height: Space.s),
            _DrawerLink(icon: Icons.explore_outlined, label: 'Explore', onTap: () => goTab(ShellTab.explore)),
            _DrawerLink(icon: Icons.search_rounded, label: 'Search & filter', onTap: () => goTab(ShellTab.search)),
            _DrawerLink(
              icon: Icons.bookmark_border_rounded,
              label: 'Saved offline',
              onTap: () => goTab(ShellTab.saved),
            ),
            _DrawerLink(
              icon: Icons.view_column_outlined,
              label: 'Compare',
              trailing: app.compare.isEmpty ? null : '${app.compare.length}/${UniversalAppState.maxCompare}',
              onTap: () => goTab(ShellTab.compare),
            ),
            const SizedBox(height: Space.m),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: Space.l),
              child: Kicker('Cities'),
            ),
            const SizedBox(height: Space.xs),
            for (final c in City.values)
              _DrawerLink(
                swatch: pal.cityAccent(context, c),
                label: c.label,
                trailing: c.code,
                onTap: () {
                  Navigator.of(context).pop();
                  app.setCity(c);
                  Navigator.of(context).pushNamed(Routes.cityUniversities, arguments: c);
                },
              ),
            const SizedBox(height: Space.m),
            const Rule(indent: Space.l),
            SwitchListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: Space.l),
              secondary: Icon(dark ? Icons.dark_mode_outlined : Icons.light_mode_outlined),
              title: const Text('Dark theme'),
              value: dark,
              onChanged: (v) => app.setThemeMode(v ? ThemeMode.dark : ThemeMode.light),
            ),
            if (app.isAdmin)
              _DrawerLink(
                icon: Icons.fact_check_outlined,
                label: 'Admin desk',
                onTap: () {
                  Navigator.of(context).pop();
                  Navigator.of(context).pushNamed(Routes.admin);
                },
              ),
            if (app.signedIn)
              _DrawerLink(
                icon: Icons.logout_rounded,
                label: 'Sign out',
                onTap: () async {
                  Navigator.of(context).pop();
                  await app.signOut();
                  app.toast('Signed out');
                },
              ),
            const SizedBox(height: Space.l),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: Space.l),
              child: Text(
                'Data collected from the HEC list of recognised universities and official university websites, reviewed by our admins.',
                style: t.bodySmall,
              ),
            ),
            const SizedBox(height: Space.l),
          ],
        ),
      ),
    );
  }
}

class _DrawerLink extends StatelessWidget {
  const _DrawerLink({this.icon, this.swatch, required this.label, required this.onTap, this.trailing});

  final IconData? icon;
  final Color? swatch;
  final String label;
  final String? trailing;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final pal = Palette.of(context);
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: Space.l),
      leading: swatch != null
          ? Container(
              width: 14,
              height: 14,
              decoration: BoxDecoration(color: swatch, borderRadius: BorderRadius.circular(2)),
            )
          : Icon(icon, size: 22),
      minLeadingWidth: 24,
      title: Text(label),
      trailing: trailing == null ? null : Kicker(trailing!, color: pal.text3),
      onTap: onTap,
    );
  }
}
