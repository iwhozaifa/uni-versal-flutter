import '../../../core/utils/format.dart';
import 'university.dart';

enum Level {
  ug('UG', 'Undergraduate', 'BS'),
  ms('MS', 'Graduate', 'MS');

  const Level(this.code, this.label, this.short);
  final String code;
  final String label;
  final String short;

  static Level parse(String? v) => v == 'MS' ? ms : ug;
}

class Program {
  const Program({
    required this.id,
    required this.universityId,
    required this.name,
    required this.level,
    this.discipline,
    this.duration,
    this.eligibility,
    this.curriculum = const [],
    this.feePerSemester,
    this.feeRaw,
    this.admissionOpen,
    this.admissionDeadline,
    this.expectedOpening,
    this.scholarships,
    this.sourceUrl,
    this.status = RecordStatus.pending,
    this.locked = false,
    this.universityName,
    this.universityCity,
  });

  final String id;
  final String universityId;
  final String name;
  final Level level;
  final String? discipline;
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

  /// Free text such as "Usually opens in June" when no dates are published.
  final String? expectedOpening;
  final String? scholarships;
  final String? sourceUrl;
  final RecordStatus status;
  final bool locked;

  /// Denormalised from the parent university for lists, search and offline view.
  final String? universityName;
  final String? universityCity;

  /// Where admissions stand today.
  AdmissionState admissionState([DateTime? now]) {
    final today = now ?? Fmt.now();
    final d = DateTime(today.year, today.month, today.day);
    if (admissionOpen != null && d.isBefore(admissionOpen!)) return AdmissionState.upcoming;
    if (admissionDeadline != null && d.isAfter(admissionDeadline!)) return AdmissionState.closed;
    if (admissionOpen != null || admissionDeadline != null) return AdmissionState.open;
    return AdmissionState.unknown;
  }

  factory Program.fromJson(Map<String, dynamic> j) {
    final cur = j['curriculum'];
    return Program(
      id: j['id'].toString(),
      universityId: j['university_id'].toString(),
      name: j['name'] as String? ?? '',
      level: Level.parse(j['level'] as String?),
      discipline: j['discipline'] as String?,
      duration: j['duration'] as String?,
      eligibility: j['eligibility'] as String?,
      curriculum: cur is List ? cur.map((e) => e.toString()).toList() : const [],
      feePerSemester: (j['fee_per_semester_pkr'] as num?)?.toInt(),
      feeRaw: j['fee_raw'] as String?,
      admissionOpen: _date(j['admission_open']),
      admissionDeadline: _date(j['admission_deadline']),
      expectedOpening: j['expected_opening'] as String?,
      scholarships: j['scholarships'] as String?,
      sourceUrl: j['source_url'] as String?,
      status: RecordStatus.parse(j['status'] as String?),
      locked: j['locked'] as bool? ?? false,
      universityName: j['university_name'] as String?,
      universityCity: j['university_city'] as String?,
    );
  }

  static DateTime? _date(Object? v) => v == null ? null : DateTime.tryParse(v.toString());

  static String? _iso(DateTime? d) => d == null
      ? null
      : '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  Map<String, dynamic> toJson() => {
    'id': id,
    'university_id': universityId,
    'name': name,
    'level': level.code,
    'discipline': discipline,
    'duration': duration,
    'eligibility': eligibility,
    'curriculum': curriculum,
    'fee_per_semester_pkr': feePerSemester,
    'fee_raw': feeRaw,
    'admission_open': _iso(admissionOpen),
    'admission_deadline': _iso(admissionDeadline),
    'expected_opening': expectedOpening,
    'scholarships': scholarships,
    'source_url': sourceUrl,
    'status': status.name,
    'locked': locked,
    'university_name': universityName,
    'university_city': universityCity,
  };

  Map<String, dynamic> toEditableRow() => {
    'name': name,
    'level': level.code,
    'discipline': discipline,
    'duration': duration,
    'eligibility': eligibility,
    'curriculum': curriculum,
    'fee_per_semester_pkr': feePerSemester,
    'fee_raw': feeRaw,
    'admission_open': _iso(admissionOpen),
    'admission_deadline': _iso(admissionDeadline),
    'expected_opening': expectedOpening,
    'scholarships': scholarships,
  };
}

enum AdmissionState { open, upcoming, closed, unknown }
