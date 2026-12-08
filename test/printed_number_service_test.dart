import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:aya_app/services/printed_number_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<Map<String, List<int?>>> loadAll() async {
    final out = <String, List<int?>>{};
    for (final bookId in PrintedNumberService.printedBooks) {
      final raw =
          await rootBundle.loadString(PrintedNumberService.assetPath(bookId));
      out[bookId] = (jsonDecode(raw) as List)
          .map((e) => e == null ? null : (e as num).toInt())
          .toList(growable: false);
    }
    return out;
  }

  test('every non-null mapping resolves to the bundled value', () async {
    await PrintedNumberService.instance.ensureLoaded();
    final all = await loadAll();
    expect(all.length, PrintedNumberService.printedBooks.length);

    for (final entry in all.entries) {
      final bookId = entry.key;
      final list = entry.value;
      var checked = 0;
      for (var i = 0; i < list.length; i++) {
        final expected = list[i];
        if (expected == null) continue;
        expect(
          PrintedNumberService.instance.printedFor(bookId, i + 1),
          expected,
          reason: '$bookId record ${i + 1}',
        );
        checked++;
      }
      expect(checked, greaterThan(0), reason: '$bookId has no mapping at all');
    }
  });

  test('a null mapping renders no number instead of the app number', () async {
    await PrintedNumberService.instance.ensureLoaded();
    final all = await loadAll();

    var found = 0;
    for (final entry in all.entries) {
      final bookId = entry.key;
      for (var i = 0; i < entry.value.length; i++) {
        if (entry.value[i] != null) continue;
        found++;
        final label = PrintedNumberService.labelFor(
          bookId: bookId,
          appNumber: i + 1,
          isArabic: true,
        );
        expect(RegExp(r'\d').hasMatch(label), isFalse,
            reason: '$bookId record ${i + 1} rendered "$label"');
        if (found >= 25) break;
      }
      if (found >= 25) break;
    }
    expect(found, greaterThan(0), reason: 'no null mapping found to test');
  });

  test('a mapped record renders its printed number', () async {
    await PrintedNumberService.instance.ensureLoaded();
    expect(
      PrintedNumberService.labelFor(
          bookId: 'bukhari', appNumber: 273, isArabic: true),
      'حديث 274',
    );
    expect(
      PrintedNumberService.labelFor(
          bookId: 'bukhari', appNumber: 7277, isArabic: false),
      'Hadith 7563',
    );
  });

  test('muslim renders no number', () async {
    await PrintedNumberService.instance.ensureLoaded();
    for (final n in [1, 100, 3684, 7368]) {
      final label = PrintedNumberService.labelFor(
          bookId: 'muslim', appNumber: n, isArabic: true);
      expect(RegExp(r'\d').hasMatch(label), isFalse, reason: 'muslim $n');
    }
  });

  test('riyad mapping is the printed rotation', () async {
    await PrintedNumberService.instance.ensureLoaded();
    expect(
      PrintedNumberService.labelFor(
          bookId: 'riyadussalihin', appNumber: 1, isArabic: true),
      'حديث 680',
    );
    expect(
      PrintedNumberService.labelFor(
          bookId: 'riyadussalihin', appNumber: 1218, isArabic: true),
      'حديث 1',
    );
    expect(
      PrintedNumberService.labelFor(
          bookId: 'riyadussalihin', appNumber: 1896, isArabic: true),
      'حديث 679',
    );
  });

  test('a book with no mapping keeps the app number', () async {
    await PrintedNumberService.instance.ensureLoaded();
    expect(
      PrintedNumberService.labelFor(
          bookId: 'mishkat', appNumber: 42, isArabic: true),
      'حديث 42',
    );
    expect(
      PrintedNumberService.labelFor(
          bookId: 'shamail', appNumber: 7, isArabic: false),
      'Hadith 7',
    );
  });
}
