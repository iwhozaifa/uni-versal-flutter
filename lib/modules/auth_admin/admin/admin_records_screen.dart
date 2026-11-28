import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../../app.dart';
import '../routes/routes.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/city_palette.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/utils/format.dart';
import '../../../core/widgets/editorial.dart';
import '../../../core/widgets/empty_state.dart';
import '../../data_backend/models/program.dart';
import '../../data_backend/models/university.dart';
import 'admin_widgets.dart';

/// Every live record (pending or approved). Expand a university to see its programs.
class AdminRecordsScreen extends StatefulWidget {
  const AdminRecordsScreen({super.key});

  @override
  State<AdminRecordsScreen> createState() => _AdminRecordsScreenState();
}

class _AdminRecordsScreenState extends State<AdminRecordsScreen> {
  City? _city;
  String _text = '';
  List<University>? _unis;
  Object? _error;
  final Map<String, List<Program>> _programs = {};
  Timer? _debounce;
  int _requestId = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _error = null);
    final id = ++_requestId;
    try {
      final list = await AppScope.read(context).repo.allUniversities(city: _city, text: _text);
      if (mounted && id == _requestId) {
        // ignore answers to older searches
        setState(() {
          _unis = list;
          _programs.clear();
        });
      }
    } catch (e) {
      if (mounted && id == _requestId) setState(() => _error = e);
    }
  }

  Future<void> _loadPrograms(String uniId) async {
    try {
      final list = await AppScope.read(context).repo.programsOf(uniId);
      if (mounted) setState(() => _programs[uniId] = list);
    } catch (e) {
      if (mounted) AppScope.read(context).toast('Couldn\'t load programs.');
    }
  }

  Future<void> _editUni(University u) async {
    final saved = await Navigator.of(context).pushNamed<bool>(Routes.adminEditUniversity, arguments: u);
    if (saved == true) _load();
  }

  Future<void> _removeUni(University u) async {
    if (!await confirmRemove(context, what: 'university', name: u.name)) return;
    if (!mounted) return;
    final ok = await runAdminAction(
      context,
      () => AppScope.read(context).repo.removeUniversity(u.id),
      success: 'Removed ${u.name}',
    );
    if (ok && mounted) setState(() => _unis?.removeWhere((x) => x.id == u.id));
  }

  Future<void> _editProgram(Program p) async {
    final saved = await Navigator.of(context).pushNamed<bool>(Routes.adminEditProgram, arguments: p);
    if (saved == true) _loadPrograms(p.universityId);
  }

  Future<void> _removeProgram(Program p) async {
    if (!await confirmRemove(context, what: 'program', name: p.name)) return;
    if (!mounted) return;
    final ok = await runAdminAction(
      context,
      () => AppScope.read(context).repo.removeProgram(p.id),
      success: 'Removed ${p.name}',
    );
    if (ok && mounted) setState(() => _programs[p.universityId]?.removeWhere((x) => x.id == p.id));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('All records')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(Space.gutter, Space.s, Space.gutter, Space.s),
            child: TextField(
              decoration: const InputDecoration(
                hintText: 'Search university name',
                prefixIcon: Icon(Icons.search_rounded, size: 20),
              ),
              onChanged: (v) {
                _text = v;
                _debounce?.cancel();
                _debounce = Timer(const Duration(milliseconds: 350), _load);
              },
            ),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: Space.gutter),
            child: Row(
              children: [
                for (final c in <City?>[null, ...City.values])
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(c?.label ?? 'All'),
                      selected: _city == c,
                      showCheckmark: false,
                      onSelected: (_) {
                        setState(() => _city = c);
                        _load();
                      },
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: Space.s),
          Expanded(child: _list(context)),
        ],
      ),
    );
  }

  Widget _list(BuildContext context) {
    if (_error != null && _unis == null) return LoadError(error: _error!, onRetry: _load);
    if (_unis == null) return const Center(child: CircularProgressIndicator(strokeWidth: 2));
    if (_unis!.isEmpty) {
      return const EmptyState(kicker: 'No records', title: 'Nothing matches.', body: 'Try another city or name.');
    }
    final t = Theme.of(context).textTheme;
    final pal = Palette.of(context);
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView.builder(
        padding: const EdgeInsets.only(bottom: Space.xxl),
        itemCount: _unis!.length,
        itemBuilder: (context, i) {
          final u = _unis![i];
          final progs = _programs[u.id];
          return Container(
            decoration: BoxDecoration(
              border: Border(bottom: BorderSide(color: pal.rule)),
            ),
            child: ExpansionTile(
              key: PageStorageKey(u.id),
              tilePadding: const EdgeInsets.symmetric(horizontal: Space.gutter),
              childrenPadding: const EdgeInsets.only(bottom: Space.s),
              shape: const Border(),
              collapsedShape: const Border(),
              onExpansionChanged: (open) {
                if (open && progs == null) _loadPrograms(u.id);
              },
              title: Text(u.name, style: t.titleMedium),
              subtitle: Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: [
                    Tag(u.city.code, color: pal.cityAccent(context, u.city)),
                    Tag(
                      u.status.name,
                      color: u.status == RecordStatus.pending ? Theme.of(context).colorScheme.error : pal.text3,
                    ),
                    if (u.locked) Tag('locked', color: pal.text3),
                  ],
                ),
              ),
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: Space.gutter - 8),
                  child: Row(
                    children: [
                      TextButton.icon(
                        onPressed: () => _editUni(u),
                        icon: const Icon(Icons.edit_outlined, size: 17),
                        label: const Text('Edit university'),
                      ),
                      const Spacer(),
                      TextButton(
                        style: TextButton.styleFrom(foregroundColor: Theme.of(context).colorScheme.error),
                        onPressed: () => _removeUni(u),
                        child: const Text('Remove'),
                      ),
                    ],
                  ),
                ),
                if (progs == null)
                  const Padding(
                    padding: EdgeInsets.all(Space.m),
                    child: SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)),
                  )
                else if (progs.isEmpty)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(Space.gutter, 0, Space.gutter, Space.s),
                    child: Text('No programs.', style: t.bodySmall),
                  )
                else
                  for (final p in progs)
                    ListTile(
                      contentPadding: const EdgeInsets.only(left: Space.gutter + 8, right: Space.s),
                      dense: true,
                      title: Text(p.name),
                      subtitle: Text(
                        '${p.level.short} · ${Fmt.pkrShort(p.feePerSemester)}/sem · ${p.status.name}${p.locked ? ' · locked' : ''}',
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            tooltip: 'Edit',
                            icon: const Icon(Icons.edit_outlined, size: 19),
                            onPressed: () => _editProgram(p),
                          ),
                          IconButton(
                            tooltip: 'Remove',
                            icon: Icon(
                              Icons.delete_outline_rounded,
                              size: 19,
                              color: Theme.of(context).colorScheme.error,
                            ),
                            onPressed: () => _removeProgram(p),
                          ),
                        ],
                      ),
                    ),
              ],
            ),
          );
        },
      ),
    );
  }
}
