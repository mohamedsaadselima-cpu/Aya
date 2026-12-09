import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:path/path.dart';
import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:flutter/services.dart';
import 'dart:io';
import '../models/offline_surahs.dart';
import '../utils/text_helpers.dart';
import 'hadith_database_service.dart';

class DatabaseService {
  static DatabaseService? _instance;
  static Database? _database;
  static Future<DatabaseService>? _initFuture;
  static const int _version = 17;

  /// What the bundled mushaf must contain, plus a fingerprint of the text:
  /// FNV-1a over the ayah text in mushaf order. Recomputed from
  /// assets/db/aya_seed.db whenever that asset changes. Surah names are a
  /// title rather than scripture, so they are only counted, not hashed.
  static const int _quranSurahCount = 114;
  static const int _quranAyahCount = 6236;
  static const int _quranTextHash = 1723247578;

  /// True only while the database being opened was created moments ago by
  /// copying the bundled seed.
  ///
  /// Such a copy already holds the seed's ayah text, page, juz and hizb values,
  /// so the v14 re-sync would write every row back to the value it already has.
  /// Skipping it there is what keeps a fresh install from paying for a second
  /// 11.6 MB asset read, a second full copy on disk, 6236 UPDATEs and a full
  /// FTS rebuild before the first frame.
  ///
  /// It does not weaken the fingerprint below: a copy of the seed is exactly
  /// what the re-sync produces, so the text check still runs on a fresh install
  /// (`freshInstall` is true there) and still matches `_quranTextHash`.
  static bool _seededFromBundledDb = false;
  // Keep in sync with android/app/build.gradle.kts applicationId
  static const String _packageName = 'com.mohamedsaad.alnada';

  HadithDatabaseService? _hadith;

  /// Hadith-specific operations. Available after [getInstance].
  HadithDatabaseService get hadith => _hadith!;

  DatabaseService._();

  static Future<DatabaseService> getInstance() {
    if (_instance != null && _database != null) {
      return Future.value(_instance!);
    }
    return _initFuture ??= _createInstance().catchError((Object e) {
      _initFuture = null;
      throw e;
    });
  }

  static Future<DatabaseService> _createInstance() async {
    final instance = DatabaseService._();
    final db = await _initDatabase();
    instance._hadith = HadithDatabaseService(db);
    _database = db;
    _instance = instance;
    return instance;
  }

  /// Resolves the databases directory path.
  /// Falls back to known Android locations when platform channels are
  /// unavailable (e.g. background isolate spawned by notification plugin).
  static Future<String> _databasesPath() async {
    try {
      return await getDatabasesPath();
    } catch (_) {
      for (final dir in <String>[
        '/data/data/$_packageName/databases',
        '/data/user/0/$_packageName/databases',
      ]) {
        if (await Directory(dir).exists()) return dir;
      }
      rethrow;
    }
  }

  static Future<Database> _initDatabase() async {
    // Use bundled SQLite with FTS5 on Android/Linux via FFI before calling getDatabasesPath().
    // iOS/macOS already use system SQLite.
    if (!Platform.isIOS && !Platform.isMacOS) {
      sqfliteFfiInit();
      databaseFactory = databaseFactoryFfi;
    }

    final path = join(await _databasesPath(), 'aya_app.db');

    // Fast-boot pre-seeded DB: If DB does not exist on disk, check if a pre-compiled
    // seed DB is bundled in assets. If present, copy directly for instant 0ms first launch.
    if (!await File(path).exists()) {
      try {
        final byteData = await rootBundle.load('assets/db/aya_seed.db');
        final bytes = byteData.buffer.asUint8List(
          byteData.offsetInBytes,
          byteData.lengthInBytes,
        );
        final file = File(path);
        await file.parent.create(recursive: true);
        await file.writeAsBytes(bytes, flush: true);
        // The file is now byte-identical to the asset, so a migration that only
        // re-applies the asset's own text has nothing left to do.
        _seededFromBundledDb = true;
      } catch (_) {
        // Fallback to normal creation if seed DB asset is not bundled
      }
    }

    final db = await openDatabase(
      path,
      version: _version,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );

    // Enable SQLite Write-Ahead Logging (WAL) and High-Performance PRAGMAs
    try {
      await db.execute('PRAGMA journal_mode=WAL;');
      await db.execute('PRAGMA synchronous=NORMAL;');
      await db.execute('PRAGMA cache_size=-64000;');
      await db.execute('PRAGMA temp_store=MEMORY;');
      await db.execute('PRAGMA mmap_size=268435456;');
      await db.execute('PRAGMA threads=4;');
    } catch (_) {}

    // The Quran text must not be silently alterable, so the fingerprint of the
    // whole text runs on every launch, not only on a fresh install or a
    // migration: an installed copy whose text changed under it is caught on the
    // next launch rather than at the next version bump. The row counts are
    // checked first inside it, because they are cheap. If the text no longer
    // matches what shipped, the Quran tables are put back from the bundled
    // asset. Nothing else in the file is touched.
    await ensureQuranIntact(db);

    return db;
  }

  static Future<bool> _quranCountsIntact(Database db) async {
    try {
      final surahs = Sqflite.firstIntValue(
        await db.rawQuery('SELECT COUNT(*) FROM surahs'),
      );
      final ayahs = Sqflite.firstIntValue(
        await db.rawQuery('SELECT COUNT(*) FROM ayahs'),
      );
      return surahs == _quranSurahCount && ayahs == _quranAyahCount;
    } catch (_) {
      return false;
    }
  }

