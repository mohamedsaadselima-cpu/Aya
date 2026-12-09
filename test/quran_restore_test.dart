import 'dart:io';

import 'package:aya_app/services/database_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart' show Sqflite;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// The every-launch check restores the Quran tables from the bundled seed when
/// the text no longer matches. That restore had never been run, and a path that
/// has never run is not a path. This test changes one ayah in an installed copy,
/// runs exactly what a launch runs, and then looks at what the reader would see:
/// the seed's text back, the fingerprint passing, and the rows that are not the
/// Quran still there.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() {
    sqfliteFfiInit();
    // The restore path opens the bundled seed through the global factory, so the
    // test has to point that factory at ffi the way a launch on device would.
    databaseFactory = databaseFactoryFfi;
  });

  late Directory dir;
  late Database db;

  setUp(() async {
    dir = Directory.systemTemp.createTempSync('quran_restore');
    final path = p.join(dir.path, 'aya_app.db');
    File('assets/db/aya_seed.db').copySync(path);
    db = await databaseFactoryFfi.openDatabase(path);
  });

  tearDown(() async {
    await db.close();
    if (dir.existsSync()) dir.deleteSync(recursive: true);
  });

  test('a changed ayah is put back from the seed, and the rest survives',
      () async {
    // Things a person made, which the restore must not touch.
    await db.insert('bookmarks', {
      'surah_number': 2,
      'surah_name': 'سُورَةُ البَقَرَةِ',
      'ayah_number': 255,
      'created_at': 1,
    });
    await db.insert('prayer_tracker', {'date': '2026-12-09', 'fajr': 1});

    final original = (await db.query(
      'ayahs',
      columns: ['text_arabic'],
      where: 'global_number = ?',
      whereArgs: [100],
    ))
        .first['text_arabic'] as String;

    await db.update(
      'ayahs',
      {'text_arabic': '${original}X'},
      where: 'global_number = ?',
      whereArgs: [100],
    );

    expect(await DatabaseService.quranTextIntact(db), isFalse,
        reason: 'the changed ayah must be seen before anything is repaired');

    final wasIntact = await DatabaseService.ensureQuranIntact(db);
    expect(wasIntact, isTrue,
        reason: 'the call reports the copy as it stands after the repair, so a '
            'repair that quietly did nothing cannot report success');

    final restored = (await db.query(
      'ayahs',
      columns: ['text_arabic'],
      where: 'global_number = ?',
      whereArgs: [100],
    ))
        .first['text_arabic'] as String;
    expect(restored, original,
        reason: 'the reader must see the seed text again, character for '
            'character');

    expect(await DatabaseService.quranTextIntact(db), isTrue,
        reason: 'the fingerprint must pass after the restore');

    final ayahs = Sqflite.firstIntValue(
        await db.rawQuery('SELECT COUNT(*) FROM ayahs'));
    final surahs = Sqflite.firstIntValue(
        await db.rawQuery('SELECT COUNT(*) FROM surahs'));
    expect(ayahs, 6236);
    expect(surahs, 114);

    final bookmarks = Sqflite.firstIntValue(
        await db.rawQuery('SELECT COUNT(*) FROM bookmarks'));
    final tracker = Sqflite.firstIntValue(
        await db.rawQuery('SELECT COUNT(*) FROM prayer_tracker'));
    expect(bookmarks, 1, reason: 'a bookmark is not the Quran and must survive');
    expect(tracker, 1,
        reason: 'the prayer tracker is not the Quran and must survive');
  });

  // The repair swallows its own failure so a launch never dies over it, which
  // is why the caller has to be told the truth about the copy afterwards. This
  // drops the table the repair copies into, so the repair cannot run, and the
  // call must report that the copy is still not intact.
  test('a repair that cannot run reports false instead of claiming success',
      () async {
    await db.execute('DROP TABLE ayahs');
    expect(await DatabaseService.quranTextIntact(db), isFalse,
        reason: 'the copy is not intact before the repair is attempted');

    final repaired = await DatabaseService.ensureQuranIntact(db);

    expect(repaired, isFalse,
        reason: 'a repair that failed must not report that the text is intact');
  });

  test('an intact copy is not rewritten', () async {
    final wasIntact = await DatabaseService.ensureQuranIntact(db);
    expect(wasIntact, isTrue,
        reason: 'nothing should be repaired when the text already matches');
    expect(await DatabaseService.quranTextIntact(db), isTrue);
  });
}
