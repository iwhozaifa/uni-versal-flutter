import 'dart:convert';

import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../../data_backend/models/program.dart';
import '../../data_backend/models/university.dart';

/// Where a student stands with a saved program.
enum SavedStatus {
  planning('Planning'),
  applied('Applied'),
  accepted('Accepted');

  const SavedStatus(this.label);
  final String label;
}

/// Offline shortlist in SQLite. Each row holds a full JSON snapshot, scoped to
/// a user id so two accounts on one phone keep separate lists.
class SavedRepo {
  SavedRepo({DatabaseFactory? factory, this.path}) : _factory = factory ?? databaseFactory;

  final DatabaseFactory _factory;

  /// Override the database file (tests use an in-memory path).
  final String? path;
  Database? _db;

  Future<Database> get _database async => _db ??= await _factory.openDatabase(
    // shortcut: new file name instead of a migration; lists saved by the old two-table build are dropped.
    path ?? p.join(await _factory.getDatabasesPath(), 'saved.db'),
    options: OpenDatabaseOptions(
      version: 2,
      onUpgrade: (db, _, _) => db.execute("ALTER TABLE saved ADD COLUMN status TEXT NOT NULL DEFAULT 'planning'"),
      onCreate: (db, _) => db.execute('''
        CREATE TABLE saved (
          user_id  TEXT NOT NULL,
          item_id  TEXT NOT NULL,
          kind     TEXT NOT NULL,
          snapshot TEXT NOT NULL,
          saved_at INTEGER NOT NULL,
          status   TEXT NOT NULL DEFAULT 'planning',
          PRIMARY KEY (user_id, item_id)
        )'''),
    ),
  );

  Future<void> close() async {
    await _db?.close();
    _db = null;
  }

  /// Pass exactly one of [uni] or [program].
  Future<void> save(String userId, {University? uni, Program? program}) async => (await _database).insert('saved', {
    'user_id': userId,
    'item_id': uni?.id ?? program!.id,
    'kind': uni != null ? 'uni' : 'program',
    'snapshot': jsonEncode(uni?.toJson() ?? program!.toJson()),
    'saved_at': DateTime.now().millisecondsSinceEpoch,
  }, conflictAlgorithm: ConflictAlgorithm.replace);

  Future<void> remove(String userId, String id) async =>
      (await _database).delete('saved', where: 'user_id = ? AND item_id = ?', whereArgs: [userId, id]);

  Future<List<University>> universities(String userId) => _list(userId, 'uni', University.fromJson);

  Future<List<Program>> programs(String userId) => _list(userId, 'program', Program.fromJson);

  Future<void> setStatus(String userId, String id, SavedStatus status) async => (await _database).update(
    'saved',
    {'status': status.name},
    where: 'user_id = ? AND item_id = ?',
    whereArgs: [userId, id],
  );

  /// Every saved id with its status.
  Future<Map<String, SavedStatus>> statuses(String userId) async {
    final rows = await (await _database).query(
      'saved',
      columns: ['item_id', 'status'],
      where: 'user_id = ?',
      whereArgs: [userId],
    );
    return {for (final r in rows) r['item_id'] as String: SavedStatus.values.byName(r['status'] as String)};
  }

  Future<List<T>> _list<T>(String userId, String kind, T Function(Map<String, dynamic>) fromJson) async {
    final rows = await (await _database).query(
      'saved',
      where: 'user_id = ? AND kind = ?',
      whereArgs: [userId, kind],
      orderBy: 'saved_at DESC',
    );
    return [for (final r in rows) fromJson(jsonDecode(r['snapshot'] as String) as Map<String, dynamic>)];
  }
}
