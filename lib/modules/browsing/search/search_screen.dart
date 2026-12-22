import 'package:material_ui/material_ui.dart';

import '../../../core/async_view.dart';
import '../../../core/theme.dart';
import '../../../core/widgets.dart';
import '../../data_backend/models/program.dart';
import '../../data_backend/models/university.dart';
import '../../data_backend/supabase_repo.dart';
import '../../matching/student.dart';
import 'catalogue_search.dart';

/// Search as you type, with every filter in one sheet. A tab, and a page of its own from Home.
class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key, this.field, this.pushed = false});

  /// Field to start filtered on.
  final Field? field;

  /// Opened from Home: shows a back button, and the keyboard unless a field was chosen.
  final bool pushed;

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final _text = TextEditingController();
  late final _filters = SearchFilters()..field = widget.field;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _clear() => setState(() {
    _text.clear();
    for (final (_, clear) in _filters.active) {
      clear();
    }
  });

  @override
  Widget build(BuildContext context) {
    final active = _filters.active;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
          child: Row(
            spacing: 8,
            children: [
              if (widget.pushed) backButton(context),
              Expanded(
                child: TextField(
                  controller: _text,
                  autofocus: widget.pushed && widget.field == null,
                  decoration: InputDecoration(
                    prefixIcon: const Icon(Icons.search),
                    hintText: 'Program or university',
                    suffixIcon: _text.text.isEmpty
                        ? null
                        : IconButton(
                            tooltip: 'Clear search',
                            icon: const Icon(Icons.close),
                            onPressed: () => setState(_text.clear),
                          ),
                  ),
                  textInputAction: TextInputAction.search,
                  onChanged: (_) => setState(() {}),
                ),
              ),
              Badge(
                isLabelVisible: active.isNotEmpty,
                backgroundColor: AppTheme.accent,
                label: Text('${active.length}'),
                child: RoundIcon(Icons.tune, 'Filters', _openFilters),
              ),
            ],
          ),
        ),
        if (active.isNotEmpty)
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
            child: Row(
              spacing: 8,
              children: [
                for (final (label, clear) in active)
                  InputChip(
                    label: Text(label),
                    deleteButtonTooltipMessage: 'Remove $label',
                    onDeleted: () => setState(clear),
                  ),
              ],
            ),
          ),
        Expanded(
          child: AsyncView(() => (repo.universities(), repo.programs()).wait, ((List<University>, List<Program>) all) {
            final (unis, programs) = searchCatalogue(_text.text, _filters, all.$1, all.$2);
            // Someone typing usually wants a program; an empty search lists universities with programs first.
            final rows = <Widget Function()>[
              if (unis.isEmpty && programs.isEmpty)
                () => Column(
                  children: [
                    const SizedBox(height: 48),
                    const Icon(Icons.search_off, size: 48, color: AppTheme.muted),
                    const SizedBox(height: 12),
                    const Text('Nothing matches. Try fewer words or filters.', textAlign: TextAlign.center),
                    TextButton(onPressed: _clear, child: const Text('Clear search and filters')),
                  ],
                ),
              if (unis.isNotEmpty && _text.text.trim().isNotEmpty) ...[
                () => SectionTitle('Universities (${unis.length})'),
                for (final u in unis) () => UniCard(u),
              ],
              if (programs.isNotEmpty) ...[
                () => SectionTitle('Programs (${programs.length})'),
                for (final p in programs) () => ProgramCard(p),
              ],
              if (unis.isNotEmpty && _text.text.trim().isEmpty) ...[
                () => SectionTitle('Universities (${unis.length})'),
                for (final u in unis) () => UniCard(u),
              ],
            ];
            return ListView.builder(
              // A new search starts at the top instead of keeping the old position.
              key: ValueKey((_text.text, [for (final a in _filters.active) a.$1].join())),
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: EdgeInsets.fromLTRB(20, 0, 20, dockSpace(context)),
              itemCount: rows.length,
              itemBuilder: (_, i) => rows[i](),
            );
          }),
        ),
      ],
    );
  }

  void _openFilters() {
    FocusScope.of(context).unfocus();
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => StatefulBuilder(
        builder: (context, setSheet) {
          void apply(VoidCallback fn) {
            setSheet(fn);
            setState(() {});
          }

          // Tapping the selected chip clears that filter.
          Widget group<T>(String title, Map<T, String> options, T? selected, ValueChanged<T?> set) => Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SectionTitle(title),
              Wrap(
                spacing: 8,
                children: [
                  for (final MapEntry(:key, :value) in options.entries)
                    ChoiceChip(
                      label: Text(value),
                      selected: key == selected,
                      onSelected: (on) => apply(() => set(on ? key : null)),
                    ),
                ],
              ),
            ],
          );
          final f = _filters;
          return Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      group('Show', {true: 'Universities', false: 'Programs'}, f.unis, (v) => f.unis = v),
                      group('Level', {for (final l in Level.values) l: l.label}, f.level, (v) => f.level = v),
                      group('City', {for (final c in City.values) c: c.label}, f.city, (v) => f.city = v),
                      group('Field', {for (final x in Field.values) x: x.label}, f.field, (v) => f.field = v),
                      group('Fee per semester', SearchFilters.feeCaps, f.maxFee, (v) => f.maxFee = v),
                      const Text(
                        'A fee filter leaves out programs that publish no fee.',
                        style: TextStyle(color: AppTheme.muted, fontSize: 13),
                      ),
                    ],
                  ),
                ),
              ),
              SafeArea(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
                  child: Row(
                    spacing: 12,
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: f.active.isEmpty
                              ? null
                              : () => apply(() {
                                  for (final (_, clear) in f.active) {
                                    clear();
                                  }
                                }),
                          child: const Text('Clear all'),
                        ),
                      ),
                      Expanded(
                        child: FilledButton(onPressed: () => Navigator.pop(context), child: const Text('Show results')),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
