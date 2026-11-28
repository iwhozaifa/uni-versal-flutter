import 'package:material_ui/material_ui.dart';

import '../../../app.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/utils/format.dart';
import '../../../core/widgets/editorial.dart';
import '../../data_backend/models/program.dart';
import '../auth/auth_layout.dart' show Validators;
import 'admin_widgets.dart';
import 'record_validators.dart';

class EditProgramScreen extends StatefulWidget {
  const EditProgramScreen({super.key, required this.program});
  final Program program;

  @override
  State<EditProgramScreen> createState() => _EditProgramScreenState();
}

class _EditProgramScreenState extends State<EditProgramScreen> {
  final _form = GlobalKey<FormState>();
  late final p = widget.program;
  late final _name = TextEditingController(text: p.name);
  late final _discipline = TextEditingController(text: p.discipline);
  late final _duration = TextEditingController(text: p.duration);
  late final _eligibility = TextEditingController(text: p.eligibility);
  late final _curriculum = TextEditingController(text: p.curriculum.join('\n'));
  late final _fee = TextEditingController(text: p.feePerSemester?.toString());
  late final _feeRaw = TextEditingController(text: p.feeRaw);
  late final _expected = TextEditingController(text: p.expectedOpening);
  late final _scholarships = TextEditingController(text: p.scholarships);
  late Level _level = p.level;
  late DateTime? _open = p.admissionOpen;
  late DateTime? _deadline = p.admissionDeadline;
  bool _busy = false;