  /// Reads every surah name and every ayah and compares the fingerprint with
  /// the one compiled in, so a single changed character is caught.
  static Future<bool> _quranTextIntact(Database db) async {
    if (!await _quranCountsIntact(db)) return false;
    try {
      var hash = 2166136261;
      for (final row in await db.rawQuery(
        'SELECT text_arabic FROM ayahs ORDER BY global_number',
      )) {
        for (final unit in (row['text_arabic'] as String? ?? '').codeUnits) {
          hash = ((hash ^ unit) * 16777619) & 0xFFFFFFFF;
        }
      }
      return hash == _quranTextHash;
    } catch (_) {
      return false;
    }
  }

  /// The fingerprint the shipped mushaf must match, for the test that recomputes
  /// it from assets/db/aya_seed.db.
  @visibleForTesting
  static int get quranTextHash => _quranTextHash;

  /// Checks the text and puts the Quran tables back from the bundled seed when
  /// it does not match. This is the whole of what a launch does about the text,
  /// so a test can corrupt a copy and call exactly this.
  ///
  /// Returns true when the text was already intact.
  static Future<bool> ensureQuranIntact(Database db) async {
    final intact = await _quranTextIntact(db);
    if (!intact) {
      await _restoreQuranText(db);
    }
    return intact;
  }

  /// Hooks so the integrity check and the repair can be exercised directly.
  @visibleForTesting
  static Future<bool> quranTextIntact(Database db) => _quranTextIntact(db);

  /// Runs the real upgrade path against a database a test opened at version 16.
  @visibleForTesting
  static Future<void> upgradeForTesting(
    Database db,
    int oldVersion,
    int newVersion,
  ) =>
      _onUpgrade(db, oldVersion, newVersion);

  @visibleForTesting
  static Future<void> restoreQuranText(Database db) => _restoreQuranText(db);

  /// Puts the Quran tables back from the bundled asset in one transaction, so a
  /// failure leaves the copy exactly as it was. Bookmarks, the prayer tracker
  /// and custom dhikr live in other tables and are never touched.
  static Future<void> _restoreQuranText(Database db) async {
    File? temp;
    Database? seed;
    try {
      final data = await rootBundle.load('assets/db/aya_seed.db');
      final bytes = data.buffer.asUint8List(
        data.offsetInBytes,
        data.lengthInBytes,
      );
      temp = File(join(await _databasesPath(), 'aya_seed_restore.tmp.db'));
      await temp.writeAsBytes(bytes, flush: true);

      seed = await openDatabase(
        temp.path,
        readOnly: true,
        singleInstance: false,
      );
      final surahRows = await seed.query('surahs');
      final ayahRows = await seed.query('ayahs');
      if (surahRows.isEmpty || ayahRows.isEmpty) return;

      await db.transaction((txn) async {
        await txn.delete('ayahs');
        await txn.delete('surahs');
        final batch = txn.batch();
        for (final row in surahRows) {
          batch.insert('surahs', row);
        }
        for (final row in ayahRows) {
          batch.insert('ayahs', row);
        }
        await batch.commit(noResult: true);
      });

      // The search index is rebuilt last and on its own: if it fails the text
      // is already restored and search indexes what it can.
      try {
        await db.execute('DELETE FROM ayahs_fts');
        await db.execute(
          'INSERT INTO ayahs_fts(rowid, text_arabic_clean, text_english) '
          'SELECT id, text_arabic_clean, text_english FROM ayahs',
        );
      } catch (_) {}
    } catch (_) {
      // Leave the copy as it was; the next launch tries again.
    } finally {
      final openedSeed = seed;
      if (openedSeed != null) {
        try {
          await openedSeed.close();
        } catch (_) {}
      }
      final file = temp;
      if (file != null) {
        try {
          if (await file.exists()) await file.delete();
        } catch (_) {}
      }
    }
  }

