import 'package:material_ui/material_ui.dart';

import '../../../app.dart';
import '../routes/routes.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/utils/format.dart';
import '../../../core/widgets/editorial.dart';
import '../../../core/widgets/empty_state.dart';
import '../../data_backend/models/program.dart';
import '../../data_backend/models/university.dart';
import 'admin_widgets.dart';

/// Pending crawled records. Approve publishes; Edit opens the form; Reject removes.
class ReviewQueueScreen extends StatefulWidget {
  const ReviewQueueScreen({super.key});

  @override
  State<ReviewQueueScreen> createState() => _ReviewQueueScreenState();
}

class _ReviewQueueScreenState extends State<ReviewQueueScreen> {
  List<University>? _unis;
  List<Program>? _programs;
  Object? _error;
  final Set<String> _busy = {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _error = null);
    try {
      final q = await AppScope.read(context).repo.pendingQueue();
      if (!mounted) return;
      setState(() {
        _unis = q.universities;
        _programs = q.programs;
      });
    } catch (e) {
      if (mounted) setState(() => _error = e);
    }
  }

  Future<void> _act(String id, Future<void> Function() action, String success) async {
    setState(() => _busy.add(id));
    final ok = await runAdminAction(context, action, success: success);
    if (!mounted) return;
    setState(() {
      _busy.remove(id);
      if (ok) {
        _unis?.removeWhere((u) => u.id == id);
        _programs?.removeWhere((p) => p.id == id);
      }
    });
  }

  Future<void> _approveUni(University u) =>
      _act(u.id, () => AppScope.read(context).repo.approveUniversity(u.id), 'Approved ${u.name}');

  Future<void> _rejectUni(University u) async {
    if (!await confirmRemove(context, what: 'university', name: u.name)) return;
    if (!mounted) return;
    await _act(u.id, () => AppScope.read(context).repo.removeUniversity(u.id), 'Removed ${u.name}');
  }

  Future<void> _editUni(University u) async {
    final saved = await Navigator.of(context).pushNamed<bool>(Routes.adminEditUniversity, arguments: u);
    if (saved == true) _load();
  }

  Future<void> _approveProgram(Program p) =>
      _act(p.id, () => AppScope.read(context).repo.approveProgram(p.id), 'Approved ${p.name}');

  Future<void> _rejectProgram(Program p) async {
    if (!await confirmRemove(context, what: 'program', name: p.name)) return;
    if (!mounted) return;
    await _act(p.id, () => AppScope.read(context).repo.removeProgram(p.id), 'Removed ${p.name}');
  }

  Future<void> _editProgram(Program p) async {
    final saved = await Navigator.of(context).pushNamed<bool>(Routes.adminEditProgram, arguments: p);
    if (saved == true) _load();
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Review queue'),
          bottom: TabBar(
            tabs: [
              Tab(text: 'Universities  ${_unis?.length ?? ''}'),
              Tab(text: 'Programs  ${_programs?.length ?? ''}'),
            ],
          ),
        ),
        body: _error != null && _unis == null
            ? LoadError(error: _error!, onRetry: _load)
            : _unis == null
            ? const Center(child: CircularProgressIndicator(strokeWidth: 2))
            : TabBarView(children: [_uniTab(), _programTab()]),
      ),
    );
  }

  Widget _uniTab() {
    final list = _unis!;
    if (list.isEmpty) return _clear('universities');
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(Space.gutter, Space.m, Space.gutter, Space.xxl),
        itemCount: list.length,
        separatorBuilder: (_, _) => const SizedBox(height: Space.m),
        itemBuilder: (context, i) {
          final u = list[i];
          return _ReviewCard(
            busy: _busy.contains(u.id),
            kicker: '${u.city.label}${u.sector != null ? ' · ${u.sector}' : ''}',
            title: u.name,
            lines: [
              if (u.address?.isNotEmpty ?? false) u.address!,
              if (u.website?.isNotEmpty ?? false) u.website!,
              if (u.hecId != null) 'HEC ref ${u.hecId}',
            ],
            onApprove: () => _approveUni(u),
            onEdit: () => _editUni(u),
            onReject: () => _rejectUni(u),
          );
        },
      ),
    );
  }

  Widget _programTab() {
    final list = _programs!;
    if (list.isEmpty) return _clear('programs');
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(Space.gutter, Space.m, Space.gutter, Space.xxl),
        itemCount: list.length,
        separatorBuilder: (_, _) => const SizedBox(height: Space.m),
        itemBuilder: (context, i) {
          final p = list[i];
          return _ReviewCard(
            busy: _busy.contains(p.id),
            kicker: '${p.level.short} · ${p.universityName ?? ''}',
            title: p.name,
            lines: [
              'Fee: ${Fmt.pkr(p.feePerSemester)}/sem${p.feeRaw != null ? ' (“${p.feeRaw}”)' : ''}',
              'Dates: ${Fmt.date(p.admissionOpen)} → ${Fmt.date(p.admissionDeadline)}',
              if (p.eligibility?.isNotEmpty ?? false) 'Eligibility: ${p.eligibility}',
              '${p.curriculum.length} curriculum lines',
            ],
            onApprove: () => _approveProgram(p),
            onEdit: () => _editProgram(p),
            onReject: () => _rejectProgram(p),
          );
        },
      ),
    );
  }

  Widget _clear(String what) => EmptyState(
    glyph: '✓',
    kicker: 'Queue empty',
    title: 'No $what waiting.',
    body: 'New records land here after each crawl.',
  );
}

class _ReviewCard extends StatelessWidget {
  const _ReviewCard({
    required this.kicker,
    required this.title,
    required this.lines,
    required this.onApprove,
    required this.onEdit,
    required this.onReject,
    required this.busy,
  });

  final String kicker;
  final String title;
  final List<String> lines;
  final VoidCallback onApprove;
  final VoidCallback onEdit;
  final VoidCallback onReject;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final pal = Palette.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 8, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Kicker(kicker),
                  const SizedBox(height: 6),
                  Text(title, style: t.headlineSmall),
                  const SizedBox(height: 8),
                  for (final l in lines)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 3),
                      child: Text(
                        l,
                        style: t.bodySmall!.copyWith(color: pal.text2),
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                if (busy)
                  const Padding(
                    padding: EdgeInsets.all(12),
                    child: SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)),
                  )
                else
                  TextButton.icon(
                    onPressed: onApprove,
                    icon: const Icon(Icons.check_rounded, size: 18),
                    label: const Text('Approve'),
                  ),
                TextButton(
                  onPressed: busy ? null : onEdit,
                  style: TextButton.styleFrom(foregroundColor: pal.text1),
                  child: const Text('Edit'),
                ),
                const Spacer(),
                TextButton(
                  onPressed: busy ? null : onReject,
                  style: TextButton.styleFrom(foregroundColor: Theme.of(context).colorScheme.error),
                  child: const Text('Reject'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
