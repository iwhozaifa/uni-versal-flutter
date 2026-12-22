import 'package:material_ui/material_ui.dart';

import '../../../app.dart';
import '../../../core/theme.dart';
import '../../browsing/compare/compare_screen.dart';
import '../../browsing/explore/home_screen.dart';
import '../../browsing/saved/saved_screen.dart';
import '../../browsing/search/search_screen.dart';
import '../../matching/matches_screen.dart';
import '../profile/profile_screen.dart';
import '../routes/routes.dart';

/// Main frame: a Drawer and a floating pill-shaped bottom navigation bar around five tabs.
class HomeShell extends StatelessWidget {
  const HomeShell({super.key});

  static const _tabs = ['Home', 'Matches', 'Search', 'Saved', 'Profile'];

  /// Outlined, and filled for the open tab.
  static const _icons = [
    (Icons.home_outlined, Icons.home),
    (Icons.school_outlined, Icons.school),
    (Icons.search, Icons.search),
    (Icons.bookmark_border, Icons.bookmark),
    (Icons.person_outline, Icons.person),
  ];

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    return Scaffold(
      extendBody: true,
      drawer: Drawer(
        child: ListView(
          children: [
            const DrawerHeader(child: Text('Uni-versal\nHEC-recognised universities in Islamabad, Lahore and Multan')),
            for (var i = 0; i < _tabs.length; i++)
              ListTile(
                leading: Icon(_icons[i].$1),
                title: Text(_tabs[i]),
                onTap: () {
                  Navigator.pop(context);
                  app.goTab(i);
                },
              ),
            if (app.isAdmin)
              ListTile(
                leading: const Icon(Icons.fact_check_outlined),
                title: const Text('Review queue'),
                onTap: () => Navigator.of(context).popAndPushNamed(Routes.admin),
              ),
          ],
        ),
      ),
      body: SafeArea(
        bottom: false,
        child: IndexedStack(
          index: app.tab,
          children: const [HomeScreen(), MatchesScreen(), SearchScreen(), SavedScreen(), ProfileScreen()],
        ),
      ),
      bottomNavigationBar: DecoratedBox(
        // Fades the list out behind the dock, so half-cut cards don't show around it.
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0x00FFFFFF), Colors.white],
            stops: [0, .6],
          ),
        ),
        child: SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (app.compare.isNotEmpty)
                Padding(padding: const EdgeInsets.fromLTRB(20, 12, 20, 0), child: CompareBar(app)),
              Container(
                margin: const EdgeInsets.fromLTRB(20, 8, 20, 8),
                padding: const EdgeInsets.all(5),
                decoration: BoxDecoration(color: AppTheme.fg, borderRadius: BorderRadius.circular(24)),
                child: Row(
                  children: [
                    for (var i = 0; i < _tabs.length; i++) Expanded(child: _tab(i, app.tab == i, () => app.goTab(i))),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _tab(int i, bool on, VoidCallback onTap) {
    final color = on ? Colors.white : AppTheme.dockIdle;
    return Semantics(
      selected: on,
      button: true,
      child: Material(
        color: on ? AppTheme.dockActive : Colors.transparent,
        borderRadius: BorderRadius.circular(19),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: SizedBox(
            height: 48,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              spacing: 3,
              children: [
                Icon(on ? _icons[i].$2 : _icons[i].$1, color: color, size: 22),
                // Same size on every tab at any text setting, so the labels share one baseline.
                Text(
                  _tabs[i],
                  maxLines: 1,
                  textScaler: TextScaler.noScaling,
                  style: TextStyle(
                    color: color,
                    fontSize: 11,
                    height: 1.1,
                    fontWeight: on ? FontWeight.w600 : FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
