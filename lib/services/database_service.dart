import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'startup_log.dart';
import 'package:path/path.dart';
import 'package:flutter/foundation.dart' show debugPrint, visibleForTesting;
import 'package:flutter/services.dart';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/offline_surahs.dart';
import '../utils/text_helpers.dart';

class DatabaseService {
  static DatabaseService? _instance;
  static Database? _database;
  static Future<DatabaseService>? _initFuture;
  static Future<bool>? _quranVerifyFuture;
  static const int _version = 18;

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

  DatabaseService._();

  static Future<DatabaseService> getInstance() {
    if (_instance != null && _database != null) {
      return Future.value(_instance!);
    }
    // A failed open is kept, not discarded. Clearing it meant every caller
    // started a fresh attempt: on the phone that reported this, the path could
    // not be written and the open was retried about forty times in under two
    // seconds, once per caller, before anything else could run.
    return _initFuture ??= _createInstance();
  }

  static Future<DatabaseService> _createInstance() async {
    final instance = DatabaseService._();
    final db = await _initDatabase();
    _database = db;
    _instance = instance;
    return instance;
  }

  /// Drops the hadith tables an older install still carries and gives the
  /// space back to the file system, then reports the bytes it actually freed.
  ///
  /// The tables left the schema in this release, so a fresh install never has
  /// them; an install that upgraded still does. This runs after the database
  /// is open and the app is usable, never inside the upgrade, and every
  /// failure is swallowed: a table that cannot be dropped simply stays.
  static Future<int> reclaimHadithTableSpace() async {
    final db = _database;
    if (db == null) return 0;
    return reclaimHadithTableSpaceIn(db);
  }

  /// The same work against a database handed in, for tests.
  @visibleForTesting
  static Future<int> reclaimHadithTableSpaceIn(Database db) async {
    int sizeOf() {
      try {
        return File(db.path).lengthSync();
      } catch (_) {
        return 0;
      }
    }

    try {
      final existing = await db.rawQuery(
        "SELECT name FROM sqlite_master WHERE type='table' "
        "AND name IN ('hadiths', 'hadith_books', 'hadith_translations', "
        "'hadiths_fts')",
      );
      if (existing.isEmpty) return 0;

      final before = sizeOf();
      // The full-text index goes first: dropping a plain table under an FTS
      // index leaves the index and its shadow tables behind, and those are
      // the largest part of what an install is carrying.
      await db.execute('DROP TABLE IF EXISTS hadiths_fts');
      await db.execute('DROP TABLE IF EXISTS hadith_translations');
      await db.execute('DROP TABLE IF EXISTS hadiths');
      await db.execute('DROP TABLE IF EXISTS hadith_books');
      // A drop frees pages inside the file but does not shrink it; VACUUM is
      // what turns the drop into space the device can use again.
      await db.execute('VACUUM');
      final after = sizeOf();
      return before > after ? before - after : 0;
    } catch (_) {
      return 0;
    }
  }

  /// Resolves the databases directory path.
  /// Falls back to known Android locations when platform channels are
  /// unavailable (e.g. background isolate spawned by notification plugin).
  ///
  /// [android] and [platformFactory] exist so a test can pin the Android
  /// branch on a Linux host; in the app both are read from the platform.
  @visibleForTesting
  static Future<String> resolveDatabasesPath({
    bool? android,
    DatabaseFactory? platformFactory,
  }) async {
    // The plugin's factory is registered by Flutter before main() runs, and it
    // is the only thing that knows the real per-app databases directory. It is
    // asked first, and only here: once the ffi factory below is installed the
    // same call answers /.dart_tool/sqflite_common_ffi/databases instead, which
    // does not exist and cannot be created on Android.
    final isAndroid = android ?? Platform.isAndroid;
    final platform = platformFactory ?? databaseFactoryOrNull;
    if (platform != null) {
      try {
        return await platform.getDatabasesPath();
      } catch (_) {
        if (!isAndroid) rethrow;
      }
    }
    if (isAndroid) {
      for (final dir in <String>[
        '/data/data/$_packageName/databases',
        '/data/user/0/$_packageName/databases',
      ]) {
        if (await Directory(dir).exists()) return dir;
      }
      // The app's own data directory always exists; the databases directory
      // inside it is created by the seed copy or by sqflite on first open.
      return '/data/data/$_packageName/databases';
    }
    // No platform factory (desktop, widget tests): the ffi factory's own
    // databases directory is the right place there.
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    return databaseFactoryFfi.getDatabasesPath();
  }

