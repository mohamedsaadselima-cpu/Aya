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

/// Every place a verse or a dhikr can leave the app.
const _sharingFiles = <String>[
  'lib/screens/surah_reader/surah_reader_actions.dart',
  'lib/screens/azkar_screen.dart',
];

/// Calls that hand text out without the tanwin helper, each with the reason it
/// is safe to leave raw. Keyed by `path|the call line as written`, so a
/// reformat or a new call cannot quietly inherit an entry: it has to be added
/// again, on purpose.
const _rawCallAllowlist = <String, String>{};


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

  test('every clipboard and share call is covered by the tanwin helper', () {
    // A proximity rule, deliberately dumb: the helper has to be named within
    // twelve lines of the call, which is the span in which every one of these
    // calls builds its argument. Nothing is parsed and no data flow is
    // inferred, so the rule cannot be talked out of a call it does not
    // understand. A call that genuinely must hand out raw text goes in
    // _rawCallAllowlist with its reason, and the failure below then names it by
    // file and line instead of guessing.
    final offenders = <String>[];
    for (final path in _sharingFiles) {
      final lines = File(path).readAsLinesSync();
      for (var i = 0; i < lines.length; i++) {
        final line = lines[i];
        final isCall =
            line.contains('Clipboard.setData') || line.contains('ShareParams(');
        if (!isCall) continue;
        final from = i - 12 < 0 ? 0 : i - 12;
        final to = i + 13 > lines.length ? lines.length : i + 13;
        final window = lines.sublist(from, to).join('\n');
        final covered = window.contains('normaliseQuranicMarksForSharing') ||
            window.contains('copyAyahToClipboard');
        if (covered) continue;
        if (_rawCallAllowlist.containsKey('$path|${line.trim()}')) continue;
        offenders.add('$path:${i + 1}  ${line.trim()}');
      }
    }
    expect(
      offenders,
      isEmpty,
      reason: 'these calls hand text out without the tanwin helper:\n'
          '${offenders.join('\n')}',
    );
  });
}
