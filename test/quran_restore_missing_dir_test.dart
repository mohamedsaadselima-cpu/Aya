import 'dart:io';

import 'package:aya_app/services/database_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// The repair writes its temporary copy of the seed into the databases
/// directory. That directory is not guaranteed to exist: a copy that has never
/// been opened through the default path leaves it absent, and on CI a clean
/// runner has no such directory until some other test happens to create it.
///
/// This file runs in its own isolate and moves the working directory first, so
/// the databases path it resolves is a directory that has never been created.
/// Before the repair created its own directory this test failed the way CI did:
/// the repair silently did nothing and the broken ayah stayed broken.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory sandbox;
  late Directory previous;
  late String seedPath;

  setUpAll(() {
    // Resolve the seed before the working directory moves, so the copy below
    // does not depend on where the process is standing.
    seedPath = p.absolute('assets/db/aya_seed.db');
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    previous = Directory.current;
    sandbox = Directory.systemTemp.createTempSync('restore_missing_dir');
    Directory.current = sandbox.path;
  });

  tearDownAll(() {
    Directory.current = previous;
    if (sandbox.existsSync()) sandbox.deleteSync(recursive: true);
  });

  test('the repair runs when the databases directory has never been created',
      () async {
    final dbDir = await getDatabasesPath();
    expect(Directory(dbDir).existsSync(), isFalse,
        reason: 'this test only means something if the directory is absent');

    final work = Directory.systemTemp.createTempSync('restore_missing_dir_db');
    final dbPath = p.join(work.path, 'aya_app.db');
    File(seedPath).copySync(dbPath);
    final db = await databaseFactoryFfi.openDatabase(dbPath);

    final original = (await db.query('ayahs',
            columns: ['text_arabic'],
            where: 'global_number = ?',
            whereArgs: [100]))
        .first['text_arabic'] as String;
    await db.update('ayahs', {'text_arabic': '${original}X'},
        where: 'global_number = ?', whereArgs: [100]);
    expect(await DatabaseService.quranTextIntact(db), isFalse,
        reason: 'the changed ayah must be seen before anything is repaired');

    final ok = await DatabaseService.ensureQuranIntact(db);
    expect(ok, isTrue,
        reason: 'a repair that cannot write its seed copy reports failure');
    expect(await DatabaseService.quranTextIntact(db), isTrue);

    final restored = (await db.query('ayahs',
            columns: ['text_arabic'],
            where: 'global_number = ?',
            whereArgs: [100]))
        .first['text_arabic'] as String;
    expect(restored, original, reason: 'the broken ayah is actually back');

    await db.close();
    work.deleteSync(recursive: true);
  });
}
