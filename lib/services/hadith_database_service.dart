import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../utils/text_helpers.dart';

/// Raised when a book could not be opened from its prebuilt database.
///
/// The screen shows this as its error with a Retry button, so it is never
/// swallowed into an empty book.
class HadithSeedFailure implements Exception {
  final String bookId;
  final int attempts;
  final Object? cause;

  const HadithSeedFailure(this.bookId, this.attempts, this.cause);

  @override
  String toString() =>
      'HadithSeedFailure($bookId after $attempts attempt(s)): $cause';
}

/// Hadith-specific database operations.
/// Separated from [DatabaseService] to keep files focused and maintainable.
class HadithDatabaseService {
  final Database _db;

  HadithDatabaseService(this._db);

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
  ///
  /// Throws [HadithSeedFailure] when the merge fails twice. There is no JSON
  /// fallback: a fallback opens the book with a quiet degrade instead of
  /// telling the reader it failed.
  Future<void> seedPrebuiltBook(String bookId, String lang) async {
    final dbBookId = '${lang}_$bookId';
    final data = await rootBundle.load('assets/hadith_db/$dbBookId.db');
    final bytes = data.buffer.asUint8List(
      data.offsetInBytes,
      data.lengthInBytes,
    );
    await seedFromPrebuiltBytes(_db, bytes, bookId, lang);
  }

  /// Merges prebuilt bytes into [db], retrying once before giving up.
  ///
  /// Split out from [seedPrebuiltBook] so a test can hand it a corrupt file and
  /// check the retry and the failure without a bundle.
  static Future<void> seedFromPrebuiltBytes(
    Database db,
    Uint8List bytes,
    String bookId,
    String lang, {
    int attempts = 2,
  }) async {
    final dbBookId = '${lang}_$bookId';
    Object? lastError;
    for (var attempt = 1; attempt <= attempts; attempt++) {
      final temp = File(p.join(p.dirname(db.path), 'seed_$dbBookId.tmp.db'));
      try {
        await temp.writeAsBytes(bytes, flush: true);
        await mergePrebuiltBook(db, temp.path, bookId, lang);
        return;
      } catch (e) {
        lastError = e;
      } finally {
        if (await temp.exists()) {
          await temp.delete();
        }
      }
    }
    throw HadithSeedFailure(dbBookId, attempts, lastError);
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
        // Verify against the source before writing: a prebuilt file that does
        // not hold this book must fail here rather than open an empty book.
        final expected = Sqflite.firstIntValue(await txn.rawQuery(
          'SELECT COUNT(*) FROM seed.hadiths WHERE book_id = ?',
          [dbBookId],
        )) ?? 0;
        if (expected == 0) {
          throw StateError('the prebuilt file has no hadiths for $dbBookId');
        }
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
        // Verify after the merge too: a partial copy is a book with hadiths
        // missing, which reads as data loss to the person reading it.
        final landed = Sqflite.firstIntValue(await txn.rawQuery(
          'SELECT COUNT(*) FROM hadiths WHERE book_id = ?',
          [dbBookId],
        )) ?? 0;
        if (landed != expected) {
          throw StateError(
              'merged $landed of $expected hadiths for $dbBookId');
        }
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
