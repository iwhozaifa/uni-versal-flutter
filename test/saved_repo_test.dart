import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:universal/modules/browsing/saved/saved_repo.dart';

import 'fixtures.dart';

void main() {
  sqfliteFfiInit();
  late SavedRepo repo;

  setUp(() => repo = SavedRepo(factory: databaseFactoryFfi, path: inMemoryDatabasePath));
  tearDown(() => repo.close());

  test('saves full snapshots for offline use', () async {
    await repo.save('a', uni: nust);
    await repo.save('a', program: bscs);
    expect((await repo.universities('a')).single.minFeeUg, nust.minFeeUg);
    final p = (await repo.programs('a')).single;
    expect(p.curriculum, bscs.curriculum);
    expect(p.feeRaw, bscs.feeRaw);
  });

  test('saving twice replaces, removing deletes', () async {
    await repo.save('a', uni: nust);
    await repo.save('a', uni: nust);
    expect(await repo.universities('a'), hasLength(1));
    await repo.remove('a', nust.id);
    expect(await repo.universities('a'), isEmpty);
  });

  test('each user only sees their own list', () async {
    await repo.save('a', uni: nust);
    await repo.save('b', program: bscs);
    expect((await repo.statuses('a')).keys, [nust.id]);
    expect((await repo.statuses('b')).keys, [bscs.id]);
    expect(await repo.programs('a'), isEmpty);
  });

  test('status is kept per item', () async {
    await repo.save('a', program: bscs);
    expect(await repo.statuses('a'), {bscs.id: SavedStatus.planning});
    await repo.setStatus('a', bscs.id, SavedStatus.applied);
    expect(await repo.statuses('a'), {bscs.id: SavedStatus.applied});
  });

  test('a list saved by the previous version survives the upgrade', () async {
    final dir = await Directory.systemTemp.createTemp('saved');
    addTearDown(() => dir.delete(recursive: true));
    final path = '${dir.path}/saved.db';
    final old = await databaseFactoryFfi.openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: 1,
        onCreate: (db, _) => db.execute(
          'CREATE TABLE saved (user_id TEXT NOT NULL, item_id TEXT NOT NULL, kind TEXT NOT NULL, '
          'snapshot TEXT NOT NULL, saved_at INTEGER NOT NULL, PRIMARY KEY (user_id, item_id))',
        ),
      ),
    );
    await old.insert('saved', {
      'user_id': 'a',
      'item_id': bscs.id,
      'kind': 'program',
      'snapshot': jsonEncode(bscs.toJson()),
      'saved_at': 1,
    });
    await old.close();
    final upgraded = SavedRepo(factory: databaseFactoryFfi, path: path);
    addTearDown(upgraded.close);
    expect((await upgraded.programs('a')).single.name, bscs.name);
    expect(await upgraded.statuses('a'), {bscs.id: SavedStatus.planning});
  });
}
