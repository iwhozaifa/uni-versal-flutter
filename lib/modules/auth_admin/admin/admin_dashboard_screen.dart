import 'package:material_ui/material_ui.dart';

import '../../../app.dart';
import '../routes/routes.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/widgets/editorial.dart';
import '../../../core/widgets/empty_state.dart';

class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  ({int pendingUnis, int pendingPrograms, int universities, int programs})? _counts;
  Object? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _error = null);
    try {
      final c = await AppScope.read(context).repo.adminCounts();
      if (mounted) setState(() => _counts = c);
    } catch (e) {
      if (mounted) setState(() => _error = e);
    }
  }

  Future<void> _go(String route) async {
    await Navigator.of(context).pushNamed(route);
    _load(); // numbers may have changed
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final pal = Palette.of(context);
    final c = _counts;
    final pending = c == null ? null : c.pendingUnis + c.pendingPrograms;

    return Scaffold(
      appBar: AppBar(title: const Text('Admin desk')),
      body: _error != null && c == null
          ? LoadError(error: _error!, onRetry: _load)
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(Space.gutter, Space.m, Space.gutter, Space.xxl),
                children: [
                  const Kicker('Waiting for review', dot: true),
                  const SizedBox(height: Space.s),
                  Text(
                    pending == null ? '—' : '$pending',
                    style: t.displayLarge!.copyWith(
                      fontSize: 96,
                      color: (pending ?? 0) > 0 ? pal.accent : pal.text1,
                      fontFeatures: const [FontFeature.liningFigures()],
                    ),
                  ),
                  Text(
                    pending == 0
                        ? 'All caught up. New records arrive after the next crawl (1st and 15th of each month).'
                        : 'crawled records are hidden from students until you approve them.',
                    style: t.bodyLarge!.copyWith(color: pal.text2),
                  ),
                  const SizedBox(height: Space.l),
                  FilledButton.icon(
                    onPressed: () => _go(Routes.adminReview),
                    icon: const Icon(Icons.fact_check_outlined, size: 19),
                    label: const Text('Open review queue'),
                  ),
                  const SizedBox(height: Space.xl),
                  const Rule(strong: true),
                  const SizedBox(height: Space.m),
                  Row(
                    children: [
                      Expanded(
                        child: Figure(value: '${c?.pendingUnis ?? '—'}', label: 'Pending universities'),
                      ),
                      Expanded(
                        child: Figure(value: '${c?.pendingPrograms ?? '—'}', label: 'Pending programs'),
                      ),
                    ],
                  ),
                  const SizedBox(height: Space.l),
                  Row(
                    children: [
                      Expanded(
                        child: Figure(value: '${c?.universities ?? '—'}', label: 'Universities total'),
                      ),
                      Expanded(
                        child: Figure(value: '${c?.programs ?? '—'}', label: 'Programs total'),
                      ),
                    ],
                  ),
                  const SizedBox(height: Space.l),
                  const Rule(),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.inventory_2_outlined),
                    title: const Text('All records'),
                    subtitle: const Text('Browse, edit or remove any university or program'),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => _go(Routes.adminRecords),
                  ),
                  const Rule(),
                  const SizedBox(height: Space.l),
                  Container(
                    padding: const EdgeInsets.all(Space.m),
                    decoration: BoxDecoration(color: pal.sunk, borderRadius: BorderRadius.circular(Radii.card)),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Kicker('House rules'),
                        const SizedBox(height: Space.s),
                        Text(
                          '• Editing a record approves and locks it — the crawler won\'t overwrite your changes.\n'
                          '• Removing a record hides it everywhere and the crawler won\'t re-add it.\n'
                          '• Approving publishes a record exactly as crawled.',
                          style: t.bodyMedium,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}