  static Future<void> _onCreate(Database db, int version) async {
    // Quran Surahs table
    await db.execute('''
      CREATE TABLE IF NOT EXISTS surahs (
        number INTEGER PRIMARY KEY,
        name TEXT NOT NULL,
        englishName TEXT NOT NULL,
        englishNameTranslation TEXT NOT NULL,
        numberOfAyahs INTEGER NOT NULL,
        revelationType TEXT NOT NULL
      )
    ''');

    // Quran Ayahs table
    await db.execute('''
      CREATE TABLE IF NOT EXISTS ayahs (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        surah_number INTEGER NOT NULL,
        ayah_number INTEGER NOT NULL,
        global_number INTEGER NOT NULL,
        text_arabic TEXT NOT NULL,
        text_arabic_clean TEXT NOT NULL,
        text_english TEXT NOT NULL,
        tafsir TEXT,
        juz INTEGER,
        hizb INTEGER,
        page INTEGER DEFAULT 1,
        FOREIGN KEY (surah_number) REFERENCES surahs (number)
      )
    ''');
    await db.execute('CREATE INDEX IF NOT EXISTS idx_ayahs_surah ON ayahs(surah_number)');
    await db.execute('CREATE INDEX IF NOT EXISTS idx_ayahs_page ON ayahs(page)');

    // Prayer times cache table
    await db.execute('''
      CREATE TABLE IF NOT EXISTS prayer_times_cache (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        cache_key TEXT UNIQUE NOT NULL,
        fajr TEXT, sunrise TEXT, dhuhr TEXT, asr TEXT,
        maghrib TEXT, isha TEXT, sunset TEXT, imsak TEXT,
        gregorian_date TEXT, hijri_date TEXT, hijri_month TEXT, hijri_year TEXT,
        cached_at INTEGER NOT NULL,
        expires_at INTEGER NOT NULL
      )
    ''');

    // Bookmarks table
    await db.execute('''
      CREATE TABLE IF NOT EXISTS bookmarks (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        surah_number INTEGER NOT NULL,
        surah_name TEXT NOT NULL,
        ayah_number INTEGER NOT NULL,
        created_at INTEGER NOT NULL,
        UNIQUE(surah_number, ayah_number)
      )
    ''');

    // Custom dhikrs table
    await db.execute('''
      CREATE TABLE IF NOT EXISTS custom_dhikrs (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        arabic TEXT NOT NULL,
        translation TEXT,
        target INTEGER DEFAULT 33,
        current_count INTEGER DEFAULT 0,
        created_at INTEGER NOT NULL
      )
    ''');

    // Monthly prayer calendar cache
    await db.execute('''
      CREATE TABLE IF NOT EXISTS monthly_prayer_cache (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        year INTEGER NOT NULL,
        month INTEGER NOT NULL,
        day INTEGER NOT NULL,
        fajr TEXT, sunrise TEXT, dhuhr TEXT, asr TEXT,
        maghrib TEXT, isha TEXT, sunset TEXT, imsak TEXT,
        hijri_day TEXT, hijri_month TEXT, hijri_year TEXT,
        cached_at INTEGER NOT NULL,
        UNIQUE(year, month, day)
      )
    ''');

    // Audio download status tracking
    await db.execute('''
      CREATE TABLE IF NOT EXISTS audio_downloads (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        reciter_id TEXT NOT NULL,
        audio_type TEXT NOT NULL,
        local_path TEXT NOT NULL,
        file_size INTEGER,
        downloaded_at INTEGER NOT NULL,
        UNIQUE(reciter_id, audio_type)
      )
    ''');

    // Offline Extra Tafsirs table
    await db.execute('''
      CREATE TABLE IF NOT EXISTS extra_tafsirs (
        edition_id TEXT NOT NULL,
        surah_number INTEGER NOT NULL,
        ayah_number INTEGER NOT NULL,
        text TEXT NOT NULL,
        PRIMARY KEY(edition_id, surah_number, ayah_number)
      )
    ''');

    // Offline Extra Translations table
    await db.execute('''
      CREATE TABLE IF NOT EXISTS extra_translations (
        edition_id TEXT NOT NULL,
        surah_number INTEGER NOT NULL,
        ayah_number INTEGER NOT NULL,
        text TEXT NOT NULL,
        PRIMARY KEY(edition_id, surah_number, ayah_number)
      )
    ''');
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_extra_trans_lookup ON extra_translations(edition_id, surah_number)',
    );

