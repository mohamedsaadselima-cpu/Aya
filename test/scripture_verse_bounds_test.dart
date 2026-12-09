import 'dart:io';
import 'dart:math' as math;

import 'package:aya_app/services/azkar_data.dart';
import 'package:aya_app/theme/aya_design.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// A stored Quranic string has to stop where the mushaf's verse stops.
///
/// Two cards had drifted past that point. p7 carried the occasion of the
/// recitation glued to the end of Ayat al-Kursi, and p8 carried the same kind
/// of phrase after the last ayah of the three surahs. Neither phrase is a
/// letter of the Quran, and the mushaf is the only authority for where a verse
/// ends, so these tests read the seed directly and hold the cards on the
/// Quranic face to it.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();

  Database? db;
  late Map<String, String> ayahText;
  late Map<String, String> ayahLetters;
  late Set<String> seedLastWords;

  bool isLetter(int c) => c >= 0x0621 && c <= 0x064A;

  bool isMark(int c) =>
      (c >= 0x0610 && c <= 0x061A) ||
      (c >= 0x064B && c <= 0x065F) ||
      (c >= 0x06D6 && c <= 0x06ED) ||
      (c >= 0x08D3 && c <= 0x08FF) ||
      c == 0x0640;

  int fold(int c) => switch (c) {
        0x0670 || 0x0671 || 0x0623 || 0x0625 || 0x0622 => 0x0627,
        0x0649 => 0x064A,
        _ => c,
      };

  /// Letters only, with a map back to where each letter sits in [text], so a
  /// match on letters can be looked up in the string the reader sees.
  ({String letters, List<int> map}) lettersOf(String text) {
    final out = StringBuffer();
    final map = <int>[];
    for (var i = 0; i < text.length; i++) {
      final c = text.codeUnitAt(i);
      if (isMark(c)) continue;
      out.writeCharCode(fold(c));
      map.add(i);
    }
    return (letters: out.toString(), map: map);
  }

  String lastWord(String text) {
    final words = lettersOf(text).letters.split(RegExp(r'\s+'));
    if (words.isEmpty) return '';
    return words.last.replaceAll(RegExp(r'[^\u0621-\u064A]'), '');
  }

  /// What follows the last complete verse in the card, when a word is glued
  /// straight onto it. Null when the card is clean.
  ///
  /// A card may quote part of an ayah, as pd3 does with the du'a part of 71:28,
  /// and then there is no verse end to police. A card may also follow a verse
  /// with a note in parentheses, or with a new sentence after a comma or a full
  /// stop. What it may not do is run a word straight on from the verse's last
  /// letter, because that reads as part of the Quran.
  String? gluedAfterVerse(String text) {
    var core = text;
    for (final open in const ['(', '[']) {
      final at = core.indexOf(open);
      if (at != -1) core = core.substring(0, at);
    }
    final stripped = lettersOf(core);
    final letters = stripped.letters;
    var bestEnd = -1;
    var bestRef = '';
    for (final entry in ayahLetters.entries) {
      final ayah = entry.value;
      var from = 0;
      while (true) {
        final at = letters.indexOf(ayah, from);
        if (at == -1) break;
        from = at + 1;
        final beforeOk = at == 0 || !isLetter(letters.codeUnitAt(at - 1));
        final after = at + ayah.length;
        final afterOk =
            after == letters.length || !isLetter(letters.codeUnitAt(after));
        if (beforeOk && afterOk && after > bestEnd) {
          bestEnd = after;
          bestRef = entry.key;
        }
      }
    }
    if (bestEnd == -1) return null;
    var k = stripped.map[bestEnd - 1] + 1;
    while (k < core.length) {
      final c = core.codeUnitAt(k);
      if (c == 0x20 || c == 0x09 || c == 0x0A || isMark(c)) {
        k++;
        continue;
      }
      break;
    }
    if (k >= core.length) return null;
    if (!isLetter(core.codeUnitAt(k))) return null;
    final tail = core.substring(k, math.min(k + 24, core.length));
    return 'runs straight on after $bestRef with «$tail»';
  }

  AzkarItem item(String id) {
    for (final category in AzkarData.allCategories) {
      for (final entry in category) {
        if (entry.id == id) return entry;
      }
    }
    throw StateError('no adhkar item $id');
  }

  setUpAll(() async {
    db = await databaseFactoryFfi.openDatabase(
        File('assets/db/aya_seed.db').absolute.path,
        options: OpenDatabaseOptions(readOnly: true));
    final rows = await db!.query('ayahs',
        columns: ['surah_number', 'ayah_number', 'text_arabic']);
    ayahText = <String, String>{
      for (final row in rows)
        '${row['surah_number']}:${row['ayah_number']}':
            row['text_arabic'] as String,
    };
    ayahLetters = <String, String>{
      for (final entry in ayahText.entries)
        entry.key: lettersOf(entry.value).letters,
    };
    seedLastWords = <String>{
      for (final text in ayahText.values) lastWord(text),
    }..remove('');
  });

  tearDownAll(() async {
    await db?.close();
  });

  test('the seed is readable and every ayah has a last word', () {
    expect(ayahText.length, 6236);
    expect(seedLastWords.length, greaterThan(1000));
  });

  test('p7 is the seed own Ayat al-Kursi, byte for byte', () {
    expect(
      item('p7').arabic,
      ayahText['2:255'],
      reason: 'p7 is a Quranic string and nothing else: no occasion, no added '
          'word, and no retyped letter. The value comes from the seed.',
    );
  });

  test('p8 is the seed own three surahs, byte for byte', () {
    // The card joins the surahs the way Hisn al-Muslim prints them: the
    // basmala before each one, an ayah separator between the ayahs, and a comma
    // between the surahs. Every word of it comes from the seed.
    final basmala = ayahText['1:1']!;
    String surah(int number, int ayahs) => List<String>.generate(
        ayahs, (index) => ayahText['$number:${index + 1}']!).join(' \u06DD ');
    final expected = '$basmala ${surah(112, 4)}\u060C '
        '$basmala ${surah(113, 5)}\u060C '
        '$basmala ${surah(114, 6)}';
    expect(
      item('p8').arabic,
      expected,
      reason: 'p8 ends at the last verse of the last surah. The occasion it '
          'was written for belongs in the note, not inside the Quran.',
    );
  });

  test('no word is glued onto the end of a verse in a Quranic string', () {
    final offenders = <String>[];
    for (final category in AzkarData.allCategories) {
      for (final entry in category) {
        if (!Aya.isQuranic(entry.arabic)) continue;
        final glued = gluedAfterVerse(entry.arabic);
        if (glued != null) offenders.add('${entry.id}: $glued');
      }
    }
    expect(offenders, isEmpty,
        reason: 'A Quranic card carries words the mushaf does not have at that '
            'place, reading as part of the verse: $offenders');
  });
}
