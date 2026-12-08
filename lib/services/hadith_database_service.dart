import 'dart:convert';
import 'dart:io';
import 'dart:isolate';

import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../utils/text_helpers.dart';

/// Parse raw hadith JSON in a background isolate to keep the UI smooth.
/// Called via [HadithDatabaseService.parseHadithJson].
List<Map<String, dynamic>> _parseHadithJson(String jsonString) {
  final data = jsonDecode(jsonString) as Map<String, dynamic>;
  List<dynamic> raw = data['hadiths'] ?? [];
  if (raw.isEmpty && data['hadith'] != null) {
    raw = data['hadith'] as List<dynamic>;
  }
  return raw.cast<Map<String, dynamic>>();
}

/// Hadith-specific database operations.
/// Separated from [DatabaseService] to keep files focused and maintainable.
class HadithDatabaseService {
  final Database _db;

  HadithDatabaseService(this._db);

  /// Parse a raw hadith JSON string in a background isolate.
  /// Use this before calling [insertHadithBook] to keep the UI smooth.
  static Future<List<Map<String, dynamic>>> parseHadithJson(
    String jsonString,
  ) async {
    return Isolate.run(() => _parseHadithJson(jsonString));
  }

  Future<bool> isHadithBookDownloaded(String bookId, String lang) async {
    final dbBookId = '${lang}_$bookId';
    final bookRes = await _db.query(
      'hadith_books',
      where: 'book_id = ?',
      whereArgs: [dbBookId],
    );
    if (bookRes.isEmpty) return false;
    // Verify actual hadiths exist — prevents zombie entries
    final count = Sqflite.firstIntValue(await _db.rawQuery(
      'SELECT COUNT(*) FROM hadiths WHERE book_id = ?',
      [dbBookId],
    ));
    return (count ?? 0) > 0;
  }

  /// Copies one bundled book database into the app database.
  ///
  /// Each book ships as a finished SQLite file built by
  /// tools/generate_hadith_databases.py, so opening a book is a file copy plus
  /// one INSERT ... SELECT, not a decode of 25 MB of JSON into 26,363 maps on a
  /// heap that a low-memory phone caps at 128 MB.
  Future<void> seedPrebuiltBook(String bookId, String lang) async {
    final dbBookId = '${lang}_$bookId';
    final data = await rootBundle.load('assets/hadith_db/$dbBookId.db');
    final bytes = data.buffer.asUint8List(
      data.offsetInBytes,
      data.lengthInBytes,
    );
    final temp = File(p.join(p.dirname(_db.path), 'seed_$dbBookId.tmp.db'));
    await temp.writeAsBytes(bytes, flush: true);
    try {
      await mergePrebuiltBook(_db, temp.path, bookId, lang);
    } finally {
      if (await temp.exists()) {
        await temp.delete();
      }
    }
  }

  /// The old seeding path, kept as a fallback.
  ///
  /// Runs only when a book's prebuilt database is missing or its merge throws,
  /// so a book that fails to seed still opens with the text it would have had
  /// before rather than looking deleted. This is the memory-heavy path, which
  /// is why it is no longer the default: the JSON is decoded into a list of
  /// every hadith before any of it is written.
  Future<void> seedFromJsonBook(
    String bookId,
    String lang,
    String jsonString,
  ) =>
      mergeJsonBook(_db, jsonString, bookId, lang);