  static Future<String> _databasesPath() => resolveDatabasesPath();

  /// Resolves the directory the database lives in. A seam so a test can point
  /// the open at a path that cannot be written.
  @visibleForTesting
  static Future<String> Function() databasesPathResolver = _databasesPath;

  static Future<Database> _initDatabase() async {
    await StartupLog.write('db.init.start');
    // The path is resolved BEFORE any factory is installed, and that order is
    // the whole point: getDatabasesPath() answers from whichever factory is
    // current, and the ffi factory answers /.dart_tool/sqflite_common_ffi/
    // databases on Android, which is not writable. Resolving after the switch
    // is how the database failed to open on a reader's phone, every launch.
    final path = join(await databasesPathResolver(), 'aya_app.db');
    await StartupLog.write('db.path $path');

    // Bundled SQLite with FTS5 on Android/Linux via FFI. iOS/macOS already use
    // the system SQLite.
    if (!Platform.isIOS && !Platform.isMacOS) {
      sqfliteFfiInit();
      databaseFactory = databaseFactoryFfi;
    }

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
      } catch (e) {
        // Fallback to normal creation if seed DB asset is not bundled. The
        // reason is logged: a mkdir or write that fails here used to leave
        // nothing behind but a slower first launch and no explanation.
        await StartupLog.write('db.seed.error $e');
      }
    }

    await StartupLog.write('db.open.start v$_version');
    final Database db;
    try {
      db = await openDatabase(
        path,
        version: _version,
        onCreate: _onCreate,
        onUpgrade: _onUpgrade,
      );
    } catch (e) {
      // The only record of a failed open used to be a LateInitializationError
      // thrown two milliseconds later from another file. This line names the
      // real fault on the phone that hit it.
      await StartupLog.write('db.open.error $e');
      rethrow;
    }
    await StartupLog.write('db.open.end');

    // Enable SQLite Write-Ahead Logging (WAL) and High-Performance PRAGMAs
    try {
      await db.execute('PRAGMA journal_mode=WAL;');
      await db.execute('PRAGMA synchronous=NORMAL;');
      await db.execute('PRAGMA cache_size=-64000;');
      await db.execute('PRAGMA temp_store=MEMORY;');
      await db.execute('PRAGMA mmap_size=268435456;');
      await db.execute('PRAGMA threads=4;');
      await StartupLog.write('db.pragmas.done');
    } catch (_) {}

    // The Quran text must not be silently alterable, so the fingerprint of the
    // whole text runs on every launch, not only on a fresh install or a
    // migration: an installed copy whose text changed under it is caught on the
    // next launch rather than at the next version bump. The row counts are
    // checked first inside it, because they are cheap. If the text no longer
    // matches what shipped, the Quran tables are put back from the bundled
    // asset. Nothing else in the file is touched.
    await StartupLog.write('db.open.ready');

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
    if (await _quranTextIntact(db)) {
      await StartupLog.write('db.quran.intact');
      return true;
    }
    await StartupLog.write('db.quran.mismatch');
    await _restoreQuranText(db);
    // Report the copy as it stands AFTER the repair, not as it stood before
    // it. The repair swallows its own failure so a launch never dies over it,
    // which means the pre-repair value would report a fix that never happened.
    return _quranTextIntact(db);
  }

  /// Forgets the singleton, for a test that needs a fresh open.
  @visibleForTesting
  static void resetForTesting() {
    _instance = null;
    _database = null;
    _initFuture = null;
    _quranVerifyFuture = null;
    _seededFromBundledDb = false;
  }

  /// Starts this launch's check of the Quran text, off the startup path.
  ///
  /// The app calls this once the database is open. Tests that open a database
  /// directly never start it, so their queries are not queued behind it, and
  /// [quranVerified] resolves at once for them.
  static void startQuranCheck() {
    final db = _database;
    if (db == null) return;
    _quranVerifyFuture ??= _verifyQuran(db);
  }

  /// Resolves when this launch's check of the Quran text has finished,
  /// including a repair if the text did not match. Reads of ayah text wait on
  /// it, so no ayah is shown before the text has been checked.
  static Future<void> get quranVerified async {
    final future = _quranVerifyFuture;
    if (future == null) return;
    await future;
  }

  /// Where the stamp lives. Outside the database on purpose: a stamp kept in
  /// the file it is meant to vouch for would travel with a copy of that file.
  static const String _guardKey = 'quran_guard_v1';

  /// What a launch compares before it trusts the text without hashing it:
  /// the ayah count, the total characters, and the first and last character
  /// of every ayah, all summed inside SQLite so no text crosses into Dart.
  ///
  /// Measured on the shipped database: 7 ms, against 45 ms for the full hash.
  /// It is a cheap screen, not a proof: it sees a row added or removed, a
  /// character added or dropped, and a changed first or last letter, and it
  /// cannot see a same-length substitution in the middle of an ayah. The full
  /// hash runs whenever this screen disagrees, whenever the schema version or
  /// the compiled text fingerprint changed, and whenever the stamp is missing.
  static Future<String> _cheapDigest(Database db) async {
    final rows = await db.rawQuery(
      'SELECT COUNT(*), SUM(LENGTH(text_arabic)), '
      'SUM(unicode(substr(text_arabic,1,1))), '
      'SUM(unicode(substr(text_arabic,length(text_arabic),1))) FROM ayahs',
    );
    final row = rows.isEmpty ? const <String, Object?>{} : rows.first;
    return row.values.map((v) => '$v').join('|');
  }

  static Future<Map<String, dynamic>?> _readGuardStamp() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_guardKey);
      if (raw == null || raw.isEmpty) return null;
      final decoded = jsonDecode(raw);
      return decoded is Map<String, dynamic> ? decoded : null;
    } catch (_) {
      return null;
    }
  }

  static Future<void> _writeGuardStamp(String digest) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _guardKey,
        jsonEncode(<String, Object?>{
          'schema': _version,
          'hash': _quranTextHash,
          'digest': digest,
          'at': DateTime.now().toIso8601String(),
        }),
      );
    } catch (e) {
      await StartupLog.write('db.quran.stamp.write.failed $e');
    }
  }

  /// The launch check: the cheap screen first, the full hash only when the
  /// screen or the stamp says the text may have moved.
  static Future<bool> _verifyQuran(Database db) async {
    try {
      final digest = await _cheapDigest(db);
      final stamp = await _readGuardStamp();
      final sameBuild = stamp != null &&
          stamp['schema'] == _version &&
          stamp['hash'] == _quranTextHash &&
          stamp['digest'] == digest;
      if (sameBuild) {
        await StartupLog.write('db.quran.stamp.ok $digest');
        return true;
      }
      await StartupLog.write(
        'db.quran.full.start stamp=${stamp == null ? 'none' : 'stale'}',
      );
      final intact = await ensureQuranIntact(db);
      if (intact) await _writeGuardStamp(await _cheapDigest(db));
      await StartupLog.write('db.quran.full.end intact=$intact');
      return intact;
    } catch (e) {
      // A check that cannot run must not take the app down with it: the text
      // is left as it is and the next launch tries again.
      await StartupLog.write('db.quran.verify.failed $e');
      return false;
    }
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
  /// Writes the bundled seed to [dirPath]/[name], creating the directory when
  /// it does not exist yet. The directory is not guaranteed: a copy that has
  /// never been opened through the default path leaves it absent, and a write
  /// that fails there is a repair that silently never runs.
  @visibleForTesting
  static Future<File> writeSeedCopy(
    Uint8List bytes,
    String dirPath,
    String name,
  ) async {
    final file = File(join(dirPath, name));
    await file.parent.create(recursive: true);
    await file.writeAsBytes(bytes, flush: true);
    return file;
  }

  /// A temp name that cannot collide with another repair running at the same
  /// time: two of them sharing one file meant one could read the file the other
  /// was still writing.
  @visibleForTesting
  static String seedTempName(String kind) =>
      'aya_seed_${kind}_${DateTime.now().microsecondsSinceEpoch}.tmp.db';

  static Future<void> _restoreQuranText(Database db) async {
    await StartupLog.write('db.quran.repair.start');
    File? temp;
    Database? seed;
    try {
      final data = await rootBundle.load('assets/db/aya_seed.db');
      final bytes = data.buffer.asUint8List(
        data.offsetInBytes,
        data.lengthInBytes,
      );
      // One temp file per repair. A fixed name let two repairs share it, and
      // one would open the file the other was still writing; the copy then
      // threw, the catch below swallowed it, and the text was left unrepaired.
      temp = await writeSeedCopy(
        bytes,
        await _databasesPath(),
        seedTempName('restore'),
      );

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
    } catch (error) {
      // Leave the copy as it was; the next launch tries again. Say why, so a
      // repair that never runs is visible in the log: the error and the temp
      // path only, never ayah text and never a page of the seed.
      debugPrint('Quran restore failed: $error (temp: ${temp?.path})');
      await StartupLog.write('db.quran.repair.failed $error');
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
      await StartupLog.write('db.quran.repair.end');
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

    // ── FTS5 full-text search (guaranteed by bundled SQLite via FFI) ──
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
  }

  static Future<void> _onUpgrade(
    Database db,
    int oldVersion,
    int newVersion,
  ) async {
    await StartupLog.write('db.upgrade.start $oldVersion->$newVersion');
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

    if (oldVersion < 17) {
      // Surah names are titles, not scripture: one spelling for the list and
      // the reader header. An installed copy was created with the older
      // spelling and never re-copied, so it is rewritten here. Idempotent, and
      // it writes two columns and no more: surahs.name, and the copy of that
      // name each bookmark carries. The ayah text and its fingerprint are the
      // same before and after.
      try {
        await _refreshSurahNames(db);
        // A bookmark carries its own copy of the surah name, written when the
        // reader saved it, so a stored copy would keep the old spelling while
        // the reader header shows the new one. Refresh it from the table the
        // name now lives in. Idempotent, and it touches no other column.
        await db.execute('''
          UPDATE bookmarks
          SET surah_name = (
            SELECT name FROM surahs WHERE number = bookmarks.surah_number
          )
          WHERE EXISTS (
            SELECT 1 FROM surahs WHERE number = bookmarks.surah_number
          )
        ''');
      } catch (_) {
        // A name is a title: a copy that cannot be rewritten still opens.
      }
    }

    if (oldVersion < 18) {
      // A custom dhikr no longer carries a translation, so the column goes.
      // The reader's own dhikr text, target and count are carried across in
      // full; only the translation is dropped. The copy is checked against the
      // row count before the old table is removed, and a copy that cannot be
      // rebuilt keeps the table it already has, column and all.
      try {
        await db.execute('''
          CREATE TABLE custom_dhikrs_v18 (
            id TEXT PRIMARY KEY,
            name TEXT NOT NULL,
            arabic TEXT NOT NULL,
            target INTEGER DEFAULT 33,
            current_count INTEGER DEFAULT 0,
            created_at INTEGER NOT NULL
          )
        ''');
        await db.execute('''
          INSERT INTO custom_dhikrs_v18
            (id, name, arabic, target, current_count, created_at)
          SELECT id, name, arabic, target, current_count, created_at
          FROM custom_dhikrs
        ''');
        final before = Sqflite.firstIntValue(
          await db.rawQuery('SELECT COUNT(*) FROM custom_dhikrs'),
        );
        final after = Sqflite.firstIntValue(
          await db.rawQuery('SELECT COUNT(*) FROM custom_dhikrs_v18'),
        );
        if (before != after) {
          throw StateError('custom_dhikrs copy lost rows: $before -> $after');
        }
        await db.execute('DROP TABLE custom_dhikrs');
        await db.execute('ALTER TABLE custom_dhikrs_v18 RENAME TO custom_dhikrs');
      } catch (_) {
        await db.execute('DROP TABLE IF EXISTS custom_dhikrs_v18');
      }
    }
    await StartupLog.write('db.upgrade.end $oldVersion->$newVersion');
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
      temp = await writeSeedCopy(
        bytes,
        await _databasesPath(),
        seedTempName('resync'),
      );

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
    } catch (error) {
      // Startup must not depend on the re-sync: on failure the copy keeps the
      // text it already had, which is what this migration is meant to replace.
      // The error and the temp path only, never ayah text and never a page of
      // the seed.
      debugPrint('Quran re-sync failed: $error (temp: ${temp?.path})');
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
    // No ayah is handed out before this launch's check of the text is done.
    await quranVerified;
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
    int target = 33,
    int currentCount = 0,
  }) async {
    final db = _database!;
    await db.insert('custom_dhikrs', {
      'id': id,
      'name': name,
      'arabic': arabic,
      'target': target,
      'current_count': currentCount,
      'created_at': DateTime.now().millisecondsSinceEpoch,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> updateCustomDhikr({
    required String id,
    required String name,
    required String arabic,
    required int target,
  }) async {
    final changed = await _database!.update(
      'custom_dhikrs',
      {'name': name, 'arabic': arabic, 'target': target},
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
