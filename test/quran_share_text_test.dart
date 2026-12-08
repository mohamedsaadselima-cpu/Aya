import 'dart:io';

import 'package:aya_app/utils/quran_share_text.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// A copy or a share leaves the app in another app's font, and the stored
/// mushaf uses the Quranic open tanwin (U+08F0-U+08F2), which lives in Arabic
/// Extended-A and is missing from many of those fonts. These tests pin what
/// the copy and share path does to a verse: the three open tanwin become the
/// standard tanwin, and nothing else moves.
final _openTanwin = RegExp('[\u08F0\u08F1\u08F2]');
final _marks = RegExp(r'\p{Mn}', unicode: true);

String _lettersOnly(String text) => text.replaceAll(_marks, '');

void main() {
  setUpAll(sqfliteFfiInit);

  test('the Quranic open tanwin become the standard tanwin', () {
    const open = 'قُلْ هُوَ ٱللَّهُ أَحَدٌ\u08F0';
    expect(
      normaliseQuranicMarksForSharing(open),
      'قُلْ هُوَ ٱللَّهُ أَحَدٌ\u064B',
    );
    expect(normaliseQuranicMarksForSharing('\u08F1'), '\u064C');
    expect(normaliseQuranicMarksForSharing('\u08F2'), '\u064D');
    expect(_openTanwin.hasMatch(normaliseQuranicMarksForSharing(open)), isFalse);
  });

  test('every other letter and mark is left exactly as it was', () {
    // sukun, shadda, maddah, hamza above and below, dagger alef, small high
    // dotless khah, small high jeem, and a plain tanwin.
    const untouched = 'بَ\u0652\u0651\u0653\u0654\u0655\u0670\u06E1\u06DA\u064B';
    expect(normaliseQuranicMarksForSharing(untouched), untouched);
  });

  test('all 6,236 ayat keep their letters and lose only the open tanwin',
      () async {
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
    expect(rows.length, 6236);

    var openBefore = 0;
    var standardBefore = 0;
    var standardAfter = 0;
    for (final row in rows) {
      final stored = row['text_arabic'] as String;
      final shared = normaliseQuranicMarksForSharing(stored);
      final where = 'ayah ${row['surah_number']}:${row['ayah_number']}';

      expect(_lettersOnly(shared), _lettersOnly(stored),
          reason: '$where lost or gained a letter on the share path');
      expect(_openTanwin.hasMatch(shared), isFalse,
          reason: '$where still carries an open tanwin when shared');

      openBefore += _openTanwin.allMatches(stored).length;
      standardBefore += RegExp('[\u064B\u064C\u064D]').allMatches(stored).length;
      standardAfter +=
          RegExp('[\u064B\u064C\u064D]').allMatches(shared).length;
    }

    expect(openBefore, greaterThan(0),
        reason: 'the seed is expected to use the open tanwin somewhere');
    expect(standardAfter - standardBefore, openBefore,
        reason: 'each open tanwin should arrive as exactly one standard tanwin');
  });

  test('the copy action puts the standard tanwin on the clipboard', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final written = <String>[];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') {
        written.add((call.arguments as Map)['text'] as String);
      }
      return null;
    });
    addTearDown(() => TestDefaultBinaryMessengerBinding.instance
        .defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, null));

    const verse = 'قُلْ هُوَ ٱللَّهُ أَحَدٌ\u08F0';
    await copyAyahToClipboard(verse);

    expect(written, hasLength(1));
    expect(written.single, 'قُلْ هُوَ ٱللَّهُ أَحَدٌ\u064B');
    expect(_openTanwin.hasMatch(written.single), isFalse);
  });

  test('nothing in the reader sends a verse off the app without the helper',
      () {
    // A refactor that inlines Clipboard.setData or ShareParams with the raw
    // ayah text would slip past the corpus test, so the statements that leave
    // the app are checked here.
    final source = File('lib/screens/surah_reader/surah_reader_actions.dart')
        .readAsStringSync();
    final offenders = <String>[];
    for (final statement in source.split(';')) {
      final carriesVerse =
          statement.contains('ayah.text') || statement.contains('a.text');
      final leavesApp = statement.contains('Clipboard.setData') ||
          statement.contains('ShareParams(');
      if (!carriesVerse || !leavesApp) continue;
      if (statement.contains('normaliseQuranicMarksForSharing') ||
          statement.contains('copyAyahToClipboard')) {
        continue;
      }
      offenders.add(statement.trim().split('\n').first);
    }
    expect(offenders, isEmpty,
        reason: 'these statements hand a verse to another app unnormalised');
  });
}
