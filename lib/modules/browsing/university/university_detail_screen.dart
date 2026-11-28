import 'package:material_ui/material_ui.dart';

import '../../../app.dart';
import '../../auth_admin/routes/routes.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/utils/format.dart';
import '../links.dart';
import '../../../core/widgets/editorial.dart';
import '../../../core/widgets/empty_state.dart';
import '../widgets/program_row.dart';
import '../widgets/save_button.dart';
import '../widgets/uni_cover.dart';
import '../../data_backend/models/program.dart';
import '../../data_backend/models/university.dart';

class UniversityDetailScreen extends StatefulWidget {
  const UniversityDetailScreen({super.key, required this.universityId, this.initial});

  final String universityId;
  final University? initial;

  @override
  State<UniversityDetailScreen> createState() => _UniversityDetailScreenState();
}

class _UniversityDetailScreenState extends State<UniversityDetailScreen> {
  University? _uni;
  List<Program>? _programs;
  Object? _error;
  Level _level = Level.ug;

  @override
  void initState() {
    super.initState();
    _uni = widget.initial;
    _load();
  }

  Future<void> _load() async {
    setState(() => _error = null);
    final repo = AppScope.read(context).repo;
    try {
      final results = await Future.wait([repo.university(widget.universityId), repo.programsOf(widget.universityId)]);
      if (!mounted) return;
      final progs = results[1] as List<Program>;
      setState(() {
        _uni = (results[0] as University?) ?? _uni;
        _programs = progs;
        // Default to MS if the university has no undergraduate programs.
        if (!progs.any((p) => p.level == Level.ug) && progs.any((p) => p.level == Level.ms)) {
          _level = Level.ms;
        }
      });
    } catch (e) {
      if (mounted) setState(() => _error = e);
    }
  }

  Future<void> _openMaps(University u) async {
    final ok = await Links.open(Links.mapsFor(u));
    if (!ok && mounted) AppScope.read(context).toast('Couldn\'t open Google Maps on this phone.');
  }

  Future<void> _openWebsite(University u) async {
    final uri = Links.web(u.website);
    if (uri == null) return;
    final ok = await Links.open(uri);
    if (!ok && mounted) AppScope.read(context).toast('Couldn\'t open the website.');
  }

