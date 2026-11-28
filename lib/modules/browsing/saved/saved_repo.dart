import 'dart:convert';

import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../../data_backend/models/program.dart';
import '../../data_backend/models/university.dart';

/// A saved university or program, stored as a full JSON snapshot so it can be
/// opened later with no internet.
class SavedEntry<T> {
  const SavedEntry(this.item, this.savedAt);
  final T item;
  final DateTime savedAt;
}

/// Offline shortlist in SQLite. Every row is scoped to a user id, so two
/// accounts on the same phone keep separate lists.
class SavedRepo {
  SavedRepo({DatabaseFactory? factory, this.path}) : _factoryOverride = factory;

  final DatabaseFactory? _factoryOverride;
  DatabaseFactory get _factory => _factoryOverride ?? databaseFactory;

  /// Override the database file (tests use an in-memory path).
  final String? path;
  Database? _db;

  static const _version = 1;
  static const _unis = 'saved_universities';
  static const _programs = 'saved_programs';

  Future<Database> get _database async {
    if (_db != null) return _db!;
    final file = path ?? p.join(await _factory.getDatabasesPath(), 'universal_saved.db');
    _db = await _factory.openDatabase(
      file,
      options: OpenDatabaseOptions(
        version: _version,
        onCreate: (db, _) async {
          for (final table in [_unis, _programs]) {
            await db.execute('''
              CREATE TABLE $table (
                user_id   TEXT NOT NULL,
                item_id   TEXT NOT NULL,
                snapshot  TEXT NOT NULL,
                saved_at  INTEGER NOT NULL,
                PRIMARY KEY (user_id, item_id)
              )''');
          }
        },
      ),
    );
    return _db!;
  }

  Future<void> close() async {
    await _db?.close();
    _db = null;
  }

  Future<void> saveUniversity(String userId, University u) => _save(_unis, userId, u.id, u.toJson());
  Future<void> removeUniversity(String userId, String id) => _remove(_unis, userId, id);
  Future<List<SavedEntry<University>>> universities(String userId) => _list(_unis, userId, University.fromJson);

  Future<void> saveProgram(String userId, Program prog) => _save(_programs, userId, prog.id, prog.toJson());
  Future<void> removeProgram(String userId, String id) => _remove(_programs, userId, id);
  Future<List<SavedEntry<Program>>> programs(String userId) => _list(_programs, userId, Program.fromJson);

  /// All saved ids for a user, for quick "is this saved?" checks.
  Future<Set<String>> savedIds(String userId) async {
    final db = await _database;
    final a = await db.query(_unis, columns: ['item_id'], where: 'user_id = ?', whereArgs: [userId]);
    final b = await db.query(_programs, columns: ['item_id'], where: 'user_id = ?', whereArgs: [userId]);
    return {...a.map((r) => r['item_id'] as String), ...b.map((r) => r['item_id'] as String)};
  }

  Future<void> _save(String table, String userId, String id, Map<String, dynamic> json) async {
    final db = await _database;
    await db.insert(table, {
      'user_id': userId,
      'item_id': id,
      'snapshot': jsonEncode(json),
      'saved_at': DateTime.now().millisecondsSinceEpoch,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> _remove(String table, String userId, String id) async {
    final db = await _database;
    await db.delete(table, where: 'user_id = ? AND item_id = ?', whereArgs: [userId, id]);
  }

  Future<List<SavedEntry<T>>> _list<T>(String table, String userId, T Function(Map<String, dynamic>) fromJson) async {
    final db = await _database;
    final rows = await db.query(table, where: 'user_id = ?', whereArgs: [userId], orderBy: 'saved_at DESC');
    return [
      for (final r in rows)
        SavedEntry(
          fromJson(jsonDecode(r['snapshot'] as String) as Map<String, dynamic>),
          DateTime.fromMillisecondsSinceEpoch(r['saved_at'] as int),
        ),
    ];
  }
}
