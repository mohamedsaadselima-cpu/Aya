// Every Quranic passage in the adhkar must be the mushaf's own text, byte for
// byte. The copies are hand-carried into azkar_data.dart, so a character can
// drift from the seed row they quote without anything else noticing: that is
// how m1, e1, sw6 and three ayahs of sw4 lost a tatweel and still read
// correctly. This test is what makes that class of drift fail the suite.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:unorm_dart/unorm_dart.dart' as unorm;

import 'package:aya_app/services/azkar_ayah_numbers.dart';
import 'package:aya_app/services/azkar_data.dart';
import 'package:aya_app/theme/aya_design.dart';

const String _ayahMark = '\u06DD';

/// Trailing parentheticals and sentence punctuation sit after the ayah in a
/// few cards ("(ثلاثَ مرَّاتٍ)."). They are not Quran text and are stripped
/// before asking whether the segment ends with its ayah.
/// Unicode NFC. The seed was never normalised, so a row and a copy of it can
/// carry the same marks in different byte order: fatha is combining class 30
/// and shadda is 33, so canonical order puts the fatha first, and the seed
/// holds the other order in places. NFC brings both sides to the same form
/// without changing a single mark, a single letter or the reading.
String _nfc(String text) => unorm.nfc(text);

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
          final rowNfc = _nfc(row);
          final segmentNfc = _nfc(segment);

          if (segmentNfc.contains(rowNfc)) {
            // The whole ayah is quoted, exactly as the seed holds it.
            continue;
          }
          // A quoted fragment (a du'a card carries the end of 43:13). The
          // segment must still end with a long byte-identical tail of the row,
          // so a changed character anywhere near it shrinks the overlap and
          // fails here.
          var overlap = 0;
          while (overlap < segmentNfc.length &&
              overlap < rowNfc.length &&
              segmentNfc[segmentNfc.length - 1 - overlap] ==
                  rowNfc[rowNfc.length - 1 - overlap]) {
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
            _nfc(_stripTrailingComment(segments[i])).endsWith(_nfc(row)),
            isTrue,
            reason: '${item.id} mark $i draws $drawn but does not end that ayah',
          );
        }
      }
    }
    expect(checkedMarks, 62, reason: 'the adhkar carry 62 end-of-ayah marks');
  });

  // The face predicate is a font rule, not a Quran detector: it fires on any
  // Uthmani-only mark, so it also flags du'a text that carries one. Nothing
  // here is keyed on an item id except the partial quotes, which are named
  // because a partial is a decision, not a category.
  const Map<String, String> partialQuotes = <String, String>{
    'pd3': 'quotes the first half of 71:28 and stops mid-ayah by design',
  };

  test('every Quranic passage without marks quotes its seed row byte for byte',
      () {
    final checked = <String>[];
    final partialsSeen = <String>{};
    final dua = <String>[];
    for (final category in AzkarData.allCategories) {
      for (final item in category) {
        if (item.arabic.contains(_ayahMark)) continue;
        if (!Aya.isQuranic(item.arabic)) continue;
        checked.add(item.id);
        final quoted = _nfc(_stripTrailingComment(item.arabic));

        // A whole ayah inside the text (Ayat al-Kursi, after the isti'adha),
        // or the text as the tail of one (the 9:129 and 21:87 copies).
        final exact = rowTextsByLengthDesc.any(
          (row) => _nfc(item.arabic).contains(_nfc(row)) ||
              _nfc(row).endsWith(quoted),
        );
        if (exact) continue;

        final partial = partialQuotes[item.id];
        if (partial != null) {
          partialsSeen.add(item.id);
          final prefix = rowTextsByLengthDesc.any(
            (row) => _nfc(row).startsWith(quoted),
          );
          expect(prefix, isTrue, reason: '${item.id} ($partial) is no longer a '
              'byte-identical opening of the ayah it quotes');
          continue;
        }

        // Not a verse copy: du'a text that merely carries an Uthmani mark. The
        // claim is that it quotes no ending of any ayah, so it is checked as a
        // fact about the text, not waved through: the longest run of characters
        // it shares with the end of any ayah must stay short.
        var longestTail = 0;
        for (final row in rowTextsByLengthDesc) {
          final rowNfc = _nfc(row);
          var k = 0;
          while (k < quoted.length &&
              k < rowNfc.length &&
              quoted[quoted.length - 1 - k] == rowNfc[rowNfc.length - 1 - k]) {
            k++;
          }
          if (k > longestTail) longestTail = k;
        }
        expect(
          longestTail,
          lessThan(60),
          reason: '${item.id} is not a du\'a after all: it shares '
              '$longestTail trailing characters with an ayah, which is long '
              'enough to be a verse copy and must be checked as one',
        );
        dua.add(item.id);
      }
    }
    // Ayat al-Kursi, carried by four cards.
    expect(checked, containsAll(<String>['m1', 'e1', 'p7', 'sw6']));
    expect(partialsSeen, partialQuotes.keys.toSet());
    expect(dua, isNotEmpty);
  });
}
