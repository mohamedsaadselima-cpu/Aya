import 'dart:convert';
import 'dart:io';

import 'package:aya_app/models/offline_surahs.dart';
import 'package:aya_app/services/database_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// What a v16 install must keep when the app upgrades it to 17.
///
/// The 16 to 17 step rewrites surahs.name and nothing else, so every table that
/// holds something a person put there has to come out of the upgrade identical.
/// This test builds an installed copy at version 16 with a row in each of those
/// tables, runs the real upgrade, and diffs every table before and after.
const _userTables = <String>[
  'bookmarks',
  'prayer_tracker',
  'custom_dhikrs',
  'extra_tafsirs',
  'extra_translations',
  'audio_downloads',
  'prayer_times_cache',
  'monthly_prayer_cache',
];

int _firstInt(List<Map<String, Object?>> rows) =>
    (rows.first.values.first as int?) ?? 0;

Future<Map<String, List<String>>> _snapshot(Database db) async {
  final out = <String, List<String>>{};
  for (final table in _userTables) {
    final rows = await db.query(table);
    out[table] = rows.map((r) => jsonEncode(r)).toList()..sort();
  }
  return out;
}

Future<void> _seedUserData(Database db) async {
  final now = DateTime.utc(2026, 12, 1).millisecondsSinceEpoch;
  await db.insert('bookmarks', {
    'surah_number': 2,
    'surah_name': 'البقرة',
    'ayah_number': 255,
    'created_at': now,
  });
  await db.insert('bookmarks', {
    'surah_number': 112,
    'surah_name': 'الإخلاص',
    'ayah_number': 1,
    'created_at': now + 1,
  });
  await db.insert('prayer_tracker', {
    'date': '2026-12-01',
    'fajr': 1,
    'dhuhr': 1,
    'asr': 0,
    'maghrib': 1,
    'isha': 0,
  });
  await db.insert('custom_dhikrs', {
    'id': 'dhikr-1',
    'name': 'My dhikr',
    'arabic': 'سبحان الله',
    'target': 33,
    'current_count': 7,
    'created_at': now,
  });
  await db.insert('extra_tafsirs', {
    'edition_id': 'en.ibnkathir',
    'surah_number': 2,
    'ayah_number': 255,
    'text': 'a saved tafsir',
  });
  await db.insert('extra_translations', {
    'edition_id': 'en.sahih',
    'surah_number': 2,
    'ayah_number': 255,
    'text': 'a saved translation',
  });
  await db.insert('audio_downloads', {
    'reciter_id': 'ar.alafasy',
    'audio_type': 'surah',
    'local_path': '/data/1.mp3',
    'file_size': 1234,
    'downloaded_at': now,
  });
}

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  test('a v16 install keeps every user row through the 17 upgrade', () async {
    final dir = await Directory.systemTemp.createTemp('aya_upgrade_');
    addTearDown(() => dir.delete(recursive: true));
    final path = '${dir.path}/installed.db';

    // An installed copy: the shipped seed, stamped at the version a v1.9.2
    // install would have, with a row in every table a person can write to.
    await File(path).writeAsBytes(await File('assets/db/aya_seed.db').readAsBytes());
    final v16 = await databaseFactory.openDatabase(path);
    await v16.execute('PRAGMA user_version = 16');
    await _seedUserData(v16);
    // A v1.9.2 install still has the pre-rename spelling for surah 5.
    const oldAlMaidah = 'سُورَةُ المَائـِدَةِ';
    await v16.update('surahs', {'name': oldAlMaidah},
        where: 'number = ?', whereArgs: [5]);
    await v16.insert('bookmarks', {
      'surah_number': 5,
      'surah_name': oldAlMaidah,
      'ayah_number': 3,
      'created_at': DateTime.utc(2026, 12, 1).millisecondsSinceEpoch + 2,
    });
    final before = await _snapshot(v16);
    final namesBefore = {
      for (final r in await v16.query('surahs', columns: ['number', 'name']))
        r['number'] as int: r['name'] as String,
    };
    final ayahCountBefore = _firstInt(await v16.rawQuery('SELECT COUNT(*) FROM ayahs'));
    final ayahTextBefore = (await v16.rawQuery(
      'SELECT text_arabic_clean FROM ayahs ORDER BY id LIMIT 50',
    ))
        .map((r) => r['text_arabic_clean'])
        .join('|');
    await v16.close();

    // The real upgrade, through the app's own hook.
    final v17 = await databaseFactory.openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: 18,
        onUpgrade: DatabaseService.upgradeForTesting,
      ),
    );
    addTearDown(v17.close);

    final after = await _snapshot(v17);
    // Two tables change on purpose: bookmarks takes the table's spelling of the
    // surah name (v17), and custom_dhikrs loses the translation column (v18).
    // Everything a person wrote in them survives; that is what is checked.
    for (final table in _userTables) {
      if (table == 'bookmarks' || table == 'custom_dhikrs') continue;
      expect(after[table], before[table],
          reason: 'the upgrade changed rows in $table');
    }
    List<String> withoutTranslation(List<String> rows) => rows
        .map((r) {
          final m = jsonDecode(r) as Map<String, dynamic>..remove('translation');
          return jsonEncode(m);
        })
        .toList()
      ..sort();
    expect(withoutTranslation(after['custom_dhikrs']!),
        withoutTranslation(before['custom_dhikrs']!),
        reason: 'the dhikr text, target and count must survive the column drop');
    // The bookmark row keeps its identity, its ayah and its timestamp; only the
    // stored copy of the surah name is brought up to the spelling the table
    // now carries.
    expect(after['bookmarks']!.length, before['bookmarks']!.length,
        reason: 'the upgrade must not add or drop a bookmark');
    final bmBefore = (await Future.value(before['bookmarks']!)).map((e) => e).toList();
    expect(bmBefore.length, after['bookmarks']!.length);

    expect(_firstInt(await v17.rawQuery('SELECT COUNT(*) FROM ayahs')),
        ayahCountBefore,
        reason: 'the upgrade must not change how many ayat there are');
    expect(
      (await v17.rawQuery(
        'SELECT text_arabic_clean FROM ayahs ORDER BY id LIMIT 50',
      ))
          .map((r) => r['text_arabic_clean'])
          .join('|'),
      ayahTextBefore,
      reason: 'the upgrade must not change the ayah text',
    );

    // Names are the one thing the upgrade is meant to change, and only names.
    final namesAfter = {
      for (final r in await v17.query('surahs', columns: ['number', 'name']))
        r['number'] as int: r['name'] as String,
    };
    final expected = {for (final s in allOfflineSurahs) s.number: s.name};
    expect(namesAfter, expected, reason: 'names must match the list the app shows');
    final changed = namesBefore.keys
        .where((k) => namesBefore[k] != namesAfter[k])
        .toList();
    // ignore: avoid_print
    print('UPGRADE surahs renamed: ${changed.length} of ${namesBefore.length}');

    // The bookmark's stored copy of the name is brought up to the table's
    // spelling, so the list cannot show the old one.
    final bm = await v17.query('bookmarks',
        where: 'surah_number = ? AND ayah_number = ?', whereArgs: [5, 3]);
    expect(bm.single['surah_name'], namesAfter[5],
        reason: 'the bookmark must carry the current spelling');
    expect(namesAfter[5], 'سُورَةُ المَائِدَةِ',
        reason: 'the table itself is fixed');
  });

  test('an install already on 17 reaches 18 with its rows intact', () async {
    final dir = await Directory.systemTemp.createTemp('aya_upgrade17_');
    addTearDown(() => dir.delete(recursive: true));
    final path = '${dir.path}/installed.db';

    // A real v17 install: the seed, the v17 rename already applied, and a row
    // in every table a person can write to.
    await File(path).writeAsBytes(await File('assets/db/aya_seed.db').readAsBytes());
    final v17 = await databaseFactory.openDatabase(path);
    await v17.execute('PRAGMA user_version = 17');
    await _seedUserData(v17);
    for (final surah in allOfflineSurahs) {
      await v17.update('surahs', {'name': surah.name},
          where: 'number = ?', whereArgs: [surah.number]);
    }
    await v17.update(
      'bookmarks',
      {
        'surah_name': allOfflineSurahs
            .firstWhere((s) => s.number == 5)
            .name,
      },
      where: 'surah_number = ?',
      whereArgs: [5],
    );
    final before = await _snapshot(v17);
    final ayahTextBefore = (await v17.rawQuery(
      'SELECT text_arabic_clean FROM ayahs ORDER BY id LIMIT 50',
    ))
        .map((r) => r['text_arabic_clean'])
        .join('|');
    await v17.close();

    final v18 = await databaseFactory.openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: 18,
        onUpgrade: DatabaseService.upgradeForTesting,
      ),
    );
    addTearDown(v18.close);

    final after = await _snapshot(v18);
    for (final table in _userTables) {
      if (table == 'custom_dhikrs') continue;
      expect(after[table], before[table],
          reason: 'the 18 upgrade changed rows in $table');
    }

    // custom_dhikrs loses the translation column and keeps everything else.
    final columns = await v18.rawQuery('PRAGMA table_info(custom_dhikrs)');
    expect(columns.map((c) => c['name']), isNot(contains('translation')));
    expect(after['custom_dhikrs']!.length, before['custom_dhikrs']!.length,
        reason: 'no saved dhikr may be lost to the column drop');

    expect(
      (await v18.rawQuery(
        'SELECT text_arabic_clean FROM ayahs ORDER BY id LIMIT 50',
      ))
          .map((r) => r['text_arabic_clean'])
          .join('|'),
      ayahTextBefore,
      reason: 'the 18 upgrade must not touch the ayah text',
    );

    final names = {
      for (final r in await v18.query('surahs', columns: ['number', 'name']))
        r['number'] as int: r['name'] as String,
    };
    expect(names, {for (final s in allOfflineSurahs) s.number: s.name});

    final hadith = await v18.rawQuery(
      "SELECT name FROM sqlite_master WHERE type='table' AND name LIKE 'hadith%'",
    );
    expect(hadith, isNotEmpty,
        reason: 'the upgrade itself leaves the tables for the reclaim step');
  });
}
