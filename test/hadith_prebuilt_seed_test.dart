import 'dart:convert';
import 'dart:io';

import 'package:aya_app/services/hadith_database_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// Hadith books ship as finished databases now, built by
/// tools/generate_hadith_databases.py, and opening a book merges one into the
/// app database with ATTACH plus INSERT ... SELECT. These tests run that same
/// SQL against a throwaway pair of databases, so a change that drops a row,
/// loses the text or leaves the search index empty fails here.
const _appSchema = [
  '''
  CREATE TABLE hadith_books (
    book_id TEXT PRIMARY KEY,
    lang TEXT NOT NULL,
    downloaded_at INTEGER NOT NULL
  )
  ''',
  '''
  CREATE TABLE hadiths (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    book_id TEXT NOT NULL,
    hadith_number INTEGER,
    arabic TEXT NOT NULL,
    english TEXT NOT NULL,
    grades TEXT NOT NULL,
    FOREIGN KEY(book_id) REFERENCES hadith_books(book_id)
  )
  ''',
  'CREATE INDEX idx_hadiths_book ON hadiths(book_id)',
  '''
  CREATE VIRTUAL TABLE hadiths_fts USING fts5(
    arabic, english,
    content='hadiths', content_rowid='id',
    tokenize='unicode61 remove_diacritics 2'
  )
  ''',
];

const _prebuiltSchema = [
  '''
  CREATE TABLE hadith_books (
    book_id TEXT PRIMARY KEY,
    lang TEXT NOT NULL,
    downloaded_at INTEGER NOT NULL
  )
  ''',
  '''
  CREATE TABLE hadiths (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    book_id TEXT NOT NULL,
    hadith_number INTEGER,
    arabic TEXT NOT NULL,
    english TEXT NOT NULL,
    grades TEXT NOT NULL
  )
  ''',
  '''
  CREATE VIRTUAL TABLE hadiths_fts USING fts5(
    arabic, english,
    content='hadiths', content_rowid='id',
    tokenize='unicode61 remove_diacritics 2'
  )
  ''',
];

const _book = 'ara_test';
const _hadiths = [
  (1, 'إنما الأعمال بالنيات', 'Actions are but by intention'),
  (2, 'الدين النصيحة', 'Religion is sincere advice'),
  (3, 'من غشنا فليس منا', 'Whoever cheats us is not one of us'),
];

Future<String> _writePrebuiltBook(Directory dir) async {
  final path = p.join(dir.path, '$_book.db');
  final db = await databaseFactoryFfi.openDatabase(path);
  for (final statement in _prebuiltSchema) {
    await db.execute(statement);
  }
  await db.insert('hadith_books', {
    'book_id': _book,
    'lang': 'ara',
    'downloaded_at': 0,
  });
  for (final (number, arabic, english) in _hadiths) {
    await db.insert('hadiths', {
      'book_id': _book,
      'hadith_number': number,
      'arabic': arabic,
      'english': english,
      'grades': '[]',
    });
  }
  await db.execute(
      "INSERT INTO hadiths_fts(hadiths_fts) VALUES('rebuild')");
  await db.close();
  return path;
}

void main() {
  setUpAll(sqfliteFfiInit);

  late Directory dir;
  late Database app;
  late String source;

  setUp(() async {
    dir = Directory.systemTemp.createTempSync('hadith_seed');
    source = await _writePrebuiltBook(dir);
    app = await databaseFactoryFfi.openDatabase(p.join(dir.path, 'app.db'));
    for (final statement in _appSchema) {
      await app.execute(statement);
    }
  });

  tearDown(() async {
    await app.close();
    if (dir.existsSync()) dir.deleteSync(recursive: true);
  });

  test('the merge keeps every hadith and its text', () async {
    await HadithDatabaseService.mergePrebuiltBook(app, source, 'test', 'ara');

    final rows = await app.query('hadiths',
        where: 'book_id = ?', whereArgs: [_book], orderBy: 'hadith_number');
    expect(rows.length, _hadiths.length);
    for (var i = 0; i < _hadiths.length; i++) {
      expect(rows[i]['hadith_number'], _hadiths[i].$1);
      expect(rows[i]['arabic'], _hadiths[i].$2);
      expect(rows[i]['english'], _hadiths[i].$3);
    }
  });

  test('the search index finds the merged text', () async {
    await HadithDatabaseService.mergePrebuiltBook(app, source, 'test', 'ara');

    final hits = await app.rawQuery(
      'SELECT h.hadith_number FROM hadiths h '
      'JOIN hadiths_fts f ON h.id = f.rowid '
      'WHERE hadiths_fts MATCH ? ORDER BY h.hadith_number',
      ['النصيحة'],
    );
    expect(hits.map((r) => r['hadith_number']).toList(), [2]);
  });

  test('merging the same book twice replaces rather than duplicates', () async {
    await HadithDatabaseService.mergePrebuiltBook(app, source, 'test', 'ara');
    await HadithDatabaseService.mergePrebuiltBook(app, source, 'test', 'ara');

    final count = Sqflite.firstIntValue(await app.rawQuery(
        'SELECT COUNT(*) FROM hadiths WHERE book_id = ?', [_book]));
    expect(count, _hadiths.length);

    final indexed = Sqflite.firstIntValue(
        await app.rawQuery('SELECT COUNT(*) FROM hadiths_fts'));
    expect(indexed, _hadiths.length,
        reason: 'the index should hold one row per hadith, not one per merge');
  });

  test('a broken prebuilt file falls back to the JSON and still seeds the book',
      () async {
    final broken = p.join(dir.path, 'broken.db');
    File(broken).writeAsStringSync('this is not a database');

    await expectLater(
      HadithDatabaseService.mergePrebuiltBook(app, broken, 'test', 'ara'),
      throwsA(anything),
      reason: 'a corrupt prebuilt file must fail loudly enough to reach the '
          'fallback, not seed a half book',
    );
    final afterFailure = Sqflite.firstIntValue(await app.rawQuery(
        'SELECT COUNT(*) FROM hadiths WHERE book_id = ?', [_book]));
    expect(afterFailure, 0, reason: 'the failed merge must roll back');

    // The fallback the book screen runs in that case: the bundled JSON.
    final json = jsonEncode({
      'hadiths': [
        for (final (number, arabic, english) in _hadiths)
          {'hadithnumber': number, 'text': arabic, 'english': english},
      ],
    });
    await HadithDatabaseService.mergeJsonBook(app, json, 'test', 'ara');

    final rows = await app.query('hadiths',
        where: 'book_id = ?', whereArgs: [_book], orderBy: 'hadith_number');
    expect(rows.length, _hadiths.length);
    expect(rows.first['arabic'], _hadiths.first.$2);

    final hits = await app.rawQuery(
      'SELECT h.hadith_number FROM hadiths h '
      'JOIN hadiths_fts f ON h.id = f.rowid '
      'WHERE hadiths_fts MATCH ? ORDER BY h.hadith_number',
      ['النصيحة'],
    );
    expect(hits.map((r) => r['hadith_number']).toList(), [2],
        reason: 'the fallback must leave a working search index too');
  });
}
