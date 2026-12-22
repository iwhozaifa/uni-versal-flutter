import 'package:flutter_test/flutter_test.dart';
import 'package:universal/modules/browsing/search/catalogue_search.dart';
import 'package:universal/modules/data_backend/models/program.dart';
import 'package:universal/modules/data_backend/models/university.dart';
import 'package:universal/modules/matching/merit.dart';
import 'package:universal/modules/matching/student.dart';

const fast = 'National University of Computer & Emerging Sciences';
const bzu = 'Bahauddin Zakariya University';

Program prog(String name, String uni, {int? fee, String? dept, DateTime? open, DateTime? end, String? expected}) =>
    Program(
      id: '$uni$name',
      universityId: uni,
      universityName: uni,
      name: name,
      level: name.startsWith('MS') ? Level.ms : Level.ug,
      feePerSemester: fee,
      discipline: dept,
      city: uni == bzu ? City.multan : City.islamabad,
      admissionOpen: open,
      admissionDeadline: end,
      expectedOpening: expected,
    );

void main() {
  final unis = [
    const University(id: '1', name: bzu, city: City.multan),
    const University(id: '2', name: fast, city: City.islamabad),
    const University(id: '3', name: 'Lahore University of Management Sciences', city: City.lahore),
  ];
  final programs = [
    prog('BS Computer Science', fast, fee: 201000),
    prog('BS (4-Year)', bzu, dept: 'Institute of Zoology'),
    prog('B.Sc. Civil Engineering', bzu),
    prog('MS Computer Science', fast, fee: 96000),
  ];
  (List<String>, List<String>) find(String q, [SearchFilters? f]) {
    final (u, p) = searchCatalogue(q, f ?? SearchFilters(), unis, programs);
    return ([for (final x in u) x.id], [for (final x in p) x.name]);
  }

  test('search: short forms, nicknames, departments and dotted degrees', () {
    expect(find('cs').$2, ['BS Computer Science', 'MS Computer Science']);
    expect(find('fast').$1, ['2']);
    expect(find('lums').$1, ['3']);
    expect(find('bzu civil').$2, ['B.Sc. Civil Engineering']);
    expect(find('bsc').$2, ['B.Sc. Civil Engineering']);
    expect(find('zoology').$2, ['BS (4-Year)']);
    expect(find('zzz').$2, isEmpty);
    expect(find('').$1, hasLength(3));
  });

  test('search filters combine, and program filters hide universities', () {
    final (u, p) = find('', SearchFilters()..level = Level.ms);
    expect(u, isEmpty);
    expect(p, ['MS Computer Science']);
    expect(find('', SearchFilters()..maxFee = 100000).$2, ['MS Computer Science']); // unpublished fees are left out
    expect(find('', SearchFilters()..field = Field.science).$2, ['BS (4-Year)']);
    expect(find('', SearchFilters()..city = City.multan).$1, ['1']);
    final f = SearchFilters()..city = City.multan;
    f.active.single.$2();
    expect(f.city, isNull);
  });

  test('admission phases around the dates', () {
    final p = prog('BS X', fast, open: DateTime(2026, 5, 20), end: DateTime(2026, 6, 30));
    AdmissionPhase? on(int m, int d) => p.admission(DateTime(2026, m, d, 15))?.phase;
    expect(on(5, 19), AdmissionPhase.upcoming);
    expect(on(5, 20), AdmissionPhase.open);
    expect(on(6, 30), AdmissionPhase.open);
    expect(p.admission(DateTime(2026, 6, 30, 23))!.text, contains('last day'));
    expect(p.admission(DateTime(2026, 6, 29))!.text, contains('1 day left'));
    expect(on(7, 1), AdmissionPhase.closed);
    expect(prog('BS X', bzu, expected: 'July').admission(DateTime(2026))!.phase, AdmissionPhase.expected);
    expect(prog('BS X', bzu).admission(DateTime(2026)), isNull);
  });

  test('merit formulas', () {
    expect(MeritFormula.of(prog('BS Computer Science', fast)), MeritFormula.fastOther);
    expect(MeritFormula.of(prog('BS Civil Engineering', fast)), MeritFormula.fastEngineering);
    expect(
      MeritFormula.of(prog('BS Computer Science', bzu, dept: 'Department of Computer Science')),
      MeritFormula.bzuComputerScience,
    );
    expect(MeritFormula.of(prog('BS Physics', bzu)), isNull);
    expect(MeritFormula.of(prog('MS Computer Science', fast)), isNull);
    expect(MeritFormula.fastOther.aggregate(85, 78, 60), closeTo(69.7, 1e-9));
    for (final f in [MeritFormula.fastOther, MeritFormula.fastEngineering, MeritFormula.bzuComputerScience]) {
      expect(f.matric + f.inter + f.test, 100);
    }
  });
}
