import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/city_palette.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/utils/format.dart';
import '../../../core/widgets/editorial.dart';
import '../../data_backend/supabase_repo.dart';
import '../../data_backend/models/program.dart';

/// Bottom sheet with level, city and fee-range filters.
/// Returns the new [SearchQuery] (or null if dismissed).
class FilterSheet extends StatefulWidget {
  const FilterSheet({super.key, required this.initial});
  final SearchQuery initial;

  static const feeFloor = 0.0;
  static const feeCeiling = 1000000.0;

  static Future<SearchQuery?> show(BuildContext context, SearchQuery q) => showModalBottomSheet<SearchQuery>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => FilterSheet(initial: q),
  );

  @override
  State<FilterSheet> createState() => _FilterSheetState();
}

class _FilterSheetState extends State<FilterSheet> {
  late Level? _level = widget.initial.level;
  late City? _city = widget.initial.city;
  late RangeValues _fee = RangeValues(
    (widget.initial.minFee ?? FilterSheet.feeFloor).toDouble(),
    (widget.initial.maxFee ?? FilterSheet.feeCeiling).toDouble(),
  );

  bool get _feeIsAny => _fee.start <= FilterSheet.feeFloor && _fee.end >= FilterSheet.feeCeiling;

  void _apply() {
    Navigator.of(context).pop(
      widget.initial.copyWith(
        level: () => _level,
        city: () => _city,
        minFee: () => _fee.start <= FilterSheet.feeFloor ? null : _fee.start.round(),
        maxFee: () => _fee.end >= FilterSheet.feeCeiling ? null : _fee.end.round(),
      ),
    );
  }

  void _reset() => setState(() {
    _level = null;
    _city = null;
    _fee = const RangeValues(FilterSheet.feeFloor, FilterSheet.feeCeiling);
  });

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final pal = Palette.of(context);

    return Padding(
      padding: EdgeInsets.fromLTRB(Space.gutter, 0, Space.gutter, MediaQuery.paddingOf(context).bottom + Space.m),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text('Filters', style: t.headlineLarge)),
              TextButton(onPressed: _reset, child: const Text('Reset')),
            ],
          ),
          const SizedBox(height: Space.l),
          const Kicker('Level'),
          const SizedBox(height: Space.s),
          Wrap(
            spacing: 8,
            children: [
              for (final l in <Level?>[null, Level.ug, Level.ms])
                ChoiceChip(
                  label: Text(l == null ? 'Any level' : l.label),
                  selected: _level == l,
                  showCheckmark: false,
                  onSelected: (_) => setState(() => _level = l),
                ),
            ],
          ),
          const SizedBox(height: Space.l),
          const Kicker('City'),
          const SizedBox(height: Space.s),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              ChoiceChip(
                label: const Text('All cities'),
                selected: _city == null,
                showCheckmark: false,
                onSelected: (_) => setState(() => _city = null),
              ),
              for (final c in City.values)
                ChoiceChip(
                  avatar: Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(color: pal.cityAccent(context, c), shape: BoxShape.circle),
                  ),
                  label: Text(c.label),
                  selected: _city == c,
                  showCheckmark: false,
                  onSelected: (_) => setState(() => _city = c),
                ),
            ],
          ),
          const SizedBox(height: Space.l),
          Row(
            children: [
              const Expanded(child: Kicker('Fee per semester')),
              Text(
                _feeIsAny
                    ? 'Any'
                    : '${Fmt.pkrShort(_fee.start.round())} – ${_fee.end >= FilterSheet.feeCeiling ? 'no cap' : Fmt.pkrShort(_fee.end.round())}',
                style: t.titleMedium,
              ),
            ],
          ),
          RangeSlider(
            values: _fee,
            min: FilterSheet.feeFloor,
            max: FilterSheet.feeCeiling,
            divisions: 40,
            labels: RangeLabels(Fmt.pkrShort(_fee.start.round()), Fmt.pkrShort(_fee.end.round())),
            onChanged: (v) => setState(() => _fee = v),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Rs 0', style: t.bodySmall),
              Text('Rs 10 lac+', style: t.bodySmall),
            ],
          ),
          const SizedBox(height: Space.s),
          Text(
            'Fees are normalised to an estimated per-semester amount so universities can be compared fairly.',
            style: t.bodySmall,
          ),
          const SizedBox(height: Space.l),
          SizedBox(
            width: double.infinity,
            child: FilledButton(onPressed: _apply, child: const Text('Show results')),
          ),
        ],
      ),
    );
  }
}