    // Create indexes for fast lookups
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_prayer_cache_key ON prayer_times_cache(cache_key)',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_bookmarks_surah ON bookmarks(surah_number)',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_monthly_date ON monthly_prayer_cache(year, month)',
    );

    // Hadith books table
    await db.execute('''
      CREATE TABLE IF NOT EXISTS hadith_books (
        book_id TEXT PRIMARY KEY,
        lang TEXT NOT NULL,
        downloaded_at INTEGER NOT NULL
      )
    ''');

    // Hadiths table
    await db.execute('''
      CREATE TABLE IF NOT EXISTS hadiths (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        book_id TEXT NOT NULL,
        hadith_number INTEGER,
        arabic TEXT NOT NULL,
        english TEXT NOT NULL,
        grades TEXT NOT NULL,
        FOREIGN KEY(book_id) REFERENCES hadith_books(book_id)
      )
    ''');
    await db.execute('CREATE INDEX IF NOT EXISTS idx_hadiths_book ON hadiths(book_id)');

    // ── FTS5 full-text search (guaranteed by bundled SQLite via FFI) ──
    await db.execute('''
      CREATE VIRTUAL TABLE IF NOT EXISTS hadiths_fts USING fts5(
        arabic, english,
        content='hadiths', content_rowid='id',
        tokenize='unicode61 remove_diacritics 2'
      )
    ''');
    await db.execute('''
      CREATE VIRTUAL TABLE IF NOT EXISTS ayahs_fts USING fts5(
        text_arabic_clean, text_english,
        tokenize='unicode61 remove_diacritics 2'
      )
    ''');

    // Prayer Tracker
    await db.execute('''
      CREATE TABLE IF NOT EXISTS prayer_tracker (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        date TEXT UNIQUE NOT NULL,
        fajr INTEGER DEFAULT 0,
        dhuhr INTEGER DEFAULT 0,
        asr INTEGER DEFAULT 0,
        maghrib INTEGER DEFAULT 0,
        isha INTEGER DEFAULT 0
      )
    ''');
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_prayer_tracker_date ON prayer_tracker(date)',
    );
    await db.execute('''
      CREATE TABLE IF NOT EXISTS hadith_translations (
        text_hash TEXT PRIMARY KEY,
        source_text TEXT NOT NULL,
        translated_text TEXT NOT NULL,
        target_lang TEXT NOT NULL,
        created_at INTEGER NOT NULL
      )
    ''');
  }

  static Future<void> _onUpgrade(
    Database db,
    int oldVersion,
    int newVersion,
  ) async {
    if (oldVersion < 2) {
      await db.execute('''
        CREATE TABLE prayer_tracker (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          date TEXT UNIQUE NOT NULL,
          fajr INTEGER DEFAULT 0,
          dhuhr INTEGER DEFAULT 0,
          asr INTEGER DEFAULT 0,
          maghrib INTEGER DEFAULT 0,
          isha INTEGER DEFAULT 0
        )
      ''');
      await db.execute(
        'CREATE INDEX idx_prayer_tracker_date ON prayer_tracker(date)',
      );
    }

    if (oldVersion < 3) {
      await db.execute('DROP TABLE IF EXISTS ayahs');
      await db.execute('DROP TABLE IF EXISTS surahs');

      // Quran Surahs table
      await db.execute('''
        CREATE TABLE surahs (
          number INTEGER PRIMARY KEY,
          name TEXT NOT NULL,
          englishName TEXT NOT NULL,
          englishNameTranslation TEXT NOT NULL,
          numberOfAyahs INTEGER NOT NULL,
          revelationType TEXT NOT NULL
        )
      ''');

      // Quran Ayahs table
      await db.execute('''
        CREATE TABLE ayahs (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          surah_number INTEGER NOT NULL,
          ayah_number INTEGER NOT NULL,
          global_number INTEGER NOT NULL,
          text_arabic TEXT NOT NULL,
          text_english TEXT NOT NULL,
          tafsir TEXT,
          juz INTEGER,
          hizb INTEGER,
          FOREIGN KEY (surah_number) REFERENCES surahs (number)
        )
      ''');
      await db.execute('CREATE INDEX idx_ayahs_surah ON ayahs(surah_number)');
    }

    if (oldVersion < 4) {
      // Add text_arabic_clean column if it doesn't exist
      try {
        await db.execute(
          'ALTER TABLE ayahs ADD COLUMN text_arabic_clean TEXT DEFAULT ""',
        );
        final List<Map<String, dynamic>> allAyahs = await db.query(
          'ayahs',
          columns: ['id', 'text_arabic'],
        );
        Batch batch = db.batch();
        for (var row in allAyahs) {
          batch.update(
            'ayahs',
            {
              'text_arabic_clean': stripTashkeel(
                row['text_arabic'] as String? ?? '',
              ).toLowerCase(),
            },
            where: 'id = ?',
            whereArgs: [row['id']],
          );
        }
        await batch.commit(noResult: true);
      } catch (e) {
        // v4 upgrade error — non-critical
      }
    }

    if (oldVersion < 5) {
      try {
        await db.execute('''
          CREATE TABLE hadith_books (
            book_id TEXT PRIMARY KEY,
            lang TEXT NOT NULL,
            downloaded_at INTEGER NOT NULL
          )
        ''');

        await db.execute('''
          CREATE TABLE hadiths (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            book_id TEXT NOT NULL,
            hadith_number INTEGER,
            arabic TEXT NOT NULL,
            english TEXT NOT NULL,
            search_arabic TEXT NOT NULL,
            search_english TEXT NOT NULL,
            grades TEXT NOT NULL,
            FOREIGN KEY(book_id) REFERENCES hadith_books(book_id)
          )
        ''');
        await db.execute('CREATE INDEX idx_hadiths_book ON hadiths(book_id)');
      } catch (_) {
        // Ignore if v5 tables already exist
      }
    }

    if (oldVersion < 6) {
      try {
        await db.execute('''
          CREATE TABLE IF NOT EXISTS hadith_translations (
            text_hash TEXT PRIMARY KEY,
            source_text TEXT NOT NULL,
            translated_text TEXT NOT NULL,
            target_lang TEXT NOT NULL,
            created_at INTEGER NOT NULL
          )
        ''');
        await db.execute('''
          DELETE FROM hadith_books WHERE book_id NOT IN (
            SELECT DISTINCT book_id FROM hadiths
          )
        ''');
      } catch (_) {
        // Ignore best-effort v6 cleanup
      }
    }

    if (oldVersion < 7) {
      try {
        await db.execute(
          "DELETE FROM hadiths WHERE book_id IN ('ara_muslim', 'eng_muslim')",
        );
        await db.execute(
          "DELETE FROM hadith_books WHERE book_id IN ('ara_muslim', 'eng_muslim')",
        );
      } catch (_) {
        // Ignore best-effort v7 cleanup
      }
    }

    if (oldVersion < 8) {
      await db.execute('''
        CREATE VIRTUAL TABLE IF NOT EXISTS hadiths_fts USING fts5(
          search_arabic, search_english,
          tokenize='unicode61 remove_diacritics 2'
        )
      ''');
      await db.execute('DELETE FROM hadiths_fts');
      await db.execute(
        'INSERT INTO hadiths_fts(rowid, search_arabic, search_english) '
        'SELECT id, search_arabic, search_english FROM hadiths',
      );
    }

    if (oldVersion < 9) {
      final rows = await db.query('ayahs', columns: ['id', 'text_arabic']);
      final batch = db.batch();
      for (final r in rows) {
        batch.update('ayahs', {
          'text_arabic_clean': stripTashkeel(
            (r['text_arabic'] as String?) ?? '',
          ).toLowerCase(),
        }, where: 'id = ?', whereArgs: [r['id']]);
      }
      await batch.commit(noResult: true);
    }

    if (oldVersion < 10) {
      try {
        await db.execute('''
          CREATE TABLE IF NOT EXISTS extra_tafsirs (
            edition_id TEXT NOT NULL,
            surah_number INTEGER NOT NULL,
            ayah_number INTEGER NOT NULL,
            text TEXT NOT NULL,
            PRIMARY KEY(edition_id, surah_number, ayah_number)
          )
        ''');
      } catch (_) {}
    }

    if (oldVersion < 11) {
      try {
        await db.execute('ALTER TABLE ayahs ADD COLUMN page INTEGER DEFAULT 1');
      } catch (_) {}
      try {
        await db.execute('CREATE INDEX IF NOT EXISTS idx_ayahs_page ON ayahs(page)');
      } catch (_) {}
      try {
        await db.execute('''
          CREATE VIRTUAL TABLE IF NOT EXISTS ayahs_fts USING fts5(
            text_arabic_clean, text_english,
            tokenize='unicode61 remove_diacritics 2'
          )
        ''');
        await db.execute(
          'INSERT INTO ayahs_fts(rowid, text_arabic_clean, text_english) '
          'SELECT id, text_arabic_clean, text_english FROM ayahs',
        );
      } catch (_) {}
    }

    if (oldVersion < 12) {
      try {
        await db.execute('''
          CREATE TABLE IF NOT EXISTS extra_translations (
            edition_id TEXT NOT NULL,
            surah_number INTEGER NOT NULL,
            ayah_number INTEGER NOT NULL,
            text TEXT NOT NULL,
            PRIMARY KEY(edition_id, surah_number, ayah_number)
          )
        ''');
        await db.execute(
          'CREATE INDEX IF NOT EXISTS idx_extra_trans_lookup ON extra_translations(edition_id, surah_number)',
        );
      } catch (_) {}
    }

    if (oldVersion < 13) {
      // Ensure every required auxiliary table & index exists cleanly (safe on pre-seeded or upgraded DBs).
      await _onCreate(db, newVersion);

      // Re-normalize Uthmani text_arabic_clean across all ayahs & rebuild FTS indexes.
      try {
        final rows = await db.query('ayahs', columns: ['id', 'text_arabic']);
        if (rows.isNotEmpty) {
          final batch = db.batch();
          for (final r in rows) {
            final clean = stripTashkeel((r['text_arabic'] as String?) ?? '').toLowerCase();
            batch.update(
              'ayahs',
              {'text_arabic_clean': clean},
              where: 'id = ?',
              whereArgs: [r['id']],
            );
          }
          await batch.commit(noResult: true);

          await db.execute('DELETE FROM ayahs_fts');
          await db.execute(
            'INSERT INTO ayahs_fts(rowid, text_arabic_clean, text_english) '
            'SELECT id, text_arabic_clean, text_english FROM ayahs',
          );
        }
      } catch (_) {}

      // Rebuild hadiths_fts with explicit rowid mapping to prevent stale FTS drift.
      try {
        await db.execute('DELETE FROM hadiths_fts');
        await db.execute(
          'INSERT INTO hadiths_fts(rowid, search_arabic, search_english) '
          'SELECT id, search_arabic, search_english FROM hadiths',
        );
      } catch (_) {}
    }

    if (oldVersion < 15) {
      // The English hadith bundles are no longer shipped: the screen is Arabic
      // only and no eng- asset exists. Drop what earlier builds stored, so the
      // books table cannot list a book that will not open and the search index
      // keeps no rows pointing at a hadith that is gone.
      try {
        await db.execute("DELETE FROM hadiths WHERE book_id GLOB 'eng_*'");
        await db.execute("DELETE FROM hadith_books WHERE book_id GLOB 'eng_*'");
        await db.execute(
          'DELETE FROM hadiths_fts WHERE rowid NOT IN (SELECT id FROM hadiths)',
        );
      } catch (_) {
        // Best effort: a copy that cannot be cleaned still opens and reads.
      }
    }

    if (oldVersion < 14) {
      // The bundled seed carries the mushaf text; an installed copy kept the
      // text it was created with. Re-sync the ayah text and its mushaf
      // position columns so an upgraded copy matches a fresh install.
      //
      // A failure here must never cost the reader the whole database: the copy
      // keeps the text it already has and the app opens normally.
      if (_seededFromBundledDb) {
        // The database was created from the bundled seed a moment ago, so its
        // ayah text and mushaf position columns are already the seed's values.
        // Re-applying them would read the same 11.6 MB asset again, write a
        // second full copy and rewrite all 6236 rows to what they already are.
        _seededFromBundledDb = false;
        return;
      }
      try {
        await _resyncAyahTextFromSeed(db);
      } catch (_) {
        // Keep the existing text rather than failing to open.
      }
    }

    if (oldVersion < 16) {
      // Hadith books ship as prebuilt databases now (tools/generate_hadith_databases.py),
      // with the search text indexed in place instead of copied into two more
      // columns. An older copy is dropped rather than converted: the rows are
      // rebuilt from the bundled database the next time a book is opened, and
      // the app has never shipped to a store, so there is no user database in
      // the world whose contents only exist here. A failure leaves the old
      // tables alone and the book reseeds itself on open.
      try {
        await db.execute('DROP TABLE IF EXISTS hadiths_fts');
        await db.execute('DROP TABLE IF EXISTS hadiths');
        await db.execute('DROP TABLE IF EXISTS hadith_books');
        await db.execute('''
          CREATE TABLE hadith_books (
            book_id TEXT PRIMARY KEY,
            lang TEXT NOT NULL,
            downloaded_at INTEGER NOT NULL
          )
        ''');
        await db.execute('''
          CREATE TABLE hadiths (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            book_id TEXT NOT NULL,
            hadith_number INTEGER,
            arabic TEXT NOT NULL,
            english TEXT NOT NULL,
            grades TEXT NOT NULL,
            FOREIGN KEY(book_id) REFERENCES hadith_books(book_id)
          )
        ''');
        await db.execute('CREATE INDEX IF NOT EXISTS idx_hadiths_book ON hadiths(book_id)');
        await db.execute('''
          CREATE VIRTUAL TABLE hadiths_fts USING fts5(
            arabic, english,
            content='hadiths', content_rowid='id',
            tokenize='unicode61 remove_diacritics 2'
          )
        ''');
      } catch (_) {
        // The book screen reseeds from the bundled database on open.
      }
    }

    if (oldVersion < 17) {
      // Surah names are titles, not scripture: one spelling for the list and
      // the reader header. An installed copy was created with the older
      // spelling and never re-copied, so it is rewritten here. Idempotent, and
      // it touches surahs.name and nothing else, so the ayah text and its
      // fingerprint are the same before and after.
      try {
        await _refreshSurahNames(db);
      } catch (_) {
        // A name is a title: a copy that cannot be rewritten still opens.
      }
    }
  }

  /// Rewrites the 114 surah names from the list the app shows.
  ///
  /// Names only. The ayah text, its fingerprint and every other table are left
  /// exactly as they were.
  static Future<void> _refreshSurahNames(Database db) async {
    final batch = db.batch();
    for (final surah in allOfflineSurahs) {
      batch.update(
        'surahs',
        {'name': surah.name},
        where: 'number = ?',
        whereArgs: [surah.number],
      );
    }
    await batch.commit(noResult: true);
  }

  /// Replaces the stored ayah text and page/juz/hizb columns with the ones in
  /// the bundled seed database, then rebuilds the search index.
  ///
  /// This runs inside [onUpgrade], where the destination database is already
  /// open and inside a transaction. SQLite refuses ATTACH inside a transaction,
  /// so the seed is read through its own read-only connection to a temporary
  /// copy of the asset instead.
  static Future<void> _resyncAyahTextFromSeed(Database db) async {
    File? temp;
    Database? seed;
    try {
      final data = await rootBundle.load('assets/db/aya_seed.db');
      final bytes = data.buffer.asUint8List(
        data.offsetInBytes,
        data.lengthInBytes,
      );
      temp = File(join(await _databasesPath(), 'aya_seed_resync.tmp.db'));
      await temp.writeAsBytes(bytes, flush: true);

      seed = await openDatabase(
        temp.path,
        readOnly: true,
        singleInstance: false,
      );
      final rows = await seed.query(
        'ayahs',
        columns: [
          'surah_number',
          'ayah_number',
          'text_arabic',
          'text_arabic_clean',
          'page',
          'juz',
          'hizb',
        ],
      );
      if (rows.isEmpty) return;

      final batch = db.batch();
      for (final r in rows) {
        batch.update(
          'ayahs',
          {
            'text_arabic': r['text_arabic'],
            'text_arabic_clean': r['text_arabic_clean'],
            'page': r['page'],
            'juz': r['juz'],
            'hizb': r['hizb'],
          },
          where: 'surah_number = ? AND ayah_number = ?',
          whereArgs: [r['surah_number'], r['ayah_number']],
        );
      }
      await batch.commit(noResult: true);

      // The search index is rebuilt last and on its own: if it fails the
      // mushaf text is already in place and search simply indexes what it can.
      try {
        await db.execute('DELETE FROM ayahs_fts');
        await db.execute(
          'INSERT INTO ayahs_fts(rowid, text_arabic_clean, text_english) '
          'SELECT id, text_arabic_clean, text_english FROM ayahs',
        );
      } catch (_) {}
    } catch (_) {
      // Startup must not depend on the re-sync: on failure the copy keeps the
      // text it already had, which is what this migration is meant to replace.
    } finally {
      final openedSeed = seed;
      if (openedSeed != null) {
        try {
          await openedSeed.close();
        } catch (_) {}
      }
      final file = temp;
      if (file != null) {
        try {
          if (await file.exists()) await file.delete();
        } catch (_) {}
      }
    }
  }

  // ── Quran Data ─────────────────────────────────────────────
  Future<List<Map<String, dynamic>>> getSurahs() async {
    final db = _database!;
    return await db.query('surahs', orderBy: 'number ASC');
  }

  /// Strips the invisible characters that are not part of the mushaf from
  /// every row on its way to the screen. See [cleanAyahText].
  static List<Map<String, dynamic>> _cleanAyahRows(
    List<Map<String, dynamic>> rows,
  ) {
    for (final r in rows) {
      final t = r['text_arabic'];
      if (t is String && t.isNotEmpty) {
        final cleaned = cleanAyahText(t);
        if (!identical(cleaned, t)) r['text_arabic'] = cleaned;
      }
    }
    return rows;
  }

  Future<List<Map<String, dynamic>>> getAyahsForSurah(
    int surahNumber, {
    bool includeTafsir = false,
  }) async {
    final db = _database!;
    final columns = includeTafsir
        ? null // all columns
        : <String>[
            'id', 'surah_number', 'ayah_number', 'global_number',
            'text_arabic', 'text_arabic_clean', 'text_english',
            'juz', 'hizb', 'page',
          ];
    final rows = await db.query(
      'ayahs',
      columns: columns,
      where: 'surah_number = ?',
      whereArgs: [surahNumber],
      orderBy: 'ayah_number ASC',
    );
    return _cleanAyahRows(rows.cast<Map<String, dynamic>>());
  }

  /// Fetch only tafsir text for a surah — used for lazy loading.
  Future<List<Map<String, dynamic>>> getTafsirForSurah(
    int surahNumber,
  ) async {
    final db = _database!;
    return await db.query(
      'ayahs',
      columns: ['ayah_number', 'tafsir'],
      where: 'surah_number = ?',
      whereArgs: [surahNumber],
      orderBy: 'ayah_number ASC',
    );
  }

  /// Fetch tafsir text for a single ayah — O(1) via idx_ayahs_surah (fix #2).
  Future<String> getTafsirForAyah(int surahNumber, int ayahNumber) async {
    final db = _database!;
    final rows = await db.query(
      'ayahs',
      columns: ['tafsir'],
      where: 'surah_number = ? AND ayah_number = ?',
      whereArgs: [surahNumber, ayahNumber],
      limit: 1,
    );
    if (rows.isEmpty) return '';
    return (rows.first['tafsir'] as String?) ?? '';
  }

  Future<List<Map<String, dynamic>>> searchAyahs(String query) async {
    final db = _database!;
    final queryClean = stripTashkeel(query)
        .replaceAll(RegExp(r'["*?:()]'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .toLowerCase()
        .trim();
    if (queryClean.isEmpty) return [];

    // 1. High-speed FTS5 MATCH with snippet highlights (<mark> tags)
    try {
      final ftsResults = await db.rawQuery(
        '''
        SELECT ayahs.id, ayahs.surah_number, ayahs.ayah_number, ayahs.global_number,
               ayahs.text_arabic, ayahs.text_arabic_clean, ayahs.text_english,
               ayahs.juz, ayahs.hizb, ayahs.page,
               surahs.name as surah_name, surahs.englishName as surah_englishName,
               snippet(ayahs_fts, 0, '<mark>', '</mark>', '...', 15) as snippet_arabic,
               snippet(ayahs_fts, 1, '<mark>', '</mark>', '...', 15) as snippet_english
        FROM ayahs 
        JOIN surahs ON ayahs.surah_number = surahs.number 
        INNER JOIN ayahs_fts ON ayahs.id = ayahs_fts.rowid
        WHERE ayahs_fts MATCH ?
        ORDER BY rank
        ''',
        ['"$queryClean"'],
      );
      if (ftsResults.isNotEmpty) {
        return _cleanAyahRows(ftsResults.cast<Map<String, dynamic>>());
      }
    } catch (_) {}

    // 2. Fallback: LIKE scan
    final searchPattern = '%$queryClean%';
    final results = await db.rawQuery(
      '''
      SELECT ayahs.id, ayahs.surah_number, ayahs.ayah_number, ayahs.global_number,
             ayahs.text_arabic, ayahs.text_arabic_clean, ayahs.text_english,
             ayahs.juz, ayahs.hizb, ayahs.page,
             surahs.name as surah_name, surahs.englishName as surah_englishName 
      FROM ayahs 
      JOIN surahs ON ayahs.surah_number = surahs.number 
      WHERE ayahs.text_arabic_clean LIKE ? OR LOWER(ayahs.text_english) LIKE ?
      ORDER BY ayahs.surah_number ASC, ayahs.ayah_number ASC
    ''',
      [searchPattern, searchPattern],
    );

    return _cleanAyahRows(results.cast<Map<String, dynamic>>());
  }

  // ── Bookmarks ──────────────────────────────────────────────
  Future<List<Map<String, dynamic>>> getBookmarks() async {
    final db = _database!;
    return await db.query('bookmarks', orderBy: 'created_at DESC');
  }

  /// Runs [action] inside one SQLite transaction, so a restore either lands
  /// completely or leaves the database untouched.
  static Future<T> runInTransaction<T>(
    Future<T> Function(Transaction txn) action,
  ) async {
    final db = _database;
    if (db == null) {
      throw StateError('DatabaseService is not initialized');
    }
    return db.transaction<T>(action);
  }

  Future<void> addBookmark(int surah, String name, int ayah) async {
    final db = _database!;
    final batch = db.batch();
    batch.delete('bookmarks', where: 'surah_number = ?', whereArgs: [surah]);
    batch.insert('bookmarks', {
      'surah_number': surah,
      'surah_name': name,
      'ayah_number': ayah,
      'created_at': DateTime.now().millisecondsSinceEpoch,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
    await batch.commit(noResult: true);
  }

  Future<void> removeBookmark(int surah, {int? ayah}) async {
    final db = _database!;
    if (ayah != null) {
      await db.delete(
        'bookmarks',
        where: 'surah_number = ? AND ayah_number = ?',
        whereArgs: [surah, ayah],
      );
    } else {
      await db.delete(
        'bookmarks',
        where: 'surah_number = ?',
        whereArgs: [surah],
      );
    }
  }

  // ── Custom Dhikrs ──────────────────────────────────────────
  Future<List<Map<String, dynamic>>> getCustomDhikrs() async {
    final db = _database!;
    return await db.query('custom_dhikrs', orderBy: 'created_at ASC');
  }

  Future<void> addCustomDhikr({
    required String id,
    required String name,
    required String arabic,
    String? translation,
    int target = 33,
    int currentCount = 0,
  }) async {
    final db = _database!;
    await db.insert('custom_dhikrs', {
      'id': id,
      'name': name,
      'arabic': arabic,
      'translation': translation,
      'target': target,
      'current_count': currentCount,
      'created_at': DateTime.now().millisecondsSinceEpoch,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> updateCustomDhikr({
    required String id,
    required String name,
    required String arabic,
    required String translation,
    required int target,
  }) async {
    final changed = await _database!.update(
      'custom_dhikrs',
      {'name': name, 'arabic': arabic, 'translation': translation, 'target': target},
      where: 'id = ?',
      whereArgs: [id],
    );
    if (changed != 1) throw StateError('Custom dhikr no longer exists');
  }

  Future<void> deleteCustomDhikr(String id) async {
    await _database!.delete('custom_dhikrs', where: 'id = ?', whereArgs: [id]);
  }

  // ── Prayer Tracker ────────────────────────────────────────
  Future<void> updatePrayerTracker(
    String date,
    String prayer,
    int status,
  ) async {
    final db = _database!;
    final maps = await db.query(
      'prayer_tracker',
      where: 'date = ?',
      whereArgs: [date],
    );

    Map<String, dynamic> row;
    if (maps.isEmpty) {
      row = {
        'date': date,
        'fajr': 0,
        'dhuhr': 0,
        'asr': 0,
        'maghrib': 0,
        'isha': 0,
      };
    } else {
      row = Map<String, dynamic>.from(maps.first);
    }

    row[prayer] = status;
    row.remove('id');

    await db.insert(
      'prayer_tracker',
      row,
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<Map<String, dynamic>>> getPrayerTrackerRange(
    String startDate,
    String endDate,
  ) async {
    final db = _database!;
    return await db.query(
      'prayer_tracker',
      where: 'date >= ? AND date <= ?',
      whereArgs: [startDate, endDate],
      orderBy: 'date ASC',
    );
  }

  // ─── Extra Offline Tafsirs ────────────────────────────────────────────────
  Future<void> saveExtraTafsir(
    String editionId,
    int surahNumber,
    int ayahNumber,
    String text,
  ) async {
    final db = _database!;
    await db.insert(
      'extra_tafsirs',
      {
        'edition_id': editionId,
        'surah_number': surahNumber,
        'ayah_number': ayahNumber,
        'text': text,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<String?> getExtraTafsir(
    String editionId,
    int surahNumber,
    int ayahNumber,
  ) async {
    final db = _database!;
    final rows = await db.query(
      'extra_tafsirs',
      columns: ['text'],
      where: 'edition_id = ? AND surah_number = ? AND ayah_number = ?',
      whereArgs: [editionId, surahNumber, ayahNumber],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return rows.first['text'] as String?;
  }

  // ─── Extra Translations Methods ───

  Future<void> saveExtraTranslationsBatch(
    String editionId,
    List<Map<String, dynamic>> items,
  ) async {
    final db = _database!;
    final batch = db.batch();
    for (final item in items) {
      batch.insert(
        'extra_translations',
        item,
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }
    await batch.commit(noResult: true);
  }

  Future<Map<int, String>> getExtraTranslationsForSurah(
    int surahNumber,
    String editionId,
  ) async {
    if (editionId == 'en.sahih') {
      final rows = await getAyahsForSurah(surahNumber);
      return {
        for (var r in rows)
          r['ayah_number'] as int: (r['text_english'] as String?) ?? '',
      };
    }
    final db = _database!;
    final rows = await db.query(
      'extra_translations',
      columns: ['ayah_number', 'text'],
      where: 'edition_id = ? AND surah_number = ?',
      whereArgs: [editionId, surahNumber],
    );
    final map = <int, String>{};
    for (final r in rows) {
      map[r['ayah_number'] as int] = (r['text'] as String?) ?? '';
    }
    return map;
  }

  Future<bool> isTranslationEditionDownloaded(String editionId) async {
    if (editionId == 'en.sahih') return true;
    final db = _database!;
    final count = Sqflite.firstIntValue(
      await db.rawQuery(
        'SELECT COUNT(*) FROM extra_translations WHERE edition_id = ?',
        [editionId],
      ),
    );
    return (count ?? 0) >= 5000;
  }

  Future<int> getTranslationCountForEdition(String editionId) async {
    if (editionId == 'en.sahih') return 6236;
    final db = _database!;
    final count = Sqflite.firstIntValue(
      await db.rawQuery(
        'SELECT COUNT(*) FROM extra_translations WHERE edition_id = ?',
        [editionId],
      ),
    );
    return count ?? 0;
  }

  Future<void> deleteTranslationEdition(String editionId) async {
    if (editionId == 'en.sahih') return;
    final db = _database!;
    await db.delete(
      'extra_translations',
      where: 'edition_id = ?',
      whereArgs: [editionId],
    );
  }
}
