import 'package:material_ui/material_ui.dart';

import '../../../app.dart';
import '../../../core/format.dart';
import '../../data_backend/models/program.dart';
import '../../data_backend/supabase_repo.dart';
import 'record_validators.dart';

/// Validated edit form. Saving approves and locks the program.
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
  late final _duration = TextEditingController(text: p.duration);
  late final _eligibility = TextEditingController(text: p.eligibility);
  late final _curriculum = TextEditingController(text: p.curriculum.join('\n'));
  late final _fee = TextEditingController(text: p.feePerSemester?.toString());
  late final _feeRaw = TextEditingController(text: p.feeRaw);
  late Level _level = p.level;
  late DateTime? _open = p.admissionOpen;
  late DateTime? _deadline = p.admissionDeadline;

  @override
  void dispose() {
    for (final c in [_name, _duration, _eligibility, _curriculum, _fee, _feeRaw]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<DateTime?> _pick(DateTime? current) => showDatePicker(
    context: context,
    initialDate: current ?? DateTime.now(),
    firstDate: DateTime(2020),
    lastDate: DateTime(2035),
  );

  String? _text(TextEditingController c) => c.text.trim().isEmpty ? null : c.text.trim();

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    final app = AppScope.of(context);
    final updated = Program(
      id: p.id,
      universityId: p.universityId,
      name: _name.text.trim(),
      level: _level,
      duration: _text(_duration),
      eligibility: _text(_eligibility),
      curriculum: [
        for (final l in _curriculum.text.split('\n'))
          if (l.trim().isNotEmpty) l.trim(),
      ],
      feePerSemester: RecordValidators.parseFee(_fee.text),
      feeRaw: _text(_feeRaw),
      admissionOpen: _open,
      admissionDeadline: _deadline,
    );
    try {
      await repo.updateProgram(updated);
      app.toast("Saved ${updated.name}. The crawler won't overwrite it.");
      if (mounted) Navigator.of(context).pop();
    } catch (_) {
      app.toast("Couldn't update this record. Check your connection and try again.");
    }
  }

  Widget _field(TextEditingController c, String label, {FormFieldValidator<String>? validator, int lines = 1}) =>
      TextFormField(
        controller: c,
        minLines: lines,
        maxLines: lines,
        validator: validator,
        decoration: InputDecoration(labelText: label),
      );

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Edit program')),
    body: Form(
      key: _form,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _field(_name, 'Program name', validator: (v) => v!.trim().isEmpty ? 'Required' : null),
          DropdownButtonFormField(
            initialValue: _level,
            decoration: const InputDecoration(labelText: 'Level'),
            items: [for (final l in Level.values) DropdownMenuItem(value: l, child: Text(l.label))],
            onChanged: (l) => _level = l!,
          ),
          _field(_duration, 'Duration'),
          _field(_eligibility, 'Eligibility', lines: 3),
          _field(_curriculum, 'Curriculum (one per line)', lines: 5),
          _field(_fee, 'Fee per semester (PKR)', validator: RecordValidators.fee),
          _field(_feeRaw, 'Fee as published'),
          ListTile(
            title: const Text('Applications open'),
            trailing: Text(Fmt.date(_open)),
            onTap: () async {
              final d = await _pick(_open);
              setState(() => _open = d ?? _open);
            },
          ),
          FormField<void>(
            validator: (_) => RecordValidators.deadline(_open, _deadline),
            builder: (state) => ListTile(
              title: const Text('Deadline'),
              subtitle: state.hasError
                  ? Text(state.errorText!, style: TextStyle(color: Theme.of(context).colorScheme.error))
                  : null,
              trailing: Text(Fmt.date(_deadline)),
              onTap: () async {
                final d = await _pick(_deadline);
                setState(() => _deadline = d ?? _deadline);
              },
            ),
          ),
          const SizedBox(height: 24),
          FilledButton(onPressed: _save, child: const Text('Save and approve')),
        ],
      ),
    ),
  );
}
