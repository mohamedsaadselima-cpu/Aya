// Every Quranic passage in the adhkar must be the mushaf's own text, byte for
// byte. The copies are hand-carried into azkar_data.dart, so a character can
// drift from the seed row they quote without anything else noticing: that is
// how m1, e1, sw6 and three ayahs of sw4 lost a tatweel and still read
// correctly. This test is what makes that class of drift fail the suite.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:aya_app/services/azkar_ayah_numbers.dart';
import 'package:aya_app/services/azkar_data.dart';
import 'package:aya_app/theme/aya_design.dart';

const String _ayahMark = '\u06DD';

/// Trailing parentheticals and sentence punctuation sit after the ayah in a
/// few cards ("(ثلاثَ مرَّاتٍ)."). They are not Quran text and are stripped
/// before asking whether the segment ends with its ayah.
/// Removes U+0651 SHADDA. Two copies of the same words whose only difference is
/// where the shadda sits compare equal once it is gone.
String _withoutShadda(String text) => text.replaceAll('\u0651', '');

String _stripTrailingComment(String segment) {
  var x = segment.trim();
  final comment = RegExp(r'\s*\([^()]*\)\s*[.،:]?\s*$');
  while (true) {
    final y = x.replaceFirst(comment, '');
    if (y == x) break;
    x = y;
  }
  return x.replaceFirst(RegExp(r'[.،:\s]+$'), '').trim();
}

void main() {
  sqfliteFfiInit();

  late Map<String, String> rowText; // 'surah:ayah' -> text
  late List<String> rowTextsByLengthDesc;

  setUpAll(() async {
    final db = await databaseFactoryFfi.openDatabase(
      File('assets/db/aya_seed.db').absolute.path,
      options: OpenDatabaseOptions(readOnly: true),
    );
    final rows = await db.query('ayahs');
    rowText = <String, String>{
      for (final r in rows)
        '${r['surah_number']}:${r['ayah_number']}':
            (r['text_arabic'] as String).trim(),
    };
    rowTextsByLengthDesc = rowText.values.toList()
      ..sort((a, b) => b.length.compareTo(a.length));
    await db.close();
  });

  test('every marked passage quotes its seed row byte for byte', () {
    var checkedMarks = 0;
    for (final category in AzkarData.allCategories) {
      for (final item in category) {
        final marks = _ayahMark.allMatches(item.arabic).length;
        if (marks == 0) continue;

        final segments = item.arabic.split(_ayahMark);
        expect(segments.length, marks + 1, reason: '${item.id}: split');

        final numbers = kAzkarAyahNumbers[item.id];
        final sources = kAzkarAyahSources[item.id];
        expect(numbers, isNotNull, reason: '${item.id}: no number table');
        expect(sources, isNotNull, reason: '${item.id}: no source table');
        expect(numbers!.length, marks, reason: '${item.id}: numbers length');
        expect(sources!.length, marks, reason: '${item.id}: sources length');

        for (var i = 0; i < marks; i++) {
          checkedMarks++;
          final segment = segments[i].trim();
          final source = sources[i];
          expect(source, isNotNull, reason: '${item.id} mark $i: no source row');

          final row = rowText[source]!;
          expect(row, isNotNull, reason: '${item.id} mark $i: $source missing');

          if (segment.contains(row)) {
            // The whole ayah is quoted, exactly as the seed holds it.
            continue;
          }
          // A quoted fragment (a du'a card carries the end of 43:13). The
          // segment must still end with a long byte-identical tail of the row,
          // so a changed character anywhere near it shrinks the overlap and
          // fails here.
          var overlap = 0;
          while (overlap < segment.length &&
              overlap < row.length &&
              segment[segment.length - 1 - overlap] ==
                  row[row.length - 1 - overlap]) {
            overlap++;
          }
          expect(
            overlap >= 60,
            isTrue,
            reason: '${item.id} mark $i quotes $source but only $overlap '
                'trailing characters match the seed',
          );
        }

        for (var i = 0; i < marks; i++) {
          final drawn = numbers[i];
          if (drawn == null) continue;
          final row = rowText[sources[i]]!;
          // A number is only drawn where the mark really ends that ayah.
          expect(
            _stripTrailingComment(segments[i]).endsWith(row),
            isTrue,
            reason: '${item.id} mark $i draws $drawn but does not end that ayah',
          );
        }
      }
    }
    expect(checkedMarks, 62, reason: 'the adhkar carry 62 end-of-ayah marks');
  });

  // The face predicate is a font rule, not a Quran detector: it fires on any
  // Uthmani-only mark. These six items are the ones it flags that are not a
  // whole ayah from the seed. Each is listed with its reason, and the set is
  // asserted below, so a seventh cannot appear quietly.
  const Map<String, String> unmarkedExceptions = <String, String>{
    'cl5': 'quotes the end of 21:87; differs from the row only in where U+0651 '
        'SHADDA sits among the marks of the same letter',
    'e9': 'quotes the end of 9:129; same shadda-order difference',
    'm9': 'quotes the end of 9:129; same shadda-order difference',
    'pd3': 'quotes the first half of 71:28 and stops mid-ayah, so no whole row '
        'is present',
    'rn3': 'a dhikr sentence in plain Arabic that carries one Uthmani mark; it '
        'is not a verse and has no seed row',
    'ss39': 'a prostration duaa in plain Arabic that carries one Uthmani mark; '
        'it is not a verse and has no seed row',
  };

  test('every Quranic passage without marks quotes its seed row byte for byte',
      () {
    final checked = <String>[];
    final neededException = <String>{};
    for (final category in AzkarData.allCategories) {
      for (final item in category) {
        if (item.arabic.contains(_ayahMark)) continue;
        if (!Aya.isQuranic(item.arabic)) continue;
        checked.add(item.id);
        final quoted = _stripTrailingComment(item.arabic);
        // Either a whole ayah sits in the text (Ayat al-Kursi, after the
        // isti'adha), or the text is the tail of one (m9 and the two 9:129
        // copies), and both must be byte-identical to the row.
        final exact = rowTextsByLengthDesc.any(
          (row) => item.arabic.contains(row) || row.endsWith(quoted),
        );
        if (exact) continue;
        neededException.add(item.id);
        expect(
          unmarkedExceptions.containsKey(item.id),
          isTrue,
          reason: '${item.id} carries Uthmani text that no ayah row holds '
              'byte for byte, and it is not a recorded exception',
        );
      }
    }
    // Ayat al-Kursi, carried by four cards.
    expect(checked, containsAll(<String>['m1', 'e1', 'p7', 'sw6']));
    expect(neededException, unmarkedExceptions.keys.toSet());
  });
}
