import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../data_backend/models/program.dart';
import 'matcher.dart';
import 'merit.dart';
import 'student.dart';

/// Estimates the merit aggregate for one program from the student's results and an entry test score.
class MeritScreen extends StatefulWidget {
  const MeritScreen({super.key, required this.program, required this.student});
  final Program program;
  final Student student;

  @override
  State<MeritScreen> createState() => _MeritScreenState();
}

class _MeritScreenState extends State<MeritScreen> {
  late final _known = MeritFormula.of(widget.program);
  late final _weights = [
    for (final w in [_known?.matric, _known?.inter, _known?.test]) TextEditingController(text: w?.toString()),
  ];
  double _test = 60;

  @override
  void dispose() {
    for (final c in _weights) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.student;
    final t = Theme.of(context).textTheme;
    final [matric, inter, test] = [for (final c in _weights) int.tryParse(c.text) ?? 0];
    final total = matric + inter + test;
    final result = total == 100
        ? MeritFormula(matric, inter, test, '').aggregate(s.secondaryPct!, s.higherPct!, _test)
        : null;

    Widget row(int i, String label, double value) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        spacing: 12,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: t.titleMedium),
                Text('You: ${pct(value)}', style: const TextStyle(color: AppTheme.muted)),
              ],
            ),
          ),
          SizedBox(
            width: 112,
            child: TextField(
              controller: _weights[i],
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(3)],
              decoration: const InputDecoration(labelText: 'Weight', suffixText: '%'),
              onChanged: (_) => setState(() {}),
            ),
          ),
        ],
      ),
    );

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
          children: [
            Header(
              'Merit estimate',
              subtitle: '${widget.program.name}\n${widget.program.universityName ?? ''}',
              leading: backButton(context),
            ),
            Card(
              color: AppTheme.accent,
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Your aggregate', style: TextStyle(color: Colors.white)),
                    const SizedBox(height: 4),
                    Text(
                      result == null ? 'Weights add up to $total%, not 100%' : pct(result),
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: result == null ? 18 : 44,
                        height: 1.1,
                        fontWeight: FontWeight.w700,
                        letterSpacing: result == null ? 0 : -1.5,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            SectionTitle('Entry test score: ${_test.round()}%'),
            Slider(
              value: _test,
              max: 100,
              divisions: 100,
              label: '${_test.round()}%',
              semanticFormatterCallback: (v) => '${v.round()} percent',
              onChanged: test == 0 ? null : (v) => setState(() => _test = v),
            ),
            if (test == 0 && total == 100)
              const Text('This formula has no entry test.', style: TextStyle(color: AppTheme.muted)),
            const SectionTitle('How it is weighted'),
            row(0, s.oLevel ? 'O Levels' : 'Matric', s.secondaryPct!),
            row(1, s.aLevel ? 'A Levels' : 'Intermediate${s.partOne ? ' Part I' : ''}', s.higherPct!),
            row(2, 'Entry test', _test),
            const SizedBox(height: 12),
            Text(
              '${_known?.source ?? "This program's formula isn't published online. Ask the department for the weights and enter them above."} '
              "This is an estimate, and last year's closing merit decides how it compares.",
              style: const TextStyle(color: AppTheme.muted, height: 1.4),
            ),
          ],
        ),
      ),
    );
  }
}
