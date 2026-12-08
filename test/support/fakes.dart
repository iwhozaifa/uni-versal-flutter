import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:universal/core/theme/city_palette.dart';
import 'package:universal/modules/auth_admin/auth/auth_service.dart';
import 'package:universal/modules/browsing/saved/saved_repo.dart';
import 'package:universal/modules/data_backend/supabase_repo.dart';
import 'package:universal/modules/auth_admin/auth/profile.dart';
import 'package:universal/modules/data_backend/models/program.dart';
import 'package:universal/modules/data_backend/models/university.dart';

/// Sample data so screens can be rendered without a backend.
abstract final class Sample {
  /// Fixed "today" (the day the goldens were rendered); screen tests pin Fmt.now to it.
  static final now = DateTime(2026, 11, 28);

  static const nust = University(
    id: 'u1',
    name: 'National University of Sciences and Technology',
    city: City.islamabad,
    sector: 'Public',
    address: 'H-12',
    website: 'nust.edu.pk',
    status: RecordStatus.approved,
    programCount: 61,
    minFeeUg: 195000,
    minFeeMs: 160000,
    scholarships: 'Need-based aid covers up to 100% tuition for eligible students. Merit scholarships for top entry-test scorers.',
  );

  static const comsats = University(
    id: 'u2',
    name: 'COMSATS University Islamabad',
    city: City.islamabad,
    sector: 'Public',
    address: 'Park Road, Chak Shahzad',
    status: RecordStatus.approved,
    programCount: 38,
    minFeeUg: 118000,
    minFeeMs: 98000,
  );

  static const airUni = University(
    id: 'u3',
    name: 'Air University',
    city: City.islamabad,
    sector: 'Public',
    address: 'E-9, PAF Complex',
    status: RecordStatus.approved,
    programCount: 29,
    minFeeUg: 142000,
  );

  static const riphah = University(
    id: 'u4',
    name: 'Riphah International University',
    city: City.islamabad,
    sector: 'Private',
    address: 'I-14',
    status: RecordStatus.pending,
    programCount: 0,
  );

  static final universities = [nust, comsats, airUni, riphah];

  static Program program({
    String id = 'p1',
    String name = 'BS Computer Science',
    Level level = Level.ug,
    int? fee = 195000,
    University uni = nust,
  }) => Program(
    id: id,
    universityId: uni.id,
    name: name,
    level: level,
    discipline: 'Computing',
    duration: level == Level.ug ? '4 years' : '2 years',
    eligibility:
        'At least 60% marks in FSc Pre-Engineering or ICS, or equivalent A-levels (IBCC). NET entry test required.',
    curriculum: const [
      'Programming Fundamentals',
      'Discrete Structures',
      'Data Structures & Algorithms',
      'Operating Systems',
      'Database Systems',
      'Final Year Project',
    ],
    feePerSemester: fee,
    feeRaw: 'Rs 9,500 per credit hour + Rs 25,000 misc.',
    admissionOpen: now.subtract(const Duration(days: 10)),
    admissionDeadline: now.add(const Duration(days: 12)),
    scholarships: 'Ehsaas undergraduate scholarship available.',
    sourceUrl: 'https://nust.edu.pk/admissions',
    status: RecordStatus.approved,
    universityName: uni.name,
    universityCity: uni.city.label,
  );

  static final programs = [
    program(),
    program(id: 'p2', name: 'BS Software Engineering', fee: 205000),
    program(id: 'p3', name: 'BE Electrical Engineering', fee: 230000),
    program(id: 'p4', name: 'MS Data Science', level: Level.ms, fee: 160000),
  ];
}

class FakeRepo extends SupabaseRepo {
  FakeRepo() : super();

  @override
  Future<List<University>> universitiesIn(City city) async => Sample.universities.where((u) => u.city == city).toList();

  @override
  Future<Map<City, int>> cityCounts() async => {City.islamabad: 38, City.lahore: 52, City.multan: 14};

  @override
  Future<University?> university(String id) async => Sample.universities.firstWhere((u) => u.id == id);

  @override
  Future<List<Program>> programsOf(String universityId) async =>
      Sample.programs.where((p) => p.universityId == universityId).toList();

  @override
  Future<SearchResults> search(SearchQuery q) async => SearchResults([
    Sample.nust,
    Sample.comsats,
  ], Sample.programs.where((p) => q.level == null || p.level == q.level).toList());

  @override
  Future<({int pendingUnis, int pendingPrograms, int universities, int programs})> adminCounts() async =>
      (pendingUnis: 3, pendingPrograms: 14, universities: 104, programs: 812);
}

class FakeAuth extends AuthService {
  FakeAuth([this.profile]) : super();

  Profile? profile;

  @override
  Stream<AuthState> get changes => const Stream.empty();

  @override
  User? get currentUser => profile == null
      ? null
      : User(
          id: profile!.id,
          appMetadata: const {},
          userMetadata: const {},
          aud: 'authenticated',
          createdAt: '2026-01-01',
          email: profile!.email,
        );

  @override
  Future<Profile?> loadProfile() async => profile;

  @override
  Future<void> signOut() async => profile = null;
}

/// In-memory stand-in for SQLite (widget tests run in fake async).
class FakeSaved extends SavedRepo {
  final _u = <String, Map<String, University>>{};
  final _p = <String, Map<String, Program>>{};

  @override
  Future<void> saveUniversity(String userId, University u) async => (_u[userId] ??= {})[u.id] = u;
  @override
  Future<void> removeUniversity(String userId, String id) async => _u[userId]?.remove(id);
  @override
  Future<List<SavedEntry<University>>> universities(String userId) async =>
      (_u[userId]?.values ?? const <University>[]).map((u) => SavedEntry(u, DateTime(2026, 11, 20))).toList();
  @override
  Future<void> saveProgram(String userId, Program p) async => (_p[userId] ??= {})[p.id] = p;
  @override
  Future<void> removeProgram(String userId, String id) async => _p[userId]?.remove(id);
  @override
  Future<List<SavedEntry<Program>>> programs(String userId) async =>
      (_p[userId]?.values ?? const <Program>[]).map((p) => SavedEntry(p, DateTime(2026, 11, 21))).toList();
  @override
  Future<Set<String>> savedIds(String userId) async => {...?_u[userId]?.keys, ...?_p[userId]?.keys};
}

const student = Profile(id: 'user-1', email: 'sana@example.com', fullName: 'Sana Malik');
const admin = Profile(id: 'admin-1', email: 'admin@example.com', fullName: 'Admin Desk', role: Role.admin);
