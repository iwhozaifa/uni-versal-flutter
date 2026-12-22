import '../../../core/format.dart';
import 'university.dart';

enum Level {
  ug('UG', 'Undergraduate'),
  ms('MS', 'Graduate');

  const Level(this.code, this.label);
  final String code;
  final String label;

  static Level parse(String? v) => v == 'MS' ? ms : ug;
}

/// Most useful first.
enum AdmissionPhase { open, upcoming, expected, closed }

class Program {
  const Program({
    required this.id,
    required this.universityId,
    required this.name,
    required this.level,
    this.duration,
    this.eligibility,
    this.curriculum = const [],
    this.feePerSemester,
    this.feeRaw,
    this.admissionOpen,
    this.admissionDeadline,
    this.sourceUrl,
    this.universityName,
    this.discipline,
    this.city,
    this.expectedOpening,
  });

  final String id;
  final String universityId;
  final String name;
  final Level level;
  final String? duration;
  final String? eligibility;

  /// Course or semester lines, in order.
  final List<String> curriculum;

  /// Normalised estimate in PKR per semester.
  final int? feePerSemester;

  /// The fee exactly as the university states it.
  final String? feeRaw;
  final DateTime? admissionOpen;
  final DateTime? admissionDeadline;
  final String? sourceUrl;

  /// Denormalised by the `program_search` view for lists and offline view.
  final String? universityName;

  /// Department or school offering the program.
  final String? discipline;

  /// City of the university, from the `program_search` view.
  final City? city;

  /// Rough admission season in words, for universities that publish no dates.
  final String? expectedOpening;

  /// Where admissions stand on [now], or null when nothing is published.
  ({AdmissionPhase phase, String text})? admission(DateTime now) {
    final today = DateTime(now.year, now.month, now.day);
    final open = admissionOpen, end = admissionDeadline;
    if (end != null && end.isBefore(today)) {
      return (phase: AdmissionPhase.closed, text: 'Closed ${Fmt.date(end)}. Next dates not published yet.');
    }
    if (open != null && open.isAfter(today)) return (phase: AdmissionPhase.upcoming, text: 'Opens ${Fmt.date(open)}');
    if (end != null) {
      // Rounded, because a day is 23 or 25 hours where clocks change.
      final days = (end.difference(today).inHours / 24).round();
      final left = days == 0 ? 'last day' : '$days ${days == 1 ? 'day' : 'days'} left';
      return (phase: AdmissionPhase.open, text: 'Open until ${Fmt.date(end)}, $left');
    }
    if (open != null) return (phase: AdmissionPhase.open, text: 'Opened ${Fmt.date(open)}');
    return expectedOpening == null ? null : (phase: AdmissionPhase.expected, text: expectedOpening!);
  }

  /// Eligibility split into sentences for a bulleted list. Splits only after a word of
  /// 3+ lowercase letters, so abbreviations like "F.Sc." and "I.Com." stay whole.
  List<String> get eligibilityPoints => [
    for (final s in eligibility?.split(RegExp(r'(?<=[a-z]{3}[.;])\s+(?=[A-Z])')) ?? const <String>[])
      if (s.trim().isNotEmpty) s.trim(),
  ];

  factory Program.fromJson(Map<String, dynamic> j) => Program(
    id: j['id'].toString(),
    universityId: j['university_id'].toString(),
    name: j['name'] as String? ?? '',
    level: Level.parse(j['level'] as String?),
    duration: j['duration'] as String?,
    eligibility: j['eligibility'] as String?,
    curriculum: [for (final c in j['curriculum'] as List? ?? const []) c.toString()],
    feePerSemester: (j['fee_per_semester_pkr'] as num?)?.toInt(),
    feeRaw: j['fee_raw'] as String?,
    admissionOpen: DateTime.tryParse('${j['admission_open']}'),
    admissionDeadline: DateTime.tryParse('${j['admission_deadline']}'),
    sourceUrl: j['source_url'] as String?,
    universityName: j['university_name'] as String?,
    discipline: j['discipline'] as String?,
    expectedOpening: j['expected_opening'] as String?,
    city: j['university_city'] == null ? null : City.parse(j['university_city'] as String),
  );

  /// Only the columns an admin may edit (sent to Supabase on update).
  Map<String, dynamic> toEditableRow() => {
    'name': name,
    'level': level.code,
    'duration': duration,
    'eligibility': eligibility,
    'curriculum': curriculum,
    'fee_per_semester_pkr': feePerSemester,
    'fee_raw': feeRaw,
    'admission_open': admissionOpen?.toIso8601String().substring(0, 10),
    'admission_deadline': admissionDeadline?.toIso8601String().substring(0, 10),
  };

  /// Full snapshot for the offline saved list.
  Map<String, dynamic> toJson() => {
    ...toEditableRow(),
    'id': id,
    'university_id': universityId,
    'source_url': sourceUrl,
    'university_name': universityName,
    'discipline': discipline,
    'expected_opening': expectedOpening,
    'university_city': city?.label,
  };
}