  /// Writes one book from its JSON into [db], in chunks.
  ///
  /// Split out from [seedFromJsonBook] so a test can run it against a throwaway
  /// database and check the fallback really seeds the book.
  static Future<void> mergeJsonBook(
    Database db,
    String jsonString,
    String bookId,
    String lang,
  ) async {
    final hadiths = await parseHadithJson(jsonString);
    final dbBookId = '${lang}_$bookId';
    await db.transaction((txn) async {
      await txn.insert(
        'hadith_books',
        {
          'book_id': dbBookId,
          'lang': lang,
          'downloaded_at': DateTime.now().millisecondsSinceEpoch,
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
      await txn.delete('hadiths', where: 'book_id = ?', whereArgs: [dbBookId]);
      const int chunkSize = 500;
      for (var start = 0; start < hadiths.length; start += chunkSize) {
        final int end = (start + chunkSize < hadiths.length)
            ? start + chunkSize
            : hadiths.length;
        final batch = txn.batch();
        for (var i = start; i < end; i++) {
          final h = hadiths[i];
          final text =
              h['text'] ?? h['hadithText'] ?? h['arabic'] ?? h['body'] ?? '';
          final number =
              h['hadithnumber'] ?? h['hadithNumber'] ?? h['number'] ?? 0;
          batch.insert('hadiths', {
            'book_id': dbBookId,
            'hadith_number': number,
            'arabic': lang == 'ara' ? text : '',
            'english': lang == 'eng' ? text : '',
            'grades': jsonEncode(h['grades'] ?? []),
          });
        }
        await batch.commit(noResult: true);
      }
      await txn
          .execute("INSERT INTO hadiths_fts(hadiths_fts) VALUES('rebuild')");
    });
  }

  /// Merges one prebuilt book database into [db].
  ///
  /// Split out from [seedPrebuiltBook] so a test can run exactly this SQL
  /// against a throwaway database and a small fixture book.
  static Future<void> mergePrebuiltBook(
    Database db,
    String sourcePath,
    String bookId,
    String lang,
  ) async {
    final dbBookId = '${lang}_$bookId';
    await db.execute('ATTACH DATABASE ? AS seed', [sourcePath]);
    try {
      await db.transaction((txn) async {
        await txn.insert(
          'hadith_books',
          {
            'book_id': dbBookId,
            'lang': lang,
            'downloaded_at': DateTime.now().millisecondsSinceEpoch,
          },
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
        await txn.delete('hadiths', where: 'book_id = ?', whereArgs: [dbBookId]);
        await txn.rawInsert(
          'INSERT INTO hadiths (book_id, hadith_number, arabic, english, grades) '
          'SELECT book_id, hadith_number, arabic, english, grades '
          'FROM seed.hadiths WHERE book_id = ?',
          [dbBookId],
        );
        // The index is external content over hadiths, so it is rebuilt after
        // the rows land rather than written row by row.
        await txn
            .execute("INSERT INTO hadiths_fts(hadiths_fts) VALUES('rebuild')");
      });
    } finally {
      await db.execute('DETACH DATABASE seed');
    }
  }

  Future<List<Map<String, dynamic>>> getHadiths(
    String bookId, String lang, int limit, int offset,
  ) async {
    final dbBookId = '${lang}_$bookId';
    return await _db.query('hadiths',
      where: 'book_id = ?', whereArgs: [dbBookId],
      orderBy: 'hadith_number ASC', limit: limit, offset: offset);
  }

  Future<int> getHadithCount(String bookId, String lang) async {
    final dbBookId = '${lang}_$bookId';
    final result = await _db.rawQuery(
      'SELECT COUNT(*) as cnt FROM hadiths WHERE book_id = ?', [dbBookId]);
    return Sqflite.firstIntValue(result) ?? 0;
  }

  Future<Map<String, dynamic>?> getHadithByNumber(
      String bookId, String lang, int hadithNumber) async {
    final dbBookId = '${lang}_$bookId';
    final results = await _db.query('hadiths',
      where: 'book_id = ? AND hadith_number = ?',
      whereArgs: [dbBookId, hadithNumber],
      limit: 1);
    return results.isNotEmpty ? results.first : null;
  }

  Future<List<Map<String, dynamic>>> searchAllHadiths(
    String lang, String query, int limit,
    {List<String>? excludeBookIds}) async {
    final cleanQuery = stripTashkeel(query)
        .replaceAll('"', '')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim()
        .toLowerCase();
    final langPrefix = '${lang}_%';
    final intQuery = int.tryParse(query.trim());
    if (cleanQuery.isEmpty && intQuery == null) return [];

    // FTS5 MATCH for instant cross-book search
    try {
      if (intQuery != null) {
        if (cleanQuery.isEmpty || cleanQuery == intQuery.toString()) {
          return await _db.query(
            'hadiths',
            where: 'book_id LIKE ? AND hadith_number = ?',
            whereArgs: [langPrefix, intQuery],
            limit: limit,
          );
        }
        return await _db.rawQuery(
          'SELECT h.*, '
          'snippet(hadiths_fts, 0, \'<mark>\', \'</mark>\', \'...\', 15) as snippet_arabic, '
          'snippet(hadiths_fts, 1, \'<mark>\', \'</mark>\', \'...\', 15) as snippet_english '
          'FROM hadiths h '
          'LEFT JOIN hadiths_fts f ON h.id = f.rowid '
          'WHERE h.book_id LIKE ? AND (h.hadith_number = ? OR hadiths_fts MATCH ?) '
          'LIMIT ?',
          [langPrefix, intQuery, '"$cleanQuery"', limit],
        );
      }
      return await _db.rawQuery(
        'SELECT h.*, '
        'snippet(hadiths_fts, 0, \'<mark>\', \'</mark>\', \'...\', 15) as snippet_arabic, '
        'snippet(hadiths_fts, 1, \'<mark>\', \'</mark>\', \'...\', 15) as snippet_english '
        'FROM hadiths h '
        'INNER JOIN hadiths_fts f ON h.id = f.rowid '
        'WHERE h.book_id LIKE ? AND hadiths_fts MATCH ? '
        'ORDER BY rank LIMIT ?',
        [langPrefix, '"$cleanQuery"', limit],
      );
    } catch (_) {
      // Fallback: LIKE
      final p = '%$cleanQuery%';
      if (intQuery != null) {
        return await _db.query('hadiths',
          where: 'book_id LIKE ? AND (hadith_number = ? OR arabic LIKE ? OR english LIKE ?)',
          whereArgs: [langPrefix, intQuery, p, p],
          orderBy: 'hadith_number ASC', limit: limit);
      }
      return await _db.query('hadiths',
        where: 'book_id LIKE ? AND (arabic LIKE ? OR english LIKE ?)',
        whereArgs: [langPrefix, p, p],
        orderBy: 'hadith_number ASC', limit: limit);
    }
  }
}