  @override
  Widget build(BuildContext context) {
    final u = _uni;
    if (u == null) {
      return Scaffold(
        appBar: AppBar(),
        body: _error != null
            ? LoadError(error: _error!, onRetry: _load)
            : const Center(child: CircularProgressIndicator(strokeWidth: 2)),
      );
    }

    final app = AppScope.of(context);
    final t = Theme.of(context).textTheme;
    final pal = Palette.of(context);
    final accent = pal.cityAccent(context, u.city);
    final ug = _programs?.where((p) => p.level == Level.ug).toList() ?? const <Program>[];
    final ms = _programs?.where((p) => p.level == Level.ms).toList() ?? const <Program>[];
    final shown = _level == Level.ug ? ug : ms;

    return Scaffold(
      body: RefreshIndicator(
        onRefresh: _load,
        child: CustomScrollView(
          slivers: [
            SliverAppBar(
              pinned: true,
              expandedHeight: 250,
              actions: [
                SaveButton(saved: app.isSaved(u.id), onPressed: () => app.toggleSaveUniversity(context, u)),
                IconButton(
                  tooltip: app.inCompare(u.id) ? 'Remove from Compare' : 'Add to Compare',
                  onPressed: () => app.toggleCompare(context, u),
                  icon: Icon(
                    app.inCompare(u.id) ? Icons.view_column : Icons.view_column_outlined,
                    color: app.inCompare(u.id) ? accent : null,
                  ),
                ),
                const SizedBox(width: 4),
              ],
              flexibleSpace: FlexibleSpaceBar(
                background: Padding(
                  padding: EdgeInsets.only(top: MediaQuery.paddingOf(context).top + kToolbarHeight),
                  child: UniCover(university: u, height: double.infinity, large: true, hero: true),
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(Space.gutter, Space.l, Space.gutter, 0),
              sliver: SliverList.list(
                children: [
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Kicker('${u.city.label}${u.sector != null ? ' · ${u.sector}' : ''}', color: accent, dot: true),
                      if (u.status == RecordStatus.pending)
                        Tag('Pending review', color: Theme.of(context).colorScheme.error),
                    ],
                  ),
                  const SizedBox(height: Space.s + 2),
                  Text(u.name, style: t.displaySmall),
                  if (u.address?.isNotEmpty ?? false) ...[
                    const SizedBox(height: Space.s),
                    Text(u.address!, style: t.bodyMedium),
                  ],
                  const SizedBox(height: Space.l),
                  Row(
                    children: [
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: () => _openMaps(u),
                          icon: const Icon(Icons.map_outlined, size: 19),
                          label: const Text('Open in Maps'),
                        ),
                      ),
                      if (Links.web(u.website) != null) ...[
                        const SizedBox(width: Space.s + 2),
                        Expanded(
                          child: OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(minimumSize: const Size(64, 52)),
                            onPressed: () => _openWebsite(u),
                            icon: const Icon(Icons.north_east_rounded, size: 18),
                            label: const Text('Website'),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: Space.xl - 8),
                  const Rule(strong: true),
                  const SizedBox(height: Space.m),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Figure(value: '${_programs?.length ?? u.programCount}', label: 'Programs'),
                      ),
                      Expanded(
                        child: Figure(value: Fmt.pkrShort(u.minFeeUg), label: 'BS from / sem'),
                      ),
                      Expanded(
                        child: Figure(value: Fmt.pkrShort(u.minFeeMs), label: 'MS from / sem'),
                      ),
                    ],
                  ),
                  const SizedBox(height: Space.m),
                  const Rule(),
                  if (u.scholarships?.trim().isNotEmpty ?? false) ...[
                    const SizedBox(height: Space.l),
                    _ScholarshipNote(text: u.scholarships!),
                  ],
                  const SizedBox(height: Space.xl),
                  const SectionHead(kicker: 'Programs', title: 'What you can study'),
                  const SizedBox(height: Space.m),
                  Row(
                    children: [
                      _LevelChip(
                        label: 'Undergraduate',
                        count: ug.length,
                        selected: _level == Level.ug,
                        onTap: () => setState(() => _level = Level.ug),
                      ),
                      const SizedBox(width: 8),
                      _LevelChip(
                        label: 'MS',
                        count: ms.length,
                        selected: _level == Level.ms,
                        onTap: () => setState(() => _level = Level.ms),
                      ),
                    ],
                  ),
                  const SizedBox(height: Space.s),
                ],
              ),
            ),
            if (_programs == null && _error == null)
              const SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.all(Space.gutter),
                  child: Column(
                    children: [
                      Skeleton(height: 64),
                      SizedBox(height: 12),
                      Skeleton(height: 64),
                      SizedBox(height: 12),
                      Skeleton(height: 64),
                    ],
                  ),
                ),
              )
            else if (_programs == null && _error != null)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.all(Space.gutter),
                  child: Text(
                    isOfflineError(_error!)
                        ? 'Programs need a connection. Pull down to retry.'
                        : 'Couldn\'t load programs. Pull down to retry.',
                    style: t.bodyMedium,
                  ),
                ),
              )
            else if (shown.isEmpty)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(Space.gutter, Space.l, Space.gutter, 0),
                  child: Text(
                    _programs!.isEmpty
                        ? 'Programs coming soon. We list this university from the HEC roster; program details are still being collected.'
                        : 'No ${_level == Level.ug ? 'undergraduate' : 'MS'} programs listed here yet.',
                    style: t.bodyMedium!.copyWith(fontStyle: FontStyle.italic),
                  ),
                ),
              )
            else
              SliverList.builder(
                itemCount: shown.length,
                itemBuilder: (context, i) => StaggerIn(
                  key: ValueKey(shown[i].id),
                  index: i,
                  child: ProgramRow(
                    program: shown[i],
                    onTap: () => Navigator.of(context).pushNamed(Routes.program, arguments: shown[i]),
                  ),
                ),
              ),
            const SliverToBoxAdapter(child: SizedBox(height: Space.xxl)),
          ],
        ),
      ),
    );
  }
}

class _LevelChip extends StatelessWidget {
  const _LevelChip({required this.label, required this.count, required this.selected, required this.onTap});
  final String label;
  final int count;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) =>
      ChoiceChip(label: Text('$label  $count'), selected: selected, showCheckmark: false, onSelected: (_) => onTap());
}

class _ScholarshipNote extends StatelessWidget {
  const _ScholarshipNote({required this.text});
  final String text;

  @override
  Widget build(BuildContext context) {
    final pal = Palette.of(context);
    final t = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
      decoration: BoxDecoration(
        color: pal.sunk,
        border: Border(left: BorderSide(color: pal.accent, width: 3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.workspace_premium_outlined, size: 18, color: pal.accent),
              const SizedBox(width: 8),
              const Kicker('Scholarships & aid'),
            ],
          ),
          const SizedBox(height: 8),
          Text(text, style: t.bodyMedium!.copyWith(color: pal.text1)),
        ],
      ),
    );
  }
}
