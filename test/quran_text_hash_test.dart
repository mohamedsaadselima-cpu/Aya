import 'dart:io';

import 'package:aya_app/services/database_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// The app compares a fingerprint of the whole mushaf against the constant in
/// DatabaseService on every launch, and restores the Quran tables when it does
/// not match. That check is only worth anything if the constant still describes
/// the text that ships, so this test recomputes it from assets/db/aya_seed.db
/// and pins it twice: against the constant, and against the number itself.
///
/// A single changed character anywhere in the 6,236 ayat fails here, and the
/// failure names the constant that has to change with it.
void main() {
  setUpAll(sqfliteFfiInit);

  test('the shipped mushaf still fingerprints to what the app checks', () async {
    final seed = File('assets/db/aya_seed.db');
    expect(seed.existsSync(), isTrue, reason: 'the seed must ship');

    final db = await databaseFactoryFfi.openDatabase(
      seed.absolute.path,
      options: OpenDatabaseOptions(readOnly: true),
    );
    addTearDown(db.close);

    final rows = await db.rawQuery(
      'SELECT text_arabic FROM ayahs ORDER BY global_number',
    );
    expect(rows.length, 6236, reason: 'the mushaf holds 6,236 ayat');

    var hash = 2166136261;
    for (final row in rows) {
      for (final unit in (row['text_arabic'] as String? ?? '').codeUnits) {
        hash = ((hash ^ unit) * 16777619) & 0xFFFFFFFF;
      }
    }

    expect(hash, 1723247578,
        reason: 'the shipped text changed; if that was intended, update '
            '_quranTextHash in DatabaseService and the mushaf fixture in the '
            'same commit');
    expect(hash, DatabaseService.quranTextHash,
        reason: 'the constant the app checks and the shipped text must agree, '
            'or every launch will try to restore the Quran tables');
  });
}
