import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// The reader draws its mushaf text from assets/db/aya_seed.db, and no other
/// test reads a verse. A stray edit, or a re-export that re-normalises the King
/// Fahd marks, would change what every reader sees without failing anything
/// else, so the whole corpus is pinned here against
/// test/fixtures/mushaf_reference.json, which was generated once from the seed
/// and ships alongside this test rather than being fetched.
String _digest(Iterable<String> verses) =>
    sha256.convert(utf8.encode(verses.join('\n'))).toString();

void main() {
  setUpAll(sqfliteFfiInit);

  test('the seed mushaf text matches the reference for all 6,236 ayat',
      () async {
    final reference = jsonDecode(
      File('test/fixtures/mushaf_reference.json').readAsStringSync(),
    ) as Map<String, dynamic>;
    final meta = reference['meta'] as Map<String, dynamic>;
    final expectedAyat = meta['ayat'] as int;

    final seed = File('assets/db/aya_seed.db');
    expect(seed.existsSync(), isTrue,
        reason: 'the seed database must ship in assets/db');

    final db = await databaseFactoryFfi.openDatabase(
      seed.absolute.path,
      options: OpenDatabaseOptions(readOnly: true),
    );
    addTearDown(() => db.close());

    final rows = await db.query(
      'ayahs',
      columns: ['surah_number', 'ayah_number', 'text_arabic'],
      orderBy: 'surah_number ASC, ayah_number ASC',
    );
    expect(rows.length, expectedAyat,
        reason: 'the seed must carry $expectedAyat ayat');

    final bySurah = <int, List<String>>{};
    final all = <String>[];
    for (final row in rows) {
      final text = row['text_arabic'] as String;
      bySurah
          .putIfAbsent(row['surah_number'] as int, () => <String>[])
          .add(text);
      all.add(text);
    }

    expect(
      bySurah.keys.toList()..sort(),
      List<int>.generate(114, (i) => i + 1),
      reason: 'all 114 surahs must be present',
    );

    final expectedSurahs = reference['surahs'] as Map<String, dynamic>;
    for (final entry in bySurah.entries) {
      expect(_digest(entry.value), expectedSurahs['${entry.key}'],
          reason: 'surah ${entry.key} no longer matches the reference');
    }
    expect(_digest(all), reference['total'],
        reason: 'the corpus as a whole no longer matches the reference');
  });
}
