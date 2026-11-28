import 'dart:async';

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
import '../../data_backend/supabase_repo.dart';
import 'filter_sheet.dart';

/// Search across all cities by university name, program, level and fee.
class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  static const _suggestions = [
    'Computer Science',
    'Software Engineering',
    'Electrical',
    'BBA',
    'Data Science',
    'Psychology',
    'Architecture',
  ];

  final _text = TextEditingController();
  SearchQuery _query = const SearchQuery();
  SearchResults? _results;
  Object? _error;
  bool _loading = false;
  Timer? _debounce;
  int _requestId = 0;

  @override
  void dispose() {
    _debounce?.cancel();
    _text.dispose();
    super.dispose();
  }

  void _onText(String v) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), () => _run(_query.copyWith(text: v)));
  }

  Future<void> _run(SearchQuery q) async {
    setState(() {
      _query = q;
      _error = null;
    });
    if (q.isEmpty) {
      setState(() {
        _results = null;
        _loading = false;
      });
      return;
    }
    final id = ++_requestId;
    setState(() => _loading = true);
    try {
      final r = await AppScope.read(context).repo.search(q);
      if (!mounted || id != _requestId) return; // a newer search started
      setState(() => _results = r);
    } catch (e) {
      if (mounted && id == _requestId) setState(() => _error = e);
    } finally {
      if (mounted && id == _requestId) setState(() => _loading = false);
    }
  }

  Future<void> _openFilters() async {
    final q = await FilterSheet.show(context, _query);
    if (q != null) _run(q);
  }

  void _suggest(String s) {
    _text.text = s;
    _text.selection = TextSelection.collapsed(offset: s.length);
    _run(_query.copyWith(text: s));
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final pal = Palette.of(context);
    final filters = _query.activeFilterCount;

    return Column(
      children: [
        const TopBar(),
        Padding(
          padding: const EdgeInsets.fromLTRB(Space.gutter, Space.s, Space.gutter, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text.rich(
                TextSpan(
                  children: [
                    const TextSpan(text: 'Find a '),
                    TextSpan(
                      text: 'program.',
                      style: TextStyle(fontStyle: FontStyle.italic, color: pal.accent),
                    ),
                  ],
                ),
                style: t.displayMedium,
              ),
              const SizedBox(height: Space.m),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _text,
                      onChanged: _onText,
                      onSubmitted: (v) => _run(_query.copyWith(text: v)),
                      textInputAction: TextInputAction.search,
                      decoration: InputDecoration(
                        hintText: 'University or program',
                        prefixIcon: const Icon(Icons.search_rounded, size: 20),
                        suffixIcon: _text.text.isEmpty
                            ? null
                            : IconButton(
                                tooltip: 'Clear',
                                icon: const Icon(Icons.close_rounded, size: 18),
                                onPressed: () {
                                  _text.clear();
                                  _run(_query.copyWith(text: ''));
                                },
                              ),
                      ),
                    ),
                  ),
                  const SizedBox(width: Space.s),
                  SizedBox(
                    height: 54,
                    child: OutlinedButton(
                      onPressed: _openFilters,
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        backgroundColor: filters > 0 ? pal.text1 : null,
                        foregroundColor: filters > 0 ? Theme.of(context).scaffoldBackgroundColor : null,
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.tune_rounded, size: 19),
                          if (filters > 0) ...[const SizedBox(width: 6), Text('$filters')],
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              if (filters > 0) ...[const SizedBox(height: Space.s + 2), _ActiveFilters(query: _query, onChanged: _run)],
            ],
          ),
        ),
        // Only build the indeterminate bar while loading — it animates forever otherwise.
        Padding(
          padding: const EdgeInsets.only(top: Space.s),
          child: SizedBox(height: 1.5, child: _loading ? const LinearProgressIndicator(minHeight: 1.5) : null),
        ),
        Expanded(child: _body(context)),
      ],
    );
  }

  Widget _body(BuildContext context) {
    final t = Theme.of(context).textTheme;

    if (_error != null) {
      return LoadError(error: _error!, onRetry: () => _run(_query));
    }

    if (_results == null) {
      return ListView(
        padding: const EdgeInsets.fromLTRB(Space.gutter, Space.l, Space.gutter, Space.xl),
        children: [
          const Kicker('Popular searches'),
          const SizedBox(height: Space.s + 2),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [for (final s in _suggestions) ActionChip(label: Text(s), onPressed: () => _suggest(s))],
          ),
          const SizedBox(height: Space.xl),
          const Kicker('Tip'),
          const SizedBox(height: Space.s),
          Text(
            'Use the filter button to set a fee range. A program under Rs 1.5 lac per semester is often a public university.',
            style: t.bodyMedium,
          ),
        ],
      );
    }

    final r = _results!;
    if (r.isEmpty) {
      return const EmptyState(
        glyph: '∅',
        kicker: 'No results',
        title: 'Nothing matches that, yet.',
        body: 'Try a broader term like “Engineering”, or widen the fee range.',
      );
    }

    return ListView(
      padding: const EdgeInsets.only(top: Space.m, bottom: Space.xxl),
      children: [
        if (r.universities.isNotEmpty) ...[
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: Space.gutter),
            child: Kicker('Universities · ${r.universities.length}'),
          ),
          const SizedBox(height: Space.s + 2),
          SizedBox(
            // Cover is fixed; the text block grows with the system font size.
            height: 104 + MediaQuery.textScalerOf(context).scale(132),
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: Space.gutter),
              itemCount: r.universities.length,
              separatorBuilder: (_, _) => const SizedBox(width: Space.m),
              itemBuilder: (context, i) => SizedBox(
                width: 280,
                child: UniversityCard(
                  university: r.universities[i],
                  compact: true,
                  onTap: () => Navigator.of(context).pushNamed(Routes.university, arguments: r.universities[i]),
                ),
              ),
            ),
          ),
          const SizedBox(height: Space.l),
        ],
        if (r.programs.isNotEmpty) ...[
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: Space.gutter),
            child: Row(
              children: [
                Expanded(child: Kicker('Programs · ${r.programs.length}${r.programs.length >= 80 ? '+' : ''}')),
                Kicker('Lowest fee first'),
              ],
            ),
          ),
          const SizedBox(height: Space.xs),
          const Rule(indent: Space.gutter),
          for (var i = 0; i < r.programs.length; i++)
            StaggerIn(
              key: ValueKey(r.programs[i].id),
              index: i,
              child: ProgramRow(
                program: r.programs[i],
                showUniversity: true,
                onTap: () => Navigator.of(context).pushNamed(Routes.program, arguments: r.programs[i]),
              ),
            ),
        ],
      ],
    );
  }
}

/// Removable chips for each active filter.
class _ActiveFilters extends StatelessWidget {
  const _ActiveFilters({required this.query, required this.onChanged});
  final SearchQuery query;
  final ValueChanged<SearchQuery> onChanged;

  @override
  Widget build(BuildContext context) {
    final q = query;
    String feeLabel() {
      if (q.minFee != null && q.maxFee != null) return '${Fmt.pkrShort(q.minFee)} – ${Fmt.pkrShort(q.maxFee)}';
      if (q.maxFee != null) return 'Under ${Fmt.pkrShort(q.maxFee)}';
      return 'Over ${Fmt.pkrShort(q.minFee)}';
    }

    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: [
        if (q.level != null)
          InputChip(
            label: Text(q.level!.label),
            onDeleted: () => onChanged(q.copyWith(level: () => null)),
          ),
        if (q.city != null)
          InputChip(
            label: Text(q.city!.label),
            onDeleted: () => onChanged(q.copyWith(city: () => null)),
          ),
        if (q.minFee != null || q.maxFee != null)
          InputChip(
            label: Text(feeLabel()),
            onDeleted: () => onChanged(q.copyWith(minFee: () => null, maxFee: () => null)),
          ),
      ],
    );
  }
}
