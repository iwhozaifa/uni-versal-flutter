import 'dart:convert';

import '../data_backend/models/university.dart';

enum InterGroup {
  preMed('Pre-Medical'),
  preEng('Pre-Engineering'),
  ics('ICS'),
  icom('I.Com'),
  fa('FA / Arts');

  const InterGroup(this.label);
  final String label;
}

/// A Level subjects; Intermediate groups map onto the same values.
enum Subject {
  maths('Mathematics'),
  physics('Physics'),
  chemistry('Chemistry'),
  biology('Biology'),
  computer('Computer Science'),
  economics('Economics'),
  accounting('Accounting'),
  business('Business'),
  statistics('Statistics'),
  psychology('Psychology'),
  sociology('Sociology'),
  law('Law'),
  english('English Literature'),
  history('History'),
  art('Art & Design'),
  urdu('Urdu');

  const Subject(this.label);
  final String label;
}

/// Study areas a student can be interested in.
enum Field {
  computing(
    'Computing & AI',
    r'comput(er|ing)|software|\bIT\b|information technology|data (science|analytics)|artificial|cyber',
  ),
  engineering('Engineering', r'(?<!software )engineering|metallurg'),
  health('Health', r'medical|nutrition|pharm|health|psycholog|microbiolog|biochem|biotech|molecular'),
  science(
    'Sciences & Maths',
    r'physics|chemi|\bmath|statistic|botan|zoolog|biolog|biochem|biotech|geograph|environment|remote sensing',
  ),
  business(
    'Business & Finance',
    r'\bBBA\b|business|commerce|accounting|financ|marketing|entrepreneur|supply chain|economics|banking',
  ),
  social(
    'Law & Social Sciences',
    r'\blaw\b|LL\.?B|politic|international relations|sociolog|social|policy|pakistan studies|public admin|gender|'
        r'anthropolog|criminolog|defen[cs]e|disaster|psycholog|economics$',
  ),
  arts(
    'Arts, Media & Languages',
    r'design|\barts?\b|english|urdu|arabic|saraiki|philosoph|islamic studies|sufism|history|mass comm|media',
  ),
  education('Education', r'educat|b\.?ed\b|library|sports'),
  agriculture('Food & Agriculture', r'agri|forest|food|poultry|soil|agronom|horticultur');

  const Field(this.label, this._pattern);
  final String label;
  final String _pattern;

  static Set<Field> _in(String text) => {
    for (final f in values)
      if (RegExp(f._pattern, caseSensitive: false).hasMatch(text)) f,
  };

  /// Names like "BS (4-Year)" say nothing, so the department decides those.
  static Set<Field> of(String name, String? department) {
    final byName = _in(name);
    return byName.isEmpty ? _in(department ?? '') : byName;
  }
}

/// What a student enters during onboarding. Marks for the path they didn't pick
/// are kept, so switching back and forth loses nothing.
class Student {
  bool oLevel = false;
  int? matricGot;
  int? matricTotal;

  /// Number of O Level subjects at each grade.
  Map<String, int> oGrades = {};

  bool aLevel = false;
  InterGroup? group;

  /// Third ICS subject: physics, statistics or economics.
  Subject icsThird = Subject.physics;

  /// Studied Mathematics on top of a group that doesn't include it.
  bool extraMaths = false;

  /// Only the first-year (Part I) result is out.
  bool partOne = false;
  int? interGot;
  int? interTotal;
  Map<Subject, String> aGrades = {};

  Set<Field> fields = {};
  Set<City> cities = {};

  Student();

  // shortcut: IBCC's published table, with A* at its 90 floor (IBCC sets A* per subject each session, 90 to 95).
  static const gradeMarks = {'A*': 90, 'A': 85, 'B': 75, 'C': 65, 'D': 55, 'E': 45};
  static const oSubjects = 8;
  static const aSubjects = 3;

  int get oCount => oGrades.values.fold(0, (a, b) => a + b);

  static double _best(Iterable<int> marks, int n) =>
      (marks.toList()..sort((a, b) => b - a)).take(n).fold(0, (a, b) => a + b) / n;

  static double? _pct(int? got, int? total) => got == null || total == null || total <= 0 ? null : got * 100 / total;

