import 'package:flutter_test/flutter_test.dart';
import 'package:universal/modules/data_backend/models/program.dart';
import 'package:universal/modules/data_backend/models/university.dart';
import 'package:universal/modules/matching/matcher.dart';
import 'package:universal/modules/matching/student.dart';

Program prog(String name, String? eligibility, {City city = City.multan}) =>
    Program(id: name, universityId: 'u', name: name, level: Level.ug, eligibility: eligibility, city: city);

Student inter(InterGroup g, {int matric = 850, int got = 780, bool maths = false}) => Student()
  ..matricGot = matric
  ..matricTotal = 1000
  ..group = g
  ..extraMaths = maths
  ..interGot = got
  ..interTotal = 1000;

// Eligibility wording below is copied from crawled records.
final fastCs = prog(
  'BS Computer Science',
  'SSC (Matric) or an equivalent examination 60% minimum marks; HSSC (FSc) or an equivalent examination 50% minimum '
      'marks; Courses studied at HSSC or equivalent level Mathematics',
);
final bzuCe = prog(
  'B.Sc. Computer Engineering',
  'An applicant for admission to any of the B.Sc. Engineering Degree Program offered by the University must fulfill '
      'the following requirements: a) He should have obtained at least 60% marks in examination',
);
final bzuAi = prog(
  'BS (Artificial Intelligence) Program (M&E)',
  'Intermediate with at least 50% aggregate marks in any of the following: Pre-Engineering/Commerce General '
      'Science/Humanities with any of Computer or Mathematics. A-level with Computer/Mathematics. Pre-Medical, '
      'Subject to Qualification of Additional Mathematics Subjects within 1st Year of Program Enrollment.',
);

