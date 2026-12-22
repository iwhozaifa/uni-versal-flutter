import 'package:material_ui/material_ui.dart';

import '../../../app.dart';
import '../../data_backend/models/program.dart';
import '../../../core/async_view.dart';
import '../../data_backend/models/university.dart';
import '../../data_backend/supabase_repo.dart';
import '../routes/routes.dart';

/// Pending crawled records. Admins approve, edit (programs) or remove each one.
class ReviewQueueScreen extends StatefulWidget {
  const ReviewQueueScreen({super.key});

  @override
  State<ReviewQueueScreen> createState() => _ReviewQueueScreenState();
}

class _ReviewQueueScreenState extends State<ReviewQueueScreen> {
  int _loads = 0;

  void _reload() => setState(() => _loads++);

  Future<void> _run(Future<void> Function() action, String done) async {
    final app = AppScope.of(context);
    try {
      await action();
      app.toast(done);
    } catch (_) {
      app.toast("Couldn't update this record. Check your connection and try again.");
    }
    _reload();
  }

  Future<void> _remove(String table, String id, String name) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text('Remove $name?'),
        content: const Text('It will be hidden from students and the crawler will not add it back.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(c, true), child: const Text('Remove')),
        ],
      ),
    );
    if (ok ?? false) await _run(() => repo.remove(table, id), 'Removed $name');
  }

  Future<void> _edit(Program p) async {
    await Navigator.of(context).pushNamed(Routes.adminEditProgram, arguments: p);
    _reload();
  }

  Widget _row(String table, String id, String name, String subtitle, [VoidCallback? onEdit]) => ListTile(
    title: Text(name),
    subtitle: Text(subtitle),
    trailing: Wrap(
      children: [
        IconButton(
          tooltip: 'Approve',
          icon: const Icon(Icons.check),
          onPressed: () => _run(() => repo.approve(table, id), 'Approved $name'),
        ),
        if (onEdit != null) IconButton(tooltip: 'Edit', icon: const Icon(Icons.edit), onPressed: onEdit),
        IconButton(tooltip: 'Remove', icon: const Icon(Icons.delete), onPressed: () => _remove(table, id, name)),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Review queue')),
    body: AsyncView(key: ValueKey(_loads), repo.pendingQueue, ((List<University>, List<Program>) q) {
      final (unis, programs) = q;
      return ListView(
        children: [
          if (unis.isEmpty && programs.isEmpty) const ListTile(title: Text('Nothing to review.')),
          for (final u in unis) _row('universities', u.id, u.name, 'University · ${u.city.label}'),
          for (final p in programs) _row('programs', p.id, p.name, p.universityName ?? '', () => _edit(p)),
        ],
      );
    }),
  );
}
