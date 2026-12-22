import 'package:supabase_flutter/supabase_flutter.dart';

import 'models/program.dart';
import 'models/university.dart';

final repo = SupabaseRepo();

/// Reads approved data for students and lets admins review, edit and remove it.
/// Row-level security on the server decides what each caller can see.
// Supabase's order() sorts descending by default, so every call passes ascending: true.
class SupabaseRepo {
  SupabaseClient get _db => Supabase.instance.client;

  Future<List<University>>? _universities;
  Future<List<Program>>? _programs;

  /// All approved universities, loaded once per run and shared by every screen.
  Future<List<University>> universities() => _universities ??= _db
      .from('university_cards')
      .select()
      .eq('status', 'approved')
      .order('name', ascending: true)
      .then((rows) => rows.map(University.fromJson).toList())
      .onError((e, st) {
        _universities = null; // a failed load must not stick, so Try again works
        Error.throwWithStackTrace(e!, st);
      });

  /// All approved programs, loaded once per run and shared by every screen.
  // shortcut: one request, so Supabase's 1,000-row cap applies; page it when the catalogue gets near that.
  Future<List<Program>> programs() => _programs ??= _loadPrograms().onError((e, st) {
    _programs = null;
    Error.throwWithStackTrace(e!, st);
  });

  Future<List<Program>> _loadPrograms() async {
    // Admins can also read programs of a university still in review; leave those out, as students see it.
    final approved = {for (final u in await universities()) u.id};
    final rows = await _db.from('program_search').select().eq('status', 'approved').order('name', ascending: true);
    return [
      for (final p in rows.map(Program.fromJson))
        if (approved.contains(p.universityId)) p,
    ];
  }

  /// Drops the shared lists after an admin change.
  void _changed(_) => _universities = _programs = null;

  Future<List<Program>> programsOf(String universityId) async {
    final rows = await _db
        .from('program_search')
        .select()
        .eq('university_id', universityId)
        .order('level', ascending: true)
        .order('name', ascending: true);
    return rows.map(Program.fromJson).toList();
  }

  // ─── Admin ───

  Future<(List<University>, List<Program>)> pendingQueue() async {
    final u = await _db.from('university_cards').select().eq('status', 'pending').order('name', ascending: true);
    final p = await _db.from('program_search').select().eq('status', 'pending').order('name', ascending: true);
    return (u.map(University.fromJson).toList(), p.map(Program.fromJson).toList());
  }

  /// [table] is `universities` or `programs`.
  Future<void> approve(String table, String id) =>
      _db.from(table).update({'status': 'approved'}).eq('id', id).then(_changed);

  /// Soft delete: hidden everywhere, and the crawler won't re-add it.
  Future<void> remove(String table, String id) =>
      _db.from(table).update({'deleted_at': DateTime.now().toUtc().toIso8601String()}).eq('id', id).then(_changed);

  /// Saving an edit locks the row so the crawler won't overwrite it.
  Future<void> updateProgram(Program p) => _db
      .from('programs')
      .update({...p.toEditableRow(), 'locked': true, 'status': 'approved'})
      .eq('id', p.id)
      .then(_changed);
}