  /// Matric percentage, or the estimated IBCC equivalent of 8 O Levels.
  double? get secondaryPct {
    if (!oLevel) return _pct(matricGot, matricTotal);
    if (oCount < oSubjects) return null;
    return _best([
      for (final e in oGrades.entries)
        for (var i = 0; i < e.value; i++) gradeMarks[e.key]!,
    ], oSubjects);
  }

  double get bestThreeALevels => _best(aGrades.values.map((g) => gradeMarks[g]!), aSubjects);

  /// Intermediate percentage, or the estimated IBCC equivalent: 8 O Level (or Matric) parts and 3 A Level parts.
  double? get higherPct {
    if (!aLevel) return group == null ? null : _pct(interGot, interTotal);
    final s = secondaryPct;
    if (s == null || aGrades.length < aSubjects) return null;
    return (s * oSubjects + bestThreeALevels * aSubjects) / (oSubjects + aSubjects);
  }

  /// Everything the matcher needs is filled in.
  bool get ready => secondaryPct != null && higherPct != null;

  Set<Subject> get subjects => aLevel
      ? aGrades.keys.toSet()
      : {
          if (extraMaths) Subject.maths,
          ...switch (group) {
            InterGroup.preMed => {Subject.biology, Subject.chemistry, Subject.physics},
            InterGroup.preEng => {Subject.maths, Subject.chemistry, Subject.physics},
            InterGroup.ics => {Subject.maths, Subject.computer, icsThird},
            InterGroup.icom => {Subject.accounting, Subject.economics, Subject.business},
            _ => <Subject>{},
          },
        };

  /// The Intermediate groups this student counts as. A Level students can fit several.
  Set<InterGroup> get groups {
    if (!aLevel) return {?group};
    final s = subjects;
    final maths = s.contains(Subject.maths);
    return {
      if (s.containsAll({Subject.biology, Subject.chemistry})) InterGroup.preMed,
      if (maths && s.contains(Subject.physics)) InterGroup.preEng,
      if (maths && s.contains(Subject.computer)) InterGroup.ics,
      if (s.intersection({Subject.accounting, Subject.business, Subject.economics}).length > 1) InterGroup.icom,
      InterGroup.fa,
    };
  }

  String get higherLabel => aLevel ? 'A Levels' : group?.label ?? 'Intermediate';

  Map<String, dynamic> toJson() => {
    'o_level': oLevel,
    'matric_got': matricGot,
    'matric_total': matricTotal,
    'o_grades': oGrades,
    'a_level': aLevel,
    'group': group?.name,
    'ics_third': icsThird.name,
    'extra_maths': extraMaths,
    'part_one': partOne,
    'inter_got': interGot,
    'inter_total': interTotal,
    'a_grades': {for (final e in aGrades.entries) e.key.name: e.value},
    'fields': [for (final f in fields) f.name],
    'cities': [for (final c in cities) c.name],
  };

  factory Student.fromJson(Map<String, dynamic> j) => Student()
    ..oLevel = j['o_level'] as bool
    ..matricGot = j['matric_got'] as int?
    ..matricTotal = j['matric_total'] as int?
    ..oGrades = Map<String, int>.from(j['o_grades'] as Map)
    ..aLevel = j['a_level'] as bool
    ..group = InterGroup.values.asNameMap()[j['group']]
    ..icsThird = Subject.values.byName(j['ics_third'] as String)
    ..extraMaths = j['extra_maths'] as bool
    ..partOne = j['part_one'] as bool
    ..interGot = j['inter_got'] as int?
    ..interTotal = j['inter_total'] as int?
    ..aGrades = {
      for (final e in (j['a_grades'] as Map).entries) Subject.values.byName(e.key as String): e.value as String,
    }
    ..fields = {for (final f in j['fields'] as List) Field.values.byName(f as String)}
    ..cities = {for (final c in j['cities'] as List) City.values.byName(c as String)};

  String encode() => jsonEncode(toJson());

  /// Null when nothing is stored, or it was written by an incompatible version.
  static Student? decode(String? s) {
    if (s == null) return null;
    try {
      return Student.fromJson(jsonDecode(s) as Map<String, dynamic>);
    } catch (_) {
      return null;
    }
  }
}
