import '../data_backend/models/program.dart';
import 'student.dart';

/// Percentage weights a university gives each result; they add up to 100.
class MeritFormula {
  const MeritFormula(this.matric, this.inter, this.test, this.source);
  final int matric;
  final int inter;
  final int test;

  /// Where the weights come from, shown to the student.
  final String source;

  double aggregate(double matricPct, double interPct, double testPct) =>
      (matricPct * matric + interPct * inter + testPct * test) / 100;

  // FAST: https://www.maqsad.io/fast-aggregate-calculator (December 2026); nu.edu.pk could not be read automatically.
  // BZU: https://cs.bzu.edu.pk/meritcalc.php
  static const _fast = 'Weights as listed by maqsad.io, not by FAST itself. Confirm them on nu.edu.pk.';
  static const fastEngineering = MeritFormula(17, 50, 33, _fast);
  static const fastOther = MeritFormula(10, 40, 50, _fast);
  static const bzuComputerScience = MeritFormula(0, 100, 0, "From BZU Computer Science's page (2022 formula).");

  /// Null when no formula is known for [p]; the student then enters the weights.
  static MeritFormula? of(Program p) {
    final uni = p.universityName ?? '';
    if (p.level != Level.ug) return null;
    if (uni.contains('Emerging Sciences')) {
      return Field.of(p.name, p.discipline).contains(Field.engineering) ? fastEngineering : fastOther;
    }
    if (uni.contains('Zakariya') && p.discipline == 'Department of Computer Science') return bzuComputerScience;
    return null;
  }
}
