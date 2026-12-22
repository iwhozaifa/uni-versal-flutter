import '../../data_backend/models/program.dart';
import '../../data_backend/models/university.dart';
import '../../matching/student.dart';

/// What the student picked in the Filters sheet; null means any.
class SearchFilters {
  /// True for universities only, false for programs only.
  bool? unis;
  Level? level;
  City? city;
  Field? field;
  int? maxFee;

  static const feeCaps = {100000: 'Up to 1 lac', 200000: 'Up to 2 lac', 400000: 'Up to 4 lac'};

  /// Each active filter: its label, and how to clear it.
  List<(String, void Function())> get active => [
    if (unis != null) (unis! ? 'Universities' : 'Programs', () => unis = null),
    if (level != null) (level!.label, () => level = null),
    if (city != null) (city!.label, () => city = null),
    if (field != null) (field!.label, () => field = null),
    if (maxFee != null) (feeCaps[maxFee]!, () => maxFee = null),
  ];
}

const _skipped = {'of', 'and', 'the', 'for', 'in'};
const _degrees = {'bs', 'ms', 'bsc', 'msc', 'mphil', 'hons'};

List<String> _words(String s) => [
  // "B.Sc." and "BSc" are the same word.
  for (final w in s.toLowerCase().replaceAll('.', '').split(RegExp(r'[^a-z0-9]+')))
    if (w.isNotEmpty) w,
];

String _initials(Iterable<String> words) => words.where((w) => !_skipped.contains(w)).map((w) => w[0]).join();

/// Students type FAST, but HEC lists it by its full name.
String _nickname(String university) => university.contains('Emerging Sciences') ? ' FAST NU' : '';

/// Every typed word must start a word of the text, or its short form ("cs", "bzu", "lums").
bool _hit(List<String> query, String university, [String program = '', String extra = '']) {
  final name = _words(program);
  final uni = _words(university);
  final words = [...name, ...uni, ..._words(extra + _nickname(university))];
  final short = [_initials(uni), _initials(name.where((w) => !_degrees.contains(w)))];
  return query.every((q) => words.any((w) => w.startsWith(q)) || (q.length > 1 && short.any((s) => s.startsWith(q))));
}

/// Filters the loaded catalogue on the phone, so results follow each keystroke.
(List<University>, List<Program>) searchCatalogue(
  String text,
  SearchFilters f,
  List<University> unis,
  List<Program> programs,
) {
  final q = _words(text);
  // Level, field and fee describe programs, so any of them leaves universities out.
  final showUnis = f.unis ?? (f.level == null && f.field == null && f.maxFee == null);
  final foundUnis = [
    if (showUnis)
      for (final u in unis)
        if ((f.city == null || u.city == f.city) && _hit(q, u.name)) u,
  ];
  final foundPrograms = [
    if (f.unis != true)
      for (final p in programs)
        if ((f.city == null || p.city == f.city) &&
            (f.level == null || p.level == f.level) &&
            (f.maxFee == null || (p.feePerSemester != null && p.feePerSemester! <= f.maxFee!)) &&
            (f.field == null || Field.of(p.name, p.discipline).contains(f.field)) &&
            _hit(q, p.universityName ?? '', p.name, p.discipline ?? ''))
          p,
  ];
  // Matches in the program's own name come before those in its university or department.
  final named = {
    for (final p in foundPrograms)
      if (_hit(q, '', p.name)) p,
  };
  return (
    foundUnis,
    [
      ...named,
      for (final p in foundPrograms)
        if (!named.contains(p)) p,
    ],
  );
}
