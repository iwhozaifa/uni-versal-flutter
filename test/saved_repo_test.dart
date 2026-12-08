import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:universal/modules/browsing/saved/saved_repo.dart';

import 'support/fakes.dart';

void main() {
  sqfliteFfiInit();
  late SavedRepo repo;

  setUp(() {
    repo = SavedRepo(factory: databaseFactoryFfi, path: inMemoryDatabasePath);
  });

  tearDown(() => repo.close());

  test('saves and reads full university snapshots', () async {
    await repo.saveUniversity('a', Sample.nust);
    final list = await repo.universities('a');
    expect(list, hasLength(1));
    expect(list.first.item.name, Sample.nust.name);
    expect(list.first.item.minFeeUg, Sample.nust.minFeeUg);
    expect(list.first.item.scholarships, Sample.nust.scholarships);
  });

  test('program snapshot has everything the detail page needs offline', () async {
    final p = Sample.program();
    await repo.saveProgram('a', p);
    final back = (await repo.programs('a')).single.item;
    expect(back.eligibility, p.eligibility);
    expect(back.curriculum, p.curriculum);
    expect(back.feeRaw, p.feeRaw);
    expect(back.admissionOpen, isNotNull);
    expect(back.universityName, Sample.nust.name);
  });

  test('saving twice replaces, removing deletes', () async {
    await repo.saveUniversity('a', Sample.nust);
    await repo.saveUniversity('a', Sample.nust);
    expect(await repo.universities('a'), hasLength(1));
    await repo.removeUniversity('a', Sample.nust.id);
    expect(await repo.universities('a'), isEmpty);
  });

  test('each user only sees their own list', () async {
    await repo.saveUniversity('a', Sample.nust);
    await repo.saveProgram('b', Sample.program());
    expect(await repo.universities('b'), isEmpty);
    expect(await repo.programs('a'), isEmpty);
    expect(await repo.savedIds('a'), {Sample.nust.id});
    expect(await repo.savedIds('b'), {'p1'});
  });
}
