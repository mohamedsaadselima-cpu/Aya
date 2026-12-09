import 'dart:io';

import 'package:aya_app/services/database_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// Version 18 drops the translation column from `custom_dhikrs`. The dhikr a
/// reader wrote himself is not his translation: his text, his target and his
/// count have to come across the migration exactly as they were.
void main() {
  setUpAll(sqfliteFfiInit);

  late Directory dir;
  late String path;

  setUp(() {
    dir = Directory.systemTemp.createTempSync('custom_dhikr_migration');
    path = p.join(dir.path, 'aya_app.db');
    File('assets/db/aya_seed.db').copySync(path);
  });

  tearDown(() {
    if (dir.existsSync()) dir.deleteSync(recursive: true);
  });

  Future<Database> seedAt(int version) async {
    final db = await databaseFactoryFfi.openDatabase(path);
    await db.execute('PRAGMA user_version = $version');
    return db;
  }

  Future<Database> upgrade() async {
    final db = await databaseFactoryFfi.openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: 18,
        onUpgrade: (db, oldVersion, newVersion) =>
            DatabaseService.upgradeForTesting(db, oldVersion, newVersion),
      ),
    );
    addTearDown(db.close);
    return db;
  }

  Future<void> insertRow(Database db) async {
    await db.insert('custom_dhikrs', {
      'id': 'k1',
      'name': 'سبحان الله وبحمده',
      'arabic': 'سُبْحَانَ اللهِ وَبِحَمْدِهِ، سُبْحَانَ اللهِ العَظِيم',
      'translation': 'Glory and praise be to Allah',
      'target': 100,
      'current_count': 42,
      'created_at': 1700000000000,
    });
  }

  test('a dhikr written before the migration keeps its text, target and count',
      () async {
    final before = await seedAt(17);
    await insertRow(before);
    await before.close();

    final db = await upgrade();
    final rows = await db.query('custom_dhikrs');

    expect(rows, hasLength(1), reason: 'the row must survive the rebuild');
    final row = rows.single;
    expect(row['id'], 'k1');
    expect(row['name'], 'سبحان الله وبحمده');
    expect(row['arabic'], 'سُبْحَانَ اللهِ وَبِحَمْدِهِ، سُبْحَانَ اللهِ العَظِيم');
    expect(row['target'], 100);
    expect(row['current_count'], 42);
    expect(row.containsKey('translation'), isFalse,
        reason: 'the column is gone, not just unused');
  });

  test('the shipped seed, still at its old version, upgrades the same way',
      () async {
    final before = await databaseFactoryFfi.openDatabase(path);
    final seededVersion = (await before.rawQuery('PRAGMA user_version'))
        .first
        .values
        .first as int;
    expect(seededVersion, lessThan(18),
        reason: 'this test is only worth anything if the seed is older');
    await insertRow(before);
    await before.close();

    final db = await upgrade();
    final rows = await db.query('custom_dhikrs');
    expect(rows, hasLength(1));
    expect(rows.single['arabic'],
        'سُبْحَانَ اللهِ وَبِحَمْدِهِ، سُبْحَانَ اللهِ العَظِيم');
    expect(rows.single['current_count'], 42);
    expect(rows.single.containsKey('translation'), isFalse);
  });

  test('the rebuilt table still takes new rows and updates', () async {
    final before = await seedAt(17);
    await insertRow(before);
    await before.close();

    final db = await upgrade();
    await db.insert('custom_dhikrs', {
      'id': 'k2',
      'name': 'الحمد لله',
      'arabic': 'الحمد لله',
      'target': 33,
      'current_count': 0,
      'created_at': 1700000000001,
    });
    await db.update('custom_dhikrs', {'current_count': 5},
        where: 'id = ?', whereArgs: ['k1']);

    final rows = await db.query('custom_dhikrs', orderBy: 'id');
    expect(rows.map((r) => r['id']), ['k1', 'k2']);
    expect(rows.first['current_count'], 5);
  });
}