  @override
  void dispose() {
    for (final c in [
      _name,
      _discipline,
      _duration,
      _eligibility,
      _curriculum,
      _fee,
      _feeRaw,
      _expected,
      _scholarships,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  String? _clean(TextEditingController c) => c.text.trim().isEmpty ? null : c.text.trim();

  Future<void> _pick({required bool open}) async {
    final now = DateTime.now();
    final current = open ? _open : _deadline;
    final picked = await showDatePicker(
      context: context,
      initialDate: current ?? (open ? now : (_open ?? now)),
      firstDate: DateTime(now.year - 2),
      lastDate: DateTime(now.year + 3),
      helpText: open ? 'Applications open' : 'Application deadline',
    );
    if (picked == null) return;
    setState(() => open ? _open = picked : _deadline = picked);
    _form.currentState?.validate();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) {
      AppScope.read(context).toast('Fix the highlighted fields first.');
      return;
    }
    setState(() => _busy = true);
    final updated = Program(
      id: p.id,
      universityId: p.universityId,
      name: _name.text.trim(),
      level: _level,
      discipline: _clean(_discipline),
      duration: _clean(_duration),
      eligibility: _clean(_eligibility),
      curriculum: _curriculum.text.split('\n').map((l) => l.trim()).where((l) => l.isNotEmpty).toList(),
      feePerSemester: RecordValidators.parseFee(_fee.text),
      feeRaw: _clean(_feeRaw),
      admissionOpen: _open,
      admissionDeadline: _deadline,
      expectedOpening: _clean(_expected),
      scholarships: _clean(_scholarships),
      universityName: p.universityName,
      universityCity: p.universityCity,
    );
    final ok = await runAdminAction(
      context,
      () => AppScope.read(context).repo.updateProgram(updated),
      success: 'Saved and locked ${updated.name}',
    );
    if (!mounted) return;
    setState(() => _busy = false);
    if (ok) Navigator.of(context).pop(true);
  }

  Future<void> _remove() async {
    if (!await confirmRemove(context, what: 'program', name: p.name)) return;
    if (!mounted) return;
    final ok = await runAdminAction(
      context,
      () => AppScope.read(context).repo.removeProgram(p.id),
      success: 'Removed ${p.name}',
    );
    if (ok && mounted) Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    const gap = SizedBox(height: Space.m - 2);
    final t = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Edit program'),
        actions: [
          IconButton(
            tooltip: 'Remove',
            onPressed: _busy ? null : _remove,
            icon: Icon(Icons.delete_outline_rounded, color: Theme.of(context).colorScheme.error),
          ),
        ],
      ),
      body: Form(
        key: _form,
        autovalidateMode: AutovalidateMode.onUserInteraction,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(Space.gutter, Space.m, Space.gutter, Space.xxl),
          children: [
            if (p.universityName != null) ...[Kicker(p.universityName!, dot: true), const SizedBox(height: Space.m)],
            TextFormField(
              controller: _name,
              decoration: const InputDecoration(labelText: 'Program name'),
              validator: (v) => Validators.required(v, 'Program name'),
            ),
            gap,
            SegmentedButton<Level>(
              showSelectedIcon: false,
              segments: [for (final l in Level.values) ButtonSegment(value: l, label: Text(l.label))],
              selected: {_level},
              onSelectionChanged: (s) => setState(() => _level = s.first),
            ),
            gap,
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _discipline,
                    decoration: const InputDecoration(labelText: 'Discipline'),
                  ),
                ),
                const SizedBox(width: Space.s + 2),
                Expanded(
                  child: TextFormField(
                    controller: _duration,
                    decoration: const InputDecoration(labelText: 'Duration', hintText: '4 years'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: Space.l),
            const Kicker('Fee'),
            const SizedBox(height: Space.s),
            TextFormField(
              controller: _fee,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Per semester (PKR)', prefixText: 'Rs '),
              validator: RecordValidators.fee,
            ),
            gap,
            TextFormField(
              controller: _feeRaw,
              decoration: const InputDecoration(
                labelText: 'Fee as published',
                hintText: 'e.g. Rs 9,500 per credit hour',
              ),
            ),
            const SizedBox(height: Space.l),
            const Kicker('Admission dates'),
            const SizedBox(height: Space.s),
            Row(
              children: [
                Expanded(
                  child: _DateField(
                    label: 'Applications open',
                    value: _open,
                    onTap: () => _pick(open: true),
                    onClear: () => setState(() => _open = null),
                  ),
                ),
                const SizedBox(width: Space.s + 2),
                Expanded(
                  child: FormField<DateTime>(
                    validator: (_) => RecordValidators.deadline(_open, _deadline),
                    builder: (state) => Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _DateField(
                          label: 'Deadline',
                          value: _deadline,
                          error: state.hasError,
                          onTap: () => _pick(open: false),
                          onClear: () => setState(() => _deadline = null),
                        ),
                        if (state.hasError)
                          Padding(
                            padding: const EdgeInsets.only(top: 6, left: 4),
                            child: Text(
                              state.errorText!,
                              style: t.bodySmall!.copyWith(color: Theme.of(context).colorScheme.error),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            gap,
            TextFormField(
              controller: _expected,
              decoration: const InputDecoration(
                labelText: 'Expected opening (if no dates)',
                hintText: 'e.g. Usually opens in June',
              ),
            ),
            const SizedBox(height: Space.l),
            const Kicker('Details'),
            const SizedBox(height: Space.s),
            TextFormField(
              controller: _eligibility,
              minLines: 3,
              maxLines: 8,
              decoration: const InputDecoration(labelText: 'Eligibility criteria', alignLabelWithHint: true),
            ),
            gap,
            TextFormField(
              controller: _curriculum,
              minLines: 4,
              maxLines: 14,
              decoration: const InputDecoration(
                labelText: 'Curriculum',
                helperText: 'One course or semester per line',
                alignLabelWithHint: true,
              ),
            ),
            gap,
            TextFormField(
              controller: _scholarships,
              minLines: 2,
              maxLines: 6,
              decoration: const InputDecoration(labelText: 'Scholarships', alignLabelWithHint: true),
            ),
            const SizedBox(height: Space.l),
            FilledButton(
              onPressed: _busy ? null : _save,
              child: _busy
                  ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Text('Save, approve & lock'),
            ),
          ],
        ),
      ),
    );
  }
}

class _DateField extends StatelessWidget {
  const _DateField({
    required this.label,
    required this.value,
    required this.onTap,
    required this.onClear,
    this.error = false,
  });
  final String label;
  final DateTime? value;
  final VoidCallback onTap;
  final VoidCallback onClear;
  final bool error;

  @override
  Widget build(BuildContext context) {
    final pal = Palette.of(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(Radii.field),
      child: InputDecorator(
        isEmpty: value == null,
        decoration: InputDecoration(
          labelText: label,
          enabledBorder: error
              ? OutlineInputBorder(
                  borderRadius: BorderRadius.circular(Radii.field),
                  borderSide: BorderSide(color: Theme.of(context).colorScheme.error),
                )
              : null,
          suffixIcon: value == null
              ? Icon(Icons.calendar_today_outlined, size: 18, color: pal.text3)
              : IconButton(tooltip: 'Clear date', icon: const Icon(Icons.close_rounded, size: 18), onPressed: onClear),
        ),
        child: Text(value == null ? '' : Fmt.date(value)),
      ),
    );
  }
}
