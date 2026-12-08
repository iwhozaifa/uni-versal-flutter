import 'package:flutter_test/flutter_test.dart';
import 'package:universal/modules/auth_admin/routes/routes.dart';
import 'package:universal/core/theme/city_palette.dart';
import 'package:universal/core/utils/format.dart';
import 'package:universal/modules/browsing/links.dart';
import 'package:universal/modules/auth_admin/admin/record_validators.dart';
import 'package:universal/modules/data_backend/models/program.dart';
import 'package:universal/modules/data_backend/models/university.dart';

import 'support/fakes.dart';

void main() {
  group('models', () {
    test('University JSON round-trip keeps derived fields', () {
      final u = University.fromJson(Sample.nust.toJson());
      expect(u.name, Sample.nust.name);
      expect(u.city, City.islamabad);
      expect(u.programCount, 61);
      expect(u.minFeeUg, 195000);
      expect(u.status, RecordStatus.approved);
    });

    test('initials', () {
      expect(Sample.nust.initials, 'NS'); // "National ... Sciences" (filler words skipped)
      expect(const University(id: '1', name: 'NUST', city: City.islamabad).initials, 'NUST');
      expect(const University(id: '1', name: 'University of the Punjab', city: City.lahore).initials, 'P');
      expect(Sample.comsats.initials, 'CI');
      expect(
        const University(
          id: '1',
          name: 'National University of Sciences & Technology (NUST)',
          city: City.islamabad,
        ).initials,
        'NUST',
      );
    });

    test('Program JSON round-trip keeps dates, curriculum and university', () {
      final p = Sample.program();
      final back = Program.fromJson(p.toJson());
      expect(back.curriculum, p.curriculum);
      expect(back.admissionDeadline!.day, p.admissionDeadline!.day);
      expect(back.universityName, Sample.nust.name);
      expect(back.level, Level.ug);
      expect(back.feePerSemester, 195000);
    });

    test('admission state', () {
      final base = Sample.program();
      final today = DateTime(2026, 6, 15);
      Program withDates(DateTime? o, DateTime? d) => Program.fromJson({
        ...base.toJson(),
        'admission_open': o?.toIso8601String(),
        'admission_deadline': d?.toIso8601String(),
      });
      expect(withDates(DateTime(2026, 6, 1), DateTime(2026, 6, 30)).admissionState(today), AdmissionState.open);
      expect(withDates(DateTime(2026, 7, 1), DateTime(2026, 7, 30)).admissionState(today), AdmissionState.upcoming);
      expect(withDates(DateTime(2026, 5, 1), DateTime(2026, 6, 14)).admissionState(today), AdmissionState.closed);
      expect(withDates(null, null).admissionState(today), AdmissionState.unknown);
    });
  });

  group('route guards', () {
    test('guests can browse but not save, compare or administer', () {
      expect(guardRoute(Routes.cityUniversities, signedIn: false, isAdmin: false), GuardResult.allow);
      expect(guardRoute(Routes.program, signedIn: false, isAdmin: false), GuardResult.allow);
      expect(guardRoute(Routes.saved, signedIn: false, isAdmin: false), GuardResult.needsLogin);
      expect(guardRoute(Routes.compare, signedIn: false, isAdmin: false), GuardResult.needsLogin);
      expect(guardRoute(Routes.admin, signedIn: false, isAdmin: false), GuardResult.needsLogin);
    });

    test('students are kept out of admin routes', () {
      expect(guardRoute(Routes.saved, signedIn: true, isAdmin: false), GuardResult.allow);
      expect(guardRoute(Routes.admin, signedIn: true, isAdmin: false), GuardResult.forbidden);
      expect(guardRoute(Routes.adminEditProgram, signedIn: true, isAdmin: false), GuardResult.forbidden);
    });

    test('admins reach admin routes', () {
      expect(guardRoute(Routes.adminReview, signedIn: true, isAdmin: true), GuardResult.allow);
    });
  });

  group('format', () {
    test('pkr', () {
      expect(Fmt.pkr(185000), 'Rs 185,000');
      expect(Fmt.pkr(null), '—');
      expect(Fmt.pkrShort(85000), 'Rs 85k');
      expect(Fmt.pkrShort(150000), 'Rs 1.5 lac');
      expect(Fmt.pkrShort(100000), 'Rs 1 lac');
      expect(Fmt.pkrShort(1250000), 'Rs 13 lac');
    });

    test('days', () {
      final now = DateTime(2026, 3, 10, 18);
      expect(Fmt.daysUntil(DateTime(2026, 3, 12), now), 2);
      expect(Fmt.relativeDays(0), 'today');
      expect(Fmt.relativeDays(1), 'tomorrow');
      expect(Fmt.relativeDays(-3), '3 days ago');
    });

    test('maps link uses name, address and city', () {
      final uri = Links.mapsFor(Sample.comsats);
      expect(uri.host, 'www.google.com');
      expect(uri.queryParameters['api'], '1');
      expect(uri.queryParameters['query'], contains('COMSATS University Islamabad'));
      expect(uri.queryParameters['query'], contains('Park Road'));
    });
  });

  group('admin form validators', () {
    test('fee', () {
      expect(RecordValidators.fee(''), isNull);
      expect(RecordValidators.fee('185,000'), isNull);
      expect(RecordValidators.fee('0'), isNotNull);
      expect(RecordValidators.fee('abc'), isNotNull);
      expect(RecordValidators.fee('9000000'), isNotNull);
      expect(RecordValidators.parseFee('185,000'), 185000);
    });

    test('url', () {
      expect(RecordValidators.url(''), isNull);
      expect(RecordValidators.url('nust.edu.pk'), isNull);
      expect(RecordValidators.url('https://pu.edu.pk/admissions'), isNull);
      expect(RecordValidators.url('not a url'), isNotNull);
    });

    test('deadline after opening', () {
      final a = DateTime(2026, 6, 1);
      final b = DateTime(2026, 6, 30);
      expect(RecordValidators.deadline(a, b), isNull);
      expect(RecordValidators.deadline(b, a), isNotNull);
      expect(RecordValidators.deadline(null, a), isNull);
    });
  });
}
