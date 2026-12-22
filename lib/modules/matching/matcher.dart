import '../data_backend/models/program.dart';
import 'student.dart';

enum Fit {
  yes('You qualify'),
  close('Almost there'),
  ask('Ask first'),
  no("Doesn't match");

  const Fit(this.label);
  final String label;
}

/// One requirement checked against the student. [ok] is null when it can't be judged.
typedef Check = ({bool? ok, String text});

/// How one program fits one student, and why.
class Match {
  const Match(this.program, this.fit, this.checks, this.fields, {this.need, this.got = 0, this.score = 0});
  final Program program;
  final Fit fit;
  final List<Check> checks;
  final Set<Field> fields;

  /// Minimum Intermediate percentage, when published.
  final int? need;

  /// The student's percentage that [need] applies to.
  final double got;
  final int score;
}

String pct(double v) => '${v.toStringAsFixed(1).replaceFirst('.0', '')}%';

/// Rates programs using the eligibility text each university publishes.
// shortcut: reads free text with patterns, so odd wording can be misjudged; store structured criteria once admins can edit them.
abstract final class ProgramMatcher {
  /// Percentage points below the minimum that still count as "almost".
  static const closeBy = 5;

  static RegExp _re(String s) => RegExp(s, caseSensitive: false, dotAll: true);

  static final _school = _re(
    r"\bF\.?\s?A\b|\bF\.?\s?Sc|\bintermediate\b(?! and)|\bHSSC\b|\bA['’]?[\s-]*level|\bICS\b|\b12 years|\bI\.?\s?Com\b|pre[\s-]*(med|eng)",
  );
  // "B.Sc. Engineering" and "B.Sc. (Hons.)" name the program itself, not a degree you need first.
  static final _bachelor = _re(
    r'\bB\.?A\.?/|\bB\.?\s?Sc\b(?!\.?\s*(\(Hons|Engineering|Mechanical))|\bAD[ASP]\b|bachelor',
  );
  static final _preMed = _re(r'pre[\s-]*med');
  static final _preEng = _re(r'pre[\s-]*eng');
  static final _ics = _re(r'\bI\.?\s?C\.?\s?S\b|intermediate with computer');
  static final _icom = _re(r'\bI\.?\s?Com\b|/\s*Commerce');
  static final _fa = _re(r'\bF\.?\s?A\b');
  // FAST's "HSSC (FSc) or an equivalent" means any Intermediate, so that one doesn't count.
  static final _fsc = _re(r'(?<!HSSC \()\bF\.?\s?Sc');
  static final _faPct = _re(r'\bF\.?A\.? with (\d\d)%');
  static final _threeBs = _re(r'\b3 Bs\b');
  static final _withMaths = _re(
    r'(with|level)\s+(any of\s+)?(computer (or )?)?math|computer\s*(or|/)\s*math|math\w*\s+or\s+computer',
  );
  static final _orComputer = _re(r'computer\s*(or|/)\s*math|math\w*\s+or\s+computer');
  static final _withPhysics = _re(r'intermediate with physics');
  static final _mathsLater = _re(r'pre[\s-]*med.{0,80}?(add\w*|condensed|deficien\w*)[^.;]{0,20}math');
  static final _matricPct = _re(r'(\bmatric|\bSSC\b)[^%;]{0,60}?(\d\d)(\.\d+)?\s*%');
  static final _anyPct = _re(r'(\d\d)(\.\d+)?\s*%');
  static final _secondDivision = _re(r'(2\s*nd|second) division');

