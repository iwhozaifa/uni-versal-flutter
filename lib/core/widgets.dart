import 'package:material_ui/material_ui.dart';

import '../modules/auth_admin/routes/routes.dart';
import '../modules/data_backend/models/program.dart';
import '../modules/data_backend/models/university.dart';
import 'format.dart';
import 'theme.dart';

/// 48px circle button: dark for the main action, light for back, save and menu.
class RoundIcon extends StatelessWidget {
  const RoundIcon(this.icon, this.tooltip, this.onTap, {super.key, this.dark = false});
  final IconData icon;
  final String tooltip;
  final VoidCallback? onTap;
  final bool dark;

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: tooltip,
    onPressed: onTap,
    icon: Icon(icon, size: 20),
    style: IconButton.styleFrom(
      fixedSize: const Size.square(48),
      backgroundColor: dark ? AppTheme.fg : Colors.white,
      foregroundColor: dark ? Colors.white : AppTheme.fg,
      side: dark ? null : const BorderSide(color: AppTheme.border),
    ),
  );
}

/// Grey tile: muted label over a bold value, both centred. Use inside [StatRow].
class StatBox extends StatelessWidget {
  const StatBox(this.label, this.value, {super.key, this.boxes = 3});
  final String label;
  final String value;

  /// How many share the row: two are wide and low, three nearly square.
  final int boxes;

  @override
  Widget build(BuildContext context) => Expanded(
    child: AspectRatio(
      aspectRatio: boxes == 2 ? 2 : 1.1,
      child: Card(
        margin: EdgeInsets.zero,
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Fixed line heights: a long value shrinks inside its line, so labels and values line up across boxes.
              SizedBox(
                height: 18,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(label, style: const TextStyle(color: AppTheme.muted, fontSize: 12)),
                ),
              ),
              const SizedBox(height: 4),
              SizedBox(
                height: 26,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(value, style: Theme.of(context).textTheme.titleMedium),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

/// [StatBox]es of equal width with even gaps.
class StatRow extends StatelessWidget {
  const StatRow(this.boxes, {super.key});
  final List<StatBox> boxes;

  @override
  Widget build(BuildContext context) => Row(spacing: 8, children: boxes);
}

/// Black circle with the first letters of a name, standing in for a logo.
class Initials extends StatelessWidget {
  const Initials(this.name, {super.key, this.size = 40});
  final String name;
  final double size;

  @override
  Widget build(BuildContext context) => CircleAvatar(
    radius: size / 2,
    backgroundColor: AppTheme.fg,
    foregroundColor: Colors.white,
    child: Text(name.split(' ').where((w) => w.length > 2).take(2).map((w) => w[0]).join().toUpperCase()),
  );
}

/// Large card for one university: name, lowest fee and a round arrow button.
class UniCard extends StatelessWidget {
  const UniCard(this.u, {super.key});
  final University u;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    void open() => Navigator.of(context).pushNamed(Routes.university, arguments: u);
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(24),
        onTap: open,
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Initials(u.name),
                  const SizedBox(width: 12),
                  Expanded(child: Text(u.name, style: t.titleMedium)),
                ],
              ),
              const SizedBox(height: 16),
              if (u.minFeeUg != null) Text(Fmt.pkr(u.minFeeUg), style: t.headlineMedium),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '${u.minFeeUg != null ? 'Lowest fee per semester\n' : ''}'
                      '${u.sector ?? 'HEC recognised'} · ${u.city.label} · ${u.programCount == 0 ? 'programs not listed yet' : '${u.programCount} programs'}',
                      style: const TextStyle(color: AppTheme.muted),
                    ),
                  ),
                  const SizedBox(width: 12),
                  RoundIcon(Icons.north_east, 'Open ${u.name}', open, dark: true),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Compact card for one program in search results, saved items and a university page.
class ProgramCard extends StatelessWidget {
  const ProgramCard(this.p, {super.key, this.showUniversity = true});
  final Program p;

  /// False on a university's own page, where the name would repeat on every card.
  final bool showUniversity;

  @override
  Widget build(BuildContext context) => Card(
    child: ListTile(
      contentPadding: const EdgeInsets.fromLTRB(20, 8, 12, 8),
      title: Text(p.name, style: Theme.of(context).textTheme.titleMedium),
      subtitle: Text(
        [
          if (showUniversity) p.universityName,
          p.discipline,
          p.level.label,
          if (p.feePerSemester != null) Fmt.pkr(p.feePerSemester),
        ].nonNulls.join(' · '),
      ),
      trailing: const Icon(Icons.north_east),
      onTap: () => Navigator.of(context).pushNamed(Routes.program, arguments: p),
    ),
  );
}

/// Screen header: back button and actions in the first row, then the title and subtitle below.
class Header extends StatelessWidget {
  const Header(this.title, {super.key, this.subtitle, this.leading, this.actions = const []});
  final String title;
  final String? subtitle;
  final Widget? leading;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 12, bottom: 20),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(children: [?leading, const Spacer(), ...actions]),
        const SizedBox(height: 20),
        Text(title, style: Theme.of(context).textTheme.headlineMedium),
        if (subtitle != null) ...[
          const SizedBox(height: 6),
          Text(subtitle!, style: const TextStyle(color: AppTheme.muted)),
        ],
      ],
    ),
  );
}

/// Bottom padding that clears the dock, plus the compare bar while it shows. The shell reports their height.
double dockSpace(BuildContext context) => MediaQuery.paddingOf(context).bottom + 16;

/// Heading over a section, with an optional link on the right.
class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key, this.action, this.onAction});
  final String text;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 12),
    child: ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 48),
      child: Row(
        children: [
          Expanded(
            child: Semantics(header: true, child: Text(text, style: Theme.of(context).textTheme.titleMedium)),
          ),
          if (action != null) TextButton(onPressed: onAction, child: Text(action!)),
        ],
      ),
    ),
  );
}

/// Rows in one card, with dividers between them.
class GroupCard extends StatelessWidget {
  const GroupCard(this.rows, {super.key, this.indent = 16});
  final List<Widget> rows;
  final double indent;

  @override
  Widget build(BuildContext context) => Card(
    clipBehavior: Clip.antiAlias,
    child: Column(
      children: [
        for (final (i, r) in rows.indexed) ...[if (i > 0) Divider(indent: indent), r],
      ],
    ),
  );
}

/// Back button for pushed screens.
Widget backButton(BuildContext context) => RoundIcon(Icons.arrow_back, 'Back', () => Navigator.of(context).pop());

/// Signed-out tab: title at the top; icon, message, Sign in and Sign up centred above the floating nav bar.
class SignInPrompt extends StatelessWidget {
  const SignInPrompt(this.title, this.icon, this.message, {super.key});
  final String title;
  final IconData icon;
  final String message;

  @override
  Widget build(BuildContext context) {
    final nav = Navigator.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 112),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(title, style: Theme.of(context).textTheme.headlineMedium),
          const Spacer(),
          Icon(icon, size: 72),
          const SizedBox(height: 16),
          Text(message, textAlign: TextAlign.center),
          const SizedBox(height: 24),
          FilledButton(onPressed: () => nav.pushNamed(Routes.login), child: const Text('Sign in')),
          const SizedBox(height: 12),
          OutlinedButton(onPressed: () => nav.pushNamed(Routes.login, arguments: true), child: const Text('Sign up')),
          const Spacer(),
        ],
      ),
    );
  }
}
