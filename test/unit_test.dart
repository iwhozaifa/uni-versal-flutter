import 'package:flutter_test/flutter_test.dart';
import 'package:universal/core/format.dart';
import 'package:universal/modules/auth_admin/admin/record_validators.dart';
import 'package:universal/modules/auth_admin/routes/routes.dart';
import 'package:universal/modules/browsing/links.dart';
import 'package:universal/modules/data_backend/models/program.dart';
import 'package:universal/modules/data_backend/models/university.dart';

import 'fixtures.dart';

void main() {
  test('University JSON round-trip', () {
    final u = University.fromJson(nust.toJson());
    expect(u.name, nust.name);
    expect(u.city, City.islamabad);
    expect(u.programCount, 61);
    expect(u.minFeeUg, 195000);
  });

  test('Program JSON round-trip keeps dates, curriculum and university', () {
    final back = Program.fromJson(bscs.toJson());
    expect(back.curriculum, bscs.curriculum);
    expect(back.admissionDeadline, DateTime(2026, 6, 30));
    expect(back.universityName, nust.name);
    expect(back.level, Level.ug);
    expect(back.feePerSemester, 195000);
  });

  test('eligibility splits into sentences but keeps abbreviations whole', () {
    Program withElig(String e) => Program.fromJson({...bscs.toJson(), 'eligibility': e});
    expect(withElig('F.A./F.Sc./I.Com. or equivalent with minimum 2nd Division').eligibilityPoints, hasLength(1));
    expect(
      withElig('FSc with 75% marks or above; O-Level results. Applicants must take Mathematics. A-Level with 3 Bs.')
          .eligibilityPoints,
      ['FSc with 75% marks or above;', 'O-Level results.', 'Applicants must take Mathematics.', 'A-Level with 3 Bs.'],
    );
    expect(withElig('  ').eligibilityPoints, isEmpty); // shown as "Not published."
  });

  test('route guards keep guests and students out of admin routes', () {
    expect(guardRoute(Routes.program, signedIn: false, isAdmin: false), GuardResult.allow);
    expect(guardRoute(Routes.admin, signedIn: false, isAdmin: false), GuardResult.needsLogin);
    expect(guardRoute(Routes.adminEditProgram, signedIn: true, isAdmin: false), GuardResult.forbidden);
    expect(guardRoute(Routes.admin, signedIn: true, isAdmin: true), GuardResult.allow);
  });

  test('format', () {
    expect(Fmt.pkr(185000), 'Rs 185,000');
    expect(Fmt.pkr(null), '-');
    expect(Fmt.date(DateTime(2026, 6, 1)), '1 Jun 2026');
  });

  test('maps link uses name, address and city', () {
    final uri = Links.mapsFor(nust);
    expect(uri.host, 'www.google.com');
    expect(uri.queryParameters['query'], 'National University of Sciences and Technology, H-12, Islamabad, Pakistan');
  });

  test('fee validator', () {
    expect(RecordValidators.fee(''), isNull);
    expect(RecordValidators.fee('185,000'), isNull);
    expect(RecordValidators.fee('0'), isNotNull);
    expect(RecordValidators.fee('abc'), isNotNull);
    expect(RecordValidators.fee('9000000'), isNotNull);
    expect(RecordValidators.parseFee('185,000'), 185000);
  });

  test('deadline must not be before opening', () {
    final a = DateTime(2026, 6, 1);
    final b = DateTime(2026, 6, 30);
    expect(RecordValidators.deadline(a, b), isNull);
    expect(RecordValidators.deadline(b, a), isNotNull);
    expect(RecordValidators.deadline(null, a), isNull);
  });
}
