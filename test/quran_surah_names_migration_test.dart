import 'dart:io';

import 'package:aya_app/models/offline_surahs.dart';
import 'package:aya_app/services/database_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// Version 17 rewrites the 114 surah names on an installed copy, because the
/// seed is copied only once and the older spelling would otherwise stay on the
/// phone forever. These tests open a copy of the shipped database at version 16
/// and run the real upgrade, so what is tested is the migration and not a
/// helper that happens to look like it.
///
/// Names only: the ayah text and its fingerprint are measured before and after
/// in every case rather than asserted to be fine.
Future<int> _fingerprint(Database db) async {
  var hash = 2166136261;
  for (final row in await db.rawQuery(
    'SELECT text_arabic FROM ayahs ORDER BY global_number',
  )) {
    for (final unit in (row['text_arabic'] as String? ?? '').codeUnits) {
      hash = ((hash ^ unit) * 16777619) & 0xFFFFFFFF;
    }
  }
  return hash;
}

Future<Map<int, String>> _names(Database db) async {
  final rows = await db.query('surahs', columns: ['number', 'name']);
  return <int, String>{
    for (final row in rows) row['number'] as int: row['name'] as String,
  };
}

void main() {
  setUpAll(sqfliteFfiInit);

  late Directory dir;
  late String path;

  setUp(() async {
    dir = Directory.systemTemp.createTempSync('surah_names_migration');
    path = p.join(dir.path, 'aya_app.db');
    File('assets/db/aya_seed.db').copySync(path);
    // An installed copy from the version before this migration.
    final db = await databaseFactoryFfi.openDatabase(path);
    await db.execute('PRAGMA user_version = 16');
    await db.close();
  });

  tearDown(() {
    if (dir.existsSync()) dir.deleteSync(recursive: true);
  });

  Future<Database> upgrade() async {
    final db = await databaseFactoryFfi.openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: 17,
        onUpgrade: (db, oldVersion, newVersion) =>
            DatabaseService.upgradeForTesting(db, oldVersion, newVersion),
      ),
    );
    addTearDown(db.close);
    return db;
  }

  test('a copy that is already correct is left exactly as it was', () async {
    final before = await databaseFactoryFfi.openDatabase(path);
    final namesBefore = await _names(before);
    final textBefore = await _fingerprint(before);
    await before.close();

    final db = await upgrade();
    final namesAfter = await _names(db);
    final textAfter = await _fingerprint(db);

    expect(namesAfter, namesBefore,
        reason: 'the migration must be a no-op on a correct copy');
    expect(textAfter, textBefore);
    expect(textAfter, 3911958812,
        reason: 'the ayah text must not move, so the fingerprint must not');
  });

  test('one stale row is rewritten and the rest of the file is untouched',
      () async {
    const stale = 'سُورَةُ ٱلْفَاتِحَةِ';
    final before = await databaseFactoryFfi.openDatabase(path);
    await before.update('surahs', {'name': stale},
        where: 'number = ?', whereArgs: [1]);
    final textBefore = await _fingerprint(before);
    await before.close();

    final db = await upgrade();
    final names = await _names(db);

    expect(names[1], allOfflineSurahs.first.name,
        reason: 'the stale name must be rewritten from the list the app shows');
    expect(names[1], isNot(stale));
    expect(await _fingerprint(db), textBefore,
        reason: 'rewriting a name must not touch a single ayah');
  });

  test('every name ends up equal to the list, whatever the copy held',
      () async {
    final before = await databaseFactoryFfi.openDatabase(path);
    await before.update('surahs', {'name': 'اسم قديم'},
        where: 'number = ?', whereArgs: [40]);
    await before.update('surahs', {'name': 'اسم قديم آخر'},
        where: 'number = ?', whereArgs: [114]);
    await before.close();

    final db = await upgrade();
    final names = await _names(db);

    expect(names.length, 114);
    for (final surah in allOfflineSurahs) {
      expect(names[surah.number], surah.name,
          reason: 'surah ${surah.number} must carry the list spelling');
    }
    expect(await _fingerprint(db), 3911958812);
  });

  test('running the migration twice changes nothing the second time',
      () async {
    final first = await upgrade();
    final namesFirst = await _names(first);
    await first.close();

    final second = await databaseFactoryFfi.openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: 17,
        onUpgrade: (db, oldVersion, newVersion) =>
            DatabaseService.upgradeForTesting(db, oldVersion, newVersion),
      ),
    );
    addTearDown(second.close);

    expect(await _names(second), namesFirst);
    expect(await _fingerprint(second), 3911958812);
  });
}
