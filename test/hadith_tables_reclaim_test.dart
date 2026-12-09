import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:aya_app/services/database_service.dart';

/// The hadith tables left the schema, but an install that upgraded still
/// carries them. This proves the reclaim path drops them, gives the bytes back
/// to the file, and leaves everything else alone.
void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  test('the hadith tables are dropped and the file really shrinks', () async {
    final dir = await Directory.systemTemp.createTemp('aya_reclaim');
    final path = p.join(dir.path, 'aya_app.db');

    var db = await databaseFactory.openDatabase(path);
    await db.execute('CREATE TABLE surahs (number INTEGER PRIMARY KEY, name TEXT)');
    await db.insert('surahs', {'number': 1, 'name': 'الفاتحة'});
    await db.execute('CREATE TABLE hadith_books (book_id TEXT PRIMARY KEY)');
    await db.execute(
      'CREATE TABLE hadiths (id INTEGER PRIMARY KEY, book_id TEXT, text TEXT)',
    );
    await db.execute(
      'CREATE TABLE hadith_translations (id INTEGER PRIMARY KEY, text TEXT)',
    );
    await db.execute(
      'CREATE VIRTUAL TABLE hadiths_fts USING fts5(search_arabic, search_english)',
    );
    final batch = db.batch();
    for (var i = 0; i < 4000; i++) {
      batch.insert('hadiths', {
        'book_id': 'ara_bukhari',
        'text': 'x' * 400,
      });
      batch.insert('hadiths_fts', {
        'search_arabic': 'x' * 400,
        'search_english': 'y' * 400,
      });
    }
    await batch.commit(noResult: true);
    await db.close();

    final before = File(path).lengthSync();
    expect(before, greaterThan(200000),
        reason: 'the fixture has to be big enough for the drop to show');

    db = await databaseFactory.openDatabase(path);
    final freed = await DatabaseService.reclaimHadithTableSpaceIn(db);

    final left = await db.rawQuery(
      "SELECT name FROM sqlite_master WHERE type='table' AND name LIKE 'hadith%'",
    );
    expect(left, isEmpty, reason: 'every hadith table is gone');
    final fts = await db.rawQuery(
      "SELECT name FROM sqlite_master WHERE name LIKE 'hadiths_fts%'",
    );
    expect(fts, isEmpty, reason: 'the full-text index and its shadows are gone');

    final surahs = await db.query('surahs');
    expect(surahs.length, 1, reason: 'nothing else is touched');

    expect(freed, greaterThan(0), reason: 'a real number, not a nominal one');
    expect(File(path).lengthSync(), lessThan(before));

    await db.close();
    await dir.delete(recursive: true);
  });

  test('a database with no hadith tables frees nothing and does not fail',
      () async {
    final dir = await Directory.systemTemp.createTemp('aya_reclaim_empty');
    final path = p.join(dir.path, 'aya_app.db');
    final db = await databaseFactory.openDatabase(path);
    await db.execute('CREATE TABLE surahs (number INTEGER PRIMARY KEY)');

    expect(await DatabaseService.reclaimHadithTableSpaceIn(db), 0);
    expect((await db.query('surahs')).length, 0);

    await db.close();
    await dir.delete(recursive: true);
  });
}
