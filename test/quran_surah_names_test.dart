import 'dart:io';

import 'package:aya_app/models/offline_surahs.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// The surah list and the reader header read names from the shipped database,
/// and the download and audio screens read them from allOfflineSurahs. One name
/// spelled two ways is what a reader sees as a mistake, so this test holds the
/// two lists to the same spelling, character for character.
void main() {
  setUpAll(sqfliteFfiInit);

  late Map<int, String> shipped;

  setUp(() async {
    final db = await databaseFactoryFfi.openDatabase(
      File('assets/db/aya_seed.db').absolute.path,
      options: OpenDatabaseOptions(readOnly: true),
    );
    final rows = await db.query('surahs', columns: ['number', 'name']);
    await db.close();
    shipped = <int, String>{
      for (final row in rows) row['number'] as int: row['name'] as String,
    };
  });

  test('the list and the database spell all 114 names the same way', () {
    expect(shipped.length, 114);
    expect(allOfflineSurahs.length, 114);

    for (final surah in allOfflineSurahs) {
      expect(shipped[surah.number], surah.name,
          reason: 'surah ${surah.number} is spelled differently in the two '
              'lists');
    }
  });

  test('al-Fatiha carries the alef wasla in both lists', () {
    expect(shipped[1], contains('\u0671'),
        reason: 'the database name must carry the alef wasla the list has');
    expect(
      allOfflineSurahs.firstWhere((s) => s.number == 1).name,
      contains('\u0671'),
    );
  });

  test('al-Maida carries no kashida in either list', () {
    expect(shipped[5], isNot(contains('\u0640')),
        reason: 'a kashida inside the word is a typographic artefact, not part '
            'of the name');
    expect(
      allOfflineSurahs.firstWhere((s) => s.number == 5).name,
      isNot(contains('\u0640')),
    );
  });
}