  static Match check(Student s, Program p) {
    final text = p.eligibility ?? '';
    final fields = Field.of(p.name, p.discipline);
    final school = _school.firstMatch(text)?.start;
    final bachelor = _bachelor.firstMatch(text)?.start;
    if (p.level != Level.ug || (bachelor != null && (school == null || bachelor < school))) {
      return Match(p, Fit.no, const [(ok: false, text: "Needs a bachelor's or associate degree first")], fields);
    }

    final checks = <Check>[];
    final engineering = fields.contains(Field.engineering);

    // ─── Subjects ───
    var groups = {
      if (_preMed.hasMatch(text)) InterGroup.preMed,
      if (_preEng.hasMatch(text)) InterGroup.preEng,
      if (_ics.hasMatch(text)) InterGroup.ics,
      if (_icom.hasMatch(text)) InterGroup.icom,
    };
    // Plain "F.Sc." covers both science groups.
    if (_fsc.hasMatch(text) && !groups.contains(InterGroup.preMed) && !groups.contains(InterGroup.preEng)) {
      groups = {...groups, InterGroup.preMed, InterGroup.preEng};
    }
    // Engineering always needs Physics and Maths, even where the page forgets to say so.
    if (engineering && groups.isEmpty) groups = {InterGroup.preEng, InterGroup.ics};
    if (!engineering && _fa.hasMatch(text)) groups = {};
    final mathsRoute = _withMaths.hasMatch(text);
    final named = [for (final g in groups) g.label].join(', ');
    final maths = s.subjects.contains(Subject.maths);
    final physics = s.subjects.contains(Subject.physics);
    final viaGroup = s.groups.intersection(groups).isNotEmpty;

    if (engineering) {
      if (!physics) {
        checks.add((ok: false, text: 'Needs Physics'));
      } else if (maths) {
        checks.add((ok: true, text: 'You have Physics and Mathematics'));
      } else if (viaGroup) {
        checks.add((ok: null, text: 'Needs additional Mathematics'));
      } else {
        checks.add((ok: false, text: 'Needs Mathematics'));
      }
    } else if (groups.isNotEmpty || mathsRoute) {
      if (mathsRoute && maths) {
        checks.add((ok: true, text: 'You have Mathematics'));
      } else if (viaGroup && !maths && s.groups.contains(InterGroup.preMed) && _mathsLater.hasMatch(text)) {
        checks.add((ok: null, text: 'Pre-Medical students take extra Mathematics in the first year'));
      } else if (viaGroup) {
        checks.add((ok: true, text: 'Accepts ${s.higherLabel}'));
      } else if (_orComputer.hasMatch(text) && s.subjects.contains(Subject.computer)) {
        checks.add((ok: true, text: 'You have Computer Science'));
      } else {
        checks.add((
          ok: false,
          text: 'Needs ${[if (named.isNotEmpty) named, if (mathsRoute) 'Mathematics'].join(' or ')}',
        ));
      }
    } else if (_withPhysics.hasMatch(text)) {
      checks.add((ok: physics, text: physics ? 'You have Physics' : 'Needs Physics'));
    } else if (school != null) {
      checks.add((ok: true, text: 'Open to every subject group'));
    }

    // ─── Marks ───
    final matricMatch = _matricPct.firstMatch(text);
    final matric = int.tryParse(matricMatch?.group(2) ?? '');
    var rest = matricMatch == null ? text : text.replaceRange(matricMatch.start, matricMatch.end, '');
    // "FA with 70% / FSc with 75%": the FA figure is only for FA students.
    if (s.aLevel || s.group != InterGroup.fa) rest = rest.replaceAll(_faPct, '');
    final threeBs = s.aLevel && _threeBs.hasMatch(text);
    final got = threeBs ? s.bestThreeALevels : s.higherPct!;
    final need = threeBs
        ? Student.gradeMarks['B']
        : int.tryParse(_anyPct.firstMatch(rest)?.group(1) ?? '') ?? (_secondDivision.hasMatch(rest) ? 45 : null);
    var short = 0.0;
    void marks(String exam, double got, int min) {
      if (min - got > short) short = min - got;
      checks.add((ok: got >= min, text: '$exam ${pct(got)}, needs $min%'));
    }

    if (need != null) {
      marks(
        s.aLevel ? (threeBs ? 'Best 3 A Levels' : 'A Level equivalence') : 'Intermediate${s.partOne ? ' Part I' : ''}',
        got,
        need,
      );
    }
    if (matric != null) marks(s.oLevel ? 'O Level equivalence' : 'Matric', s.secondaryPct!, matric);
    if (need == null) checks.add((ok: null, text: 'No minimum marks published'));

    final wrongSubjects = checks.any((c) => c.ok == false && c.text.startsWith('Needs'));
    final fit = wrongSubjects || short > closeBy
        ? Fit.no
        : short > 0
        ? Fit.close
        : school == null && need == null
        ? Fit.ask
        : Fit.yes;

    final wanted = s.fields.isEmpty ? _usualFields(s) : s.fields;
    final score =
        (fields.intersection(wanted).isNotEmpty ? 8 : 0) +
        (s.cities.contains(p.city) ? 4 : 0) +
        (checks.first.ok == true && (viaGroup || (mathsRoute && maths)) ? 2 : 0) +
        (need != null ? 1 : 0);
    return Match(p, fit, checks, fields, need: need, got: got, score: score);
  }

  /// Fields each background usually leads to, for students who picked no interests.
  static Set<Field> _usualFields(Student s) => {
    for (final g in s.groups)
      ...switch (g) {
        InterGroup.preMed => {Field.health, Field.science, Field.agriculture},
        InterGroup.preEng => {Field.engineering, Field.computing},
        InterGroup.ics => {Field.computing},
        InterGroup.icom => {Field.business},
        InterGroup.fa => s.aLevel ? const <Field>{} : {Field.social, Field.arts, Field.education},
      },
  };

  /// The first [n] of a ranked list, taking different fields or universities before a second of the same.
  static List<Match> varied(List<Match> ranked, int n) {
    final seen = <String>{};
    final firsts = [
      for (final m in ranked)
        if (seen.add('${m.program.universityId}${[for (final f in m.fields) f.name]}')) m,
    ];
    return {...firsts.take(n), ...ranked}.take(n).toList();
  }

  /// Every program worth showing, best first. Harder-to-enter programs win ties.
  static List<Match> rank(Student s, List<Program> programs) =>
      [
        for (final p in programs)
          if (check(s, p) case final m when m.fit != Fit.no) m,
      ]..sort((a, b) {
        final byScore = b.score.compareTo(a.score);
        if (byScore != 0) return byScore;
        final byNeed = (b.need ?? 0).compareTo(a.need ?? 0);
        return byNeed != 0 ? byNeed : a.program.name.compareTo(b.program.name);
      });
}
