import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/theme/city_palette.dart';
import 'models/program.dart';
import 'models/university.dart';

/// Filters for the Search screen. All fields optional.
class SearchQuery {
  const SearchQuery({this.text = '', this.level, this.city, this.minFee, this.maxFee});

  final String text;
  final Level? level;
  final City? city;
  final int? minFee;
  final int? maxFee;

  bool get isEmpty => text.trim().isEmpty && level == null && city == null && minFee == null && maxFee == null;

  int get activeFilterCount =>
      (level != null ? 1 : 0) + (city != null ? 1 : 0) + (minFee != null || maxFee != null ? 1 : 0);

  SearchQuery copyWith({
    String? text,
    Level? Function()? level,
    City? Function()? city,
    int? Function()? minFee,
    int? Function()? maxFee,
  }) => SearchQuery(
    text: text ?? this.text,
    level: level != null ? level() : this.level,
    city: city != null ? city() : this.city,
    minFee: minFee != null ? minFee() : this.minFee,
    maxFee: maxFee != null ? maxFee() : this.maxFee,
  );
}

class SearchResults {
  const SearchResults(this.universities, this.programs);
  final List<University> universities;
  final List<Program> programs;
  bool get isEmpty => universities.isEmpty && programs.isEmpty;
}

/// Reads approved data for students and lets admins review/edit/remove it.
/// RLS on the server decides what each caller can see; this class never
/// relies on client-side filtering for security.
class SupabaseRepo {
  SupabaseRepo([this._override]);

  final SupabaseClient? _override;

  /// Resolved lazily so tests can subclass without initialising Supabase.
  SupabaseClient get _client => _override ?? Supabase.instance.client;

  // ───────────────────────── Student-facing reads ─────────────────────────

  Future<List<University>> universitiesIn(City city) async {
    final rows = await _client
        .from('university_cards')
        .select()
        .eq('city', city.label)
        .order('program_count', ascending: false)
        .order('name');
    return rows.map(University.fromJson).toList();
  }

  /// How many universities each city has (for the city picker).
  Future<Map<City, int>> cityCounts() async {
    final rows = await _client.from('university_cards').select('city');
    final counts = {for (final c in City.values) c: 0};
    for (final r in rows) {
      final c = City.fromLabel(r['city'] as String?);
      if (c != null) counts[c] = counts[c]! + 1;
    }
    return counts;
  }

  Future<University?> university(String id) async {
    final row = await _client.from('university_cards').select().eq('id', id).maybeSingle();
    return row == null ? null : University.fromJson(row);
  }

  Future<List<Program>> programsOf(String universityId) async {
    final rows = await _client
        .from('program_search')
        .select()
        .eq('university_id', universityId)
        .order('level')
        .order('name');
    return rows.map(Program.fromJson).toList();
  }

  Future<Program?> program(String id) async {
    final row = await _client.from('program_search').select().eq('id', id).maybeSingle();
    return row == null ? null : Program.fromJson(row);
  }

  Future<SearchResults> search(SearchQuery q) async {
    final text = _escape(q.text.trim());

    // Programs: match program name, discipline or university name.
    var pq = _client.from('program_search').select();
    if (text.isNotEmpty) {
      pq = pq.or('name.ilike.%$text%,discipline.ilike.%$text%,university_name.ilike.%$text%');
    }
    if (q.level != null) pq = pq.eq('level', q.level!.code);
    if (q.city != null) pq = pq.eq('university_city', q.city!.label);
    if (q.minFee != null) pq = pq.gte('fee_per_semester_pkr', q.minFee!);
    if (q.maxFee != null) pq = pq.lte('fee_per_semester_pkr', q.maxFee!);

    // Universities: name match only, and only when no program-specific filters.
    final wantUnis = text.isNotEmpty && q.level == null && q.minFee == null && q.maxFee == null;
    Future<List<Map<String, dynamic>>>? uq;
    if (wantUnis) {
      var u = _client.from('university_cards').select().ilike('name', '%$text%');
      if (q.city != null) u = u.eq('city', q.city!.label);
      uq = u.order('name').limit(20);
    }

    final programs = await pq.order('fee_per_semester_pkr', ascending: true, nullsFirst: false).limit(80);
    final unis = uq == null ? const <Map<String, dynamic>>[] : await uq;
    return SearchResults(unis.map(University.fromJson).toList(), programs.map(Program.fromJson).toList());
  }

  /// PostgREST `or()` uses commas and parentheses as syntax.
  static String _escape(String s) => s.replaceAll(RegExp(r'[,()%*\\]'), ' ');

  // ──────────────────────────── Admin operations ────────────────────────────

  Future<({List<University> universities, List<Program> programs})> pendingQueue() async {
    final u = await _client.from('university_cards').select().eq('status', 'pending').order('name');
    final p = await _client
        .from('program_search')
        .select()
        .eq('status', 'pending')
        .order('university_name')
        .order('name');
    return (universities: u.map(University.fromJson).toList(), programs: p.map(Program.fromJson).toList());
  }

  Future<List<University>> allUniversities({City? city, String text = ''}) async {
    var q = _client.from('university_cards').select();
    if (city != null) q = q.eq('city', city.label);
    if (text.trim().isNotEmpty) q = q.ilike('name', '%${_escape(text.trim())}%');
    final rows = await q.order('name');
    return rows.map(University.fromJson).toList();
  }

  Future<({int pendingUnis, int pendingPrograms, int universities, int programs})> adminCounts() async {
    final results = await Future.wait([
      _client.from('universities').count().eq('status', 'pending').isFilter('deleted_at', null),
      _client.from('programs').count().eq('status', 'pending').isFilter('deleted_at', null),
      _client.from('universities').count().isFilter('deleted_at', null),
      _client.from('programs').count().isFilter('deleted_at', null),
    ]);
    return (pendingUnis: results[0], pendingPrograms: results[1], universities: results[2], programs: results[3]);
  }

  Future<void> approveUniversity(String id) => _client.from('universities').update({'status': 'approved'}).eq('id', id);

  Future<void> approveProgram(String id) => _client.from('programs').update({'status': 'approved'}).eq('id', id);

  /// Saving an edit locks the row so the crawler won't overwrite it.
  Future<void> updateUniversity(University u) =>
      _client.from('universities').update({...u.toEditableRow(), 'locked': true, 'status': 'approved'}).eq('id', u.id);

  Future<void> updateProgram(Program p) =>
      _client.from('programs').update({...p.toEditableRow(), 'locked': true, 'status': 'approved'}).eq('id', p.id);

  /// Soft delete: hidden everywhere, and the crawler won't re-add it.
  Future<void> removeUniversity(String id) =>
      _client.from('universities').update({'deleted_at': DateTime.now().toUtc().toIso8601String()}).eq('id', id);

  Future<void> removeProgram(String id) =>
      _client.from('programs').update({'deleted_at': DateTime.now().toUtc().toIso8601String()}).eq('id', id);
}