void main() {
  Fit fit(Student s, Program p) => ProgramMatcher.check(s, p).fit;

  test('subjects decide first', () {
    expect(fit(inter(InterGroup.preEng), fastCs), Fit.yes);
    expect(fit(inter(InterGroup.preMed), fastCs), Fit.no);
    expect(fit(inter(InterGroup.preMed, maths: true), fastCs), Fit.yes);
    expect(fit(inter(InterGroup.fa), bzuCe), Fit.no);
    expect(fit(inter(InterGroup.ics), bzuCe), Fit.yes);
    expect(fit(inter(InterGroup.ics)..icsThird = Subject.statistics, bzuCe), Fit.no); // no Physics
  });

  test('marks: at, just below and far below the minimum', () {
    expect(fit(inter(InterGroup.preEng, got: 500), fastCs), Fit.yes);
    expect(fit(inter(InterGroup.preEng, got: 499), fastCs), Fit.close);
    expect(fit(inter(InterGroup.preEng, got: 450), fastCs), Fit.close);
    expect(fit(inter(InterGroup.preEng, got: 449), fastCs), Fit.no);
    expect(fit(inter(InterGroup.preEng, matric: 540), fastCs), Fit.no); // Matric has its own 60% minimum
    expect(ProgramMatcher.check(inter(InterGroup.preEng), fastCs).need, 50);
  });

  test('Pre-Medical with a first-year Maths condition qualifies, with a warning', () {
    final m = ProgramMatcher.check(inter(InterGroup.preMed), bzuAi);
    expect(m.fit, Fit.yes);
    expect(m.checks.any((c) => c.ok == null && c.text.contains('Mathematics')), isTrue);
  });

  test('second division means 45%', () {
    final p = prog('BS Psychology', 'F.A/FSc./I.Com or equivalent with minimum 2 nd Division Age Limit 26 years');
    expect(ProgramMatcher.check(inter(InterGroup.fa), p).need, 45);
  });

  test('programs that need a degree first are out; unpublished criteria ask first', () {
    expect(fit(inter(InterGroup.fa), prog('BS Education (4 Years)', 'B.A./B.Sc./ADA/ADS/ADP')), Fit.no);
    expect(fit(inter(InterGroup.fa), prog('BS Criminology', null)), Fit.ask);
    expect(fit(inter(InterGroup.fa), prog('B.Sc. (Hons.) Agriculture', 'As per University policy.')), Fit.ask);
  });

  test('O and A Level equivalence', () {
    final s = Student()
      ..oLevel = true
      ..aLevel = true
      ..oGrades =
          {'A*': 4, 'A': 4, 'E': 1} // best 8 only: the E is dropped
      ..aGrades = {Subject.maths: 'A', Subject.physics: 'B', Subject.computer: 'C'};
    expect(s.secondaryPct, 87.5);
    expect(s.higherPct, closeTo((700 + 225) / 11, 1e-9));
    expect(s.groups, containsAll([InterGroup.preEng, InterGroup.ics]));
    expect(fit(s, fastCs), Fit.yes);
    s.oGrades = {'A': 7};
    expect(s.ready, isFalse);
  });

  test('interests, then city, lead the ranking', () {
    final english = prog('BS-English', 'F.A./F.Sc. at least 45% marks', city: City.lahore);
    final law = prog('LL.B. (4-Years)', 'at least 45% marks in HSSC');
    final history = prog('BS History', 'Intermediate F.A./F.Sc');
    final s = inter(InterGroup.fa)
      ..fields = {Field.social}
      ..cities = {City.lahore};
    expect(
      [
        for (final m in ProgramMatcher.rank(s, [history, english, law])) m.program,
      ],
      [law, english, history],
    );
  });

  test('vague names fall back to the department', () {
    expect(Field.of('BS (4-Year)', 'Institute of Zoology'), {Field.science});
    expect(Field.of('BS Software Engineering', null), {Field.computing});
  });

  test('stored results round-trip, and damaged ones are ignored', () {
    final s = inter(InterGroup.ics)
      ..icsThird = Subject.economics
      ..aGrades = {Subject.law: 'A*'}
      ..oGrades = {'B': 8}
      ..fields = {Field.arts}
      ..cities = {City.multan};
    expect(Student.decode(s.encode())!.toJson(), s.toJson());
    expect(Student.decode('{"o_level": 3}'), isNull);
    expect(Student.decode(null), isNull);
  });

  test('LUMS wording: FA and FSc minimums differ, plain FSc is both groups, A Levels need three Bs', () {
    const oa =
        "O-Level results (in at least 8 subjects including Mathematics) with an average grade of at least 'B' in all "
        'subjects attempted. A-Level (in at least three full-credit A-Level subjects) with an average of 3 Bs across '
        'the best three subjects.';
    final english = prog(
      'BA (Honours) English',
      'Successful completion of Matric with 75% marks or above and FA with 70% marks or above/FSc/ ICS/ICOM with 75% '
          'marks or above; $oa',
    );
    final physics = prog(
      'BS Physics',
      'Successful completion of Matric with 75% marks or above and FSc/ICS with 75% marks or above; $oa',
    );
    expect(ProgramMatcher.check(inter(InterGroup.fa, got: 710), english).need, 70);
    expect(fit(inter(InterGroup.fa, got: 710), english), Fit.yes);
    expect(ProgramMatcher.check(inter(InterGroup.preMed), english).need, 75);
    expect(fit(inter(InterGroup.preEng), physics), Fit.yes);
    expect(fit(inter(InterGroup.preMed), physics), Fit.yes);
    expect(fit(inter(InterGroup.fa), physics), Fit.no);
    Student a(String grade) => Student()
      ..oLevel = true
      ..aLevel = true
      ..oGrades = {'A': 8}
      ..aGrades = {Subject.maths: grade, Subject.physics: 'B', Subject.chemistry: 'B'};
    expect(fit(a('B'), physics), Fit.yes);
    expect(fit(a('C'), physics), Fit.close); // 71.7 of the 75 three Bs are worth
  });
}
