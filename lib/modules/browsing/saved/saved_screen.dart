import 'package:material_ui/material_ui.dart';

import '../../../app.dart';
import '../../auth_admin/routes/routes.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/utils/format.dart';
import '../../../core/widgets/editorial.dart';
import '../../../core/widgets/empty_state.dart';
import '../widgets/program_row.dart';
import '../../../core/widgets/top_bar.dart';
import '../widgets/university_card.dart';
import 'saved_repo.dart';
import '../../data_backend/models/program.dart';
import '../../data_backend/models/university.dart';

/// The offline shortlist. Reads only from SQLite — never the network.
class SavedScreen extends StatefulWidget {
  const SavedScreen({super.key, this.standalone = false});

  /// Pushed as its own route (needs its own Scaffold) rather than a shell tab.
  final bool standalone;

  @override
  State<SavedScreen> createState() => _SavedScreenState();
}

class _SavedScreenState extends State<SavedScreen> {
  List<SavedEntry<University>> _unis = const [];
  List<SavedEntry<Program>> _programs = const [];
  bool _loaded = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Subscribes to app state: any save/unsave or sign-in change re-reads SQLite (cheap, local).
    AppScope.of(context);
    _load();
  }

  Future<void> _load() async {
    final app = AppScope.read(context);
    final uid = app.profile?.id;
    if (uid == null) {
      setState(() {
        _unis = const [];
        _programs = const [];
        _loaded = true;
      });
      return;
    }
    final u = await app.savedRepo.universities(uid);
    final p = await app.savedRepo.programs(uid);
    if (!mounted) return;
    setState(() {
      _unis = u;
      _programs = p;
      _loaded = true;
    });
  }

  Future<void> _removeUni(University u) async {
    final app = AppScope.read(context);
    await app.toggleSaveUniversity(context, u);
    _load();
  }

  Future<void> _removeProgram(Program p) async {
    final app = AppScope.read(context);
    await app.toggleSaveProgram(context, p);
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final body = _content(context);
    return widget.standalone ? Scaffold(body: body) : body;
  }

  Widget _content(BuildContext context) {
    final app = AppScope.of(context);
    final t = Theme.of(context).textTheme;
    final pal = Palette.of(context);

    if (!app.signedIn) {
      return Column(
        children: [
          const TopBar(),
          Expanded(
            child: EmptyState(
              glyph: '❦',
              kicker: 'Saved',
              title: 'Keep a shortlist in your pocket.',
              body: 'Sign in to save universities and programs to this phone. They open even when you have no signal.',
              action: FilledButton(
                onPressed: () => Navigator.of(context).pushNamed(Routes.login),
                child: const Text('Sign in'),
              ),
            ),
          ),
        ],
      );
    }

    return DefaultTabController(
      length: 2,
      child: Column(
        children: [
          const TopBar(),
          Padding(
            padding: const EdgeInsets.fromLTRB(Space.gutter, Space.s, Space.gutter, Space.m),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text.rich(
                  TextSpan(
                    children: [
                      const TextSpan(text: 'Your '),
                      TextSpan(
                        text: 'shortlist.',
                        style: TextStyle(fontStyle: FontStyle.italic, color: pal.accent),
                      ),
                    ],
                  ),
                  style: t.displayMedium,
                ),
                const SizedBox(height: Space.s),
                Row(
                  children: [
                    Icon(Icons.offline_pin_outlined, size: 16, color: pal.text3),
                    const SizedBox(width: 6),
                    const Kicker('Stored on this phone · works offline'),
                  ],
                ),
              ],
            ),
          ),
          TabBar(
            tabAlignment: TabAlignment.start,
            isScrollable: true,
            padding: const EdgeInsets.symmetric(horizontal: Space.gutter - 12),
            tabs: [
              Tab(text: 'Universities  ${_unis.length}'),
              Tab(text: 'Programs  ${_programs.length}'),
            ],
          ),
          Expanded(
            child: !_loaded
                ? const Center(child: CircularProgressIndicator(strokeWidth: 2))
                : TabBarView(children: [_uniList(context), _programList(context)]),
          ),
        ],
      ),
    );
  }

  Widget _uniList(BuildContext context) {
    if (_unis.isEmpty) {
      return const EmptyState(
        kicker: 'Nothing saved',
        title: 'No universities yet.',
        body: 'Tap the bookmark on any university card to keep it here.',
      );
    }
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(Space.gutter, Space.m, Space.gutter, Space.xxl),
        itemCount: _unis.length,
        separatorBuilder: (_, _) => const SizedBox(height: Space.m),
        itemBuilder: (context, i) {
          final e = _unis[i];
          return Dismissible(
            key: ValueKey('u-${e.item.id}'),
            direction: DismissDirection.endToStart,
            background: _swipeBg(context),
            onDismissed: (_) => _removeUni(e.item),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                UniversityCard(
                  university: e.item,
                  compact: true,
                  onTap: () => Navigator.of(context).pushNamed(Routes.university, arguments: e.item),
                ),
                const SizedBox(height: 6),
                Kicker('Saved ${Fmt.date(e.savedAt)}'),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _programList(BuildContext context) {
    if (_programs.isEmpty) {
      return const EmptyState(
        kicker: 'Nothing saved',
        title: 'No programs yet.',
        body: 'Open a program and tap the bookmark. Its criteria, curriculum, fee and dates are stored for offline reading.',
      );
    }
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView.builder(
        padding: const EdgeInsets.only(top: Space.s, bottom: Space.xxl),
        itemCount: _programs.length,
        itemBuilder: (context, i) {
          final e = _programs[i];
          return Dismissible(
            key: ValueKey('p-${e.item.id}'),
            direction: DismissDirection.endToStart,
            background: _swipeBg(context),
            onDismissed: (_) => _removeProgram(e.item),
            child: ProgramRow(
              program: e.item,
              showUniversity: true,
              onTap: () => Navigator.of(context).pushNamed(Routes.program, arguments: e.item),
            ),
          );
        },
      ),
    );
  }

  Widget _swipeBg(BuildContext context) {
    final c = Theme.of(context).colorScheme.error;
    return Container(
      alignment: Alignment.centerRight,
      padding: const EdgeInsets.symmetric(horizontal: Space.l),
      color: c.withValues(alpha: 0.12),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Kicker('Remove', color: c),
          const SizedBox(width: 8),
          Icon(Icons.delete_outline_rounded, color: c),
        ],
      ),
    );
  }
}
