import 'package:material_ui/material_ui.dart';

import '../../../app.dart';
import '../../data_backend/models/program.dart';
import '../../data_backend/models/university.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/format.dart';
import '../../../core/widgets/editorial.dart';

/// One line in a program listing: name on the left, fee on the right,
/// admission status underneath.
class ProgramRow extends StatelessWidget {
  const ProgramRow({super.key, required this.program, required this.onTap, this.showUniversity = false});

  final Program program;
  final VoidCallback onTap;
  final bool showUniversity;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final pal = Palette.of(context);
    final p = program;
    final app = AppScope.of(context);

    final meta = [
      if (showUniversity && p.universityName != null) p.universityName!,
      if (p.discipline?.isNotEmpty ?? false) p.discipline!,
      if (p.duration?.isNotEmpty ?? false) p.duration!,
    ].join(' · ');

    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 20),
        decoration: BoxDecoration(
          border: Border(bottom: BorderSide(color: pal.rule)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Tag(p.level.short, color: pal.accent),
                      if (p.status == RecordStatus.pending) ...[
                        const SizedBox(width: 6),
                        Tag('Pending', color: Theme.of(context).colorScheme.error),
                      ],
                      if (app.isSaved(p.id)) ...[
                        const SizedBox(width: 6),
                        Icon(Icons.bookmark_rounded, size: 14, color: pal.accent),
                      ],
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(p.name, style: t.titleMedium!.copyWith(fontSize: 16.5)),
                  if (meta.isNotEmpty) ...[
                    const SizedBox(height: 3),
                    Text(meta, style: t.bodySmall, maxLines: 2, overflow: TextOverflow.ellipsis),
                  ],
                  const SizedBox(height: 8),
                  AdmissionLine(program: p),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(Fmt.pkrShort(p.feePerSemester), style: t.titleLarge!.copyWith(fontWeight: FontWeight.w400)),
                if (p.feePerSemester != null) Kicker('per sem'),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// "● Open · closes in 12 days" — colour-coded admission status.
class AdmissionLine extends StatelessWidget {
  const AdmissionLine({super.key, required this.program});
  final Program program;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final pal = Palette.of(context);
    final p = program;
    final state = p.admissionState();

    final (Color color, String text) = switch (state) {
      AdmissionState.open => (
        const Color(0xFF3E8E5A),
        p.admissionDeadline == null
            ? 'Admissions open'
            : 'Open · closes ${Fmt.relativeDays(Fmt.daysUntil(p.admissionDeadline!))}',
      ),
      AdmissionState.upcoming => (
        const Color(0xFFC08A2B),
        'Opens ${Fmt.dateShort(p.admissionOpen)} · ${Fmt.relativeDays(Fmt.daysUntil(p.admissionOpen!))}',
      ),
      AdmissionState.closed => (
        pal.text4,
        p.expectedOpening?.isNotEmpty ?? false ? 'Closed · ${p.expectedOpening}' : 'Closed for this intake',
      ),
      AdmissionState.unknown => (
        pal.text4,
        p.expectedOpening?.isNotEmpty ?? false ? p.expectedOpening! : 'Dates not announced',
      ),
    };

    return Row(
      children: [
        Container(
          width: 7,
          height: 7,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 7),
        Flexible(
          child: Text(
            text,
            style: t.bodySmall!.copyWith(color: pal.text2, fontWeight: FontWeight.w500),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}
