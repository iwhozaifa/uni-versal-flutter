import 'package:material_ui/material_ui.dart';

import '../../../app.dart';
import '../../../core/theme/city_palette.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/widgets/editorial.dart';
import '../../data_backend/models/university.dart';
import '../auth/auth_layout.dart' show Validators;
import 'admin_widgets.dart';
import 'record_validators.dart';

class EditUniversityScreen extends StatefulWidget {
  const EditUniversityScreen({super.key, required this.university});
  final University university;

  @override
  State<EditUniversityScreen> createState() => _EditUniversityScreenState();
}

class _EditUniversityScreenState extends State<EditUniversityScreen> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.university.name);
  late final _address = TextEditingController(text: widget.university.address);
  late final _website = TextEditingController(text: widget.university.website);
  late final _image = TextEditingController(text: widget.university.imageUrl);
  late final _maps = TextEditingController(text: widget.university.mapsQuery);
  late final _scholarships = TextEditingController(text: widget.university.scholarships);
  late City _city = widget.university.city;
  late String? _sector = widget.university.sector;
  bool _busy = false;

  @override
  void dispose() {
    for (final c in [_name, _address, _website, _image, _maps, _scholarships]) {
      c.dispose();
    }
    super.dispose();
  }

  String? _clean(TextEditingController c) => c.text.trim().isEmpty ? null : c.text.trim();

  Future<void> _save() async {
    if (!_form.currentState!.validate()) {
      AppScope.read(context).toast('Fix the highlighted fields first.');
      return;
    }
    setState(() => _busy = true);
    final updated = University(
      id: widget.university.id,
      name: _name.text.trim(),
      city: _city,
      hecId: widget.university.hecId,
      sector: _sector,
      address: _clean(_address),
      website: _clean(_website),
      imageUrl: _clean(_image),
      mapsQuery: _clean(_maps),
      scholarships: _clean(_scholarships),
    );
    final ok = await runAdminAction(
      context,
      () => AppScope.read(context).repo.updateUniversity(updated),
      success: 'Saved and locked ${updated.name}',
    );
    if (!mounted) return;
    setState(() => _busy = false);
    if (ok) Navigator.of(context).pop(true);
  }

  Future<void> _remove() async {
    final u = widget.university;
    if (!await confirmRemove(context, what: 'university', name: u.name)) return;
    if (!mounted) return;
    final ok = await runAdminAction(
      context,
      () => AppScope.read(context).repo.removeUniversity(u.id),
      success: 'Removed ${u.name}',
    );
    if (ok && mounted) Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    const gap = SizedBox(height: Space.m - 2);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Edit university'),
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
            if (widget.university.locked)
              const Padding(
                padding: EdgeInsets.only(bottom: Space.m),
                child: Kicker('Locked — the crawler leaves this record alone', dot: true),
              ),
            TextFormField(
              controller: _name,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(labelText: 'Name'),
              validator: (v) => Validators.required(v, 'Name'),
            ),
            gap,
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<City>(
                    initialValue: _city,
                    decoration: const InputDecoration(labelText: 'City'),
                    items: [for (final c in City.values) DropdownMenuItem(value: c, child: Text(c.label))],
                    onChanged: (c) => setState(() => _city = c ?? _city),
                  ),
                ),
                const SizedBox(width: Space.s + 2),
                Expanded(
                  child: DropdownButtonFormField<String?>(
                    initialValue: _sector,
                    decoration: const InputDecoration(labelText: 'Sector'),
                    items: const [
                      DropdownMenuItem(value: null, child: Text('Unknown')),
                      DropdownMenuItem(value: 'Public', child: Text('Public')),
                      DropdownMenuItem(value: 'Private', child: Text('Private')),
                    ],
                    onChanged: (s) => setState(() => _sector = s),
                  ),
                ),
              ],
            ),
            gap,
            TextFormField(
              controller: _address,
              decoration: const InputDecoration(labelText: 'Address / area', hintText: 'e.g. H-12, Islamabad'),
            ),
            gap,
            TextFormField(
              controller: _website,
              keyboardType: TextInputType.url,
              decoration: const InputDecoration(labelText: 'Website'),
              validator: RecordValidators.url,
            ),
            gap,
            TextFormField(
              controller: _image,
              keyboardType: TextInputType.url,
              decoration: const InputDecoration(
                labelText: 'Logo or cover image URL',
                helperText: 'Leave empty to use the generated cover',
              ),
              validator: RecordValidators.url,
            ),
            gap,
            TextFormField(
              controller: _maps,
              decoration: const InputDecoration(
                labelText: 'Google Maps search text',
                helperText: 'Optional — defaults to name, address and city',
              ),
            ),
            gap,
            TextFormField(
              controller: _scholarships,
              minLines: 3,
              maxLines: 8,
              decoration: const InputDecoration(labelText: 'Scholarships & financial aid', alignLabelWithHint: true),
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
