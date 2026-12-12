import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:aya_app/services/azkar_data.dart';
import 'package:aya_app/theme/aya_design.dart';

/// The adhkar that are Quran: their text carries an Uthmani-only marker.
///
/// sw16 is not here: it is the instruction to recite Alif Lam Mim Tanzil and
/// Tabarak, not a verse, and it only matched the old marker set through the
/// U+0653 in its الٓمٓ.
const Set<String> kQuranicIds = <String>{
  'm1', 'm2', 'm9',
  'e1', 'e2', 'e9',
  'p7', 'p8',
  'ss39',
  // The eight verse items copied byte-exact from the seed mushaf: they carry
  // its U+06E1 and U+0671, so they are on the mushaf face.
  'ss18', 'ss21', 'ss22', 'ss47', 'ss49',
  'd41', 'd42', 'd67',
  'sw4', 'sw5', 'sw6', 'sw7',
  'rn3', 'cl5', 'cl9',
  'pr3',
  'pd1', 'pd2', 'pd3', 'pd14', 'pd15',
  // pr5's words are Qur'an 23:97-98, copied from the seed mushaf, so it is on
  // the mushaf face. ss5 and d68 carried a verse inside a longer card; both
  // now hold only the words to say, so they left this set.
  'pr5',
};

void main() {
  test('no screen names a face with a raw Amiri literal', () {
    final offenders = <String>[];
    for (final entity in Directory('lib').listSync(recursive: true)) {
      if (entity is! File || !entity.path.endsWith('.dart')) continue;
      final path = entity.path.replaceAll('\\', '/');
      if (path.endsWith('theme/aya_design.dart')) continue;
      // The one allowed raw literal: the splash wordmark, which draws «الندى»
      // with no harakat. It is currently written as Aya.displayFamily, so the
      // allowance is unused, and any other literal fails here.
      final allowed = path.endsWith('screens/splash_screen.dart');
      final lines = entity.readAsLinesSync();
      for (var i = 0; i < lines.length; i++) {
        final code = lines[i].split('//').first;
        if (code.contains("'Amiri'") && !(allowed && i + 1 == 209)) {
          offenders.add('$path:${i + 1}');
        }
      }
    }
    expect(
      offenders,
      isEmpty,
      reason: 'Amiri floats its harakat and must only be named by the token in '
          'aya_design.dart. Use Aya.scripture(), Aya.quran() or '
          'Aya.displayFamily. Offenders: $offenders',
    );
  });

  test('isQuranic is true for exactly the Quranic adhkar and no others', () {
    final matched = <String>{};
    var total = 0;
    for (final category in AzkarData.allCategories) {
      for (final item in category) {
        total++;
        if (Aya.isQuranic(item.arabic)) matched.add(item.id);
      }
    }
    expect(total, 290, reason: "the adhkar corpus changed size");
    expect(matched, kQuranicIds);
  });

  test('the mushaf branch never asks for bold', () {
    const bold = TextStyle(fontWeight: FontWeight.bold);
    // Alef wasla, U+0671: a verse.
    const verse = '\u0623\u064e\u0639\u064f\u0648\u0630\u064f \u0671\u0644\u0644\u064e\u0651\u0647\u0650';
    // A plain du'a opening, no Uthmani-only marker.
    const dua = '\u0623\u064e\u0639\u064f\u0648\u0630\u064f \u0628\u0650\u0627\u0644\u0644\u064e\u0651\u0647\u0650';

    final quranic = Aya.scripture(verse, bold);
    expect(quranic.fontFamily, Aya.mushafFamily);
    expect(quranic.fontFamilyFallback, <String>[Aya.naskhFamily]);
    expect(quranic.fontWeight, isNot(FontWeight.bold),
        reason: 'the King Fahd face ships one weight; bold would be synthesised '
            'over the QPC marks');

    final duaa = Aya.scripture(dua, bold);
    expect(duaa.fontFamily, Aya.scriptureFamily);
    expect(duaa.fontWeight, FontWeight.bold);

    // English keeps inheriting.
    expect(Aya.scripture(verse, bold, isArabic: false).fontFamily, isNull);

    // The explicit mushaf entry point obeys the same rule.
    expect(Aya.quran(bold).fontFamily, Aya.mushafFamily);
    expect(Aya.quran(bold).fontWeight, isNot(FontWeight.bold));

    // Every ayah entry point refuses bold, not only the ones that take the
    // text: ayahStyle is what the fiqh evidence cards call.
    expect(Aya.ayahStyle(15, fontWeight: FontWeight.bold).fontWeight,
        FontWeight.normal,
        reason: 'the King Fahd face has one weight; a bold request is '
            'synthesised over the QPC marks');
    expect(Aya.ayahStyle(15, fontWeight: FontWeight.bold).fontFamily,
        Aya.mushafFamily);

    // The scripture tokens agree with the helper.
    expect(Aya.dhikr.fontFamily, Aya.scriptureFamily);
    expect(Aya.hadith.fontFamily, Aya.scriptureFamily);
  });
}
