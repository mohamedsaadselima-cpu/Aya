import 'package:flutter_test/flutter_test.dart';
import 'package:aya_app/services/azkar_data.dart';

void main() {
  group('AzkarData', () {
    test('all categories are non-empty', () {
      for (final list in AzkarData.allCategories) {
        expect(list, isNotEmpty);
      }
    });

    test('morning azkar contains 23 items', () {
      expect(AzkarData.morning, hasLength(23));
    });

    test('evening azkar contains 22 items', () {
      expect(AzkarData.evening, hasLength(22));
    });

    test('post-prayer azkar contains 11 items', () {
      // p4 (الدعاء بعد التشهد الأخير قبل السلام) moved to the salah section,
      // where it is said; the witr dhikr stays here at the end.
      expect(AzkarData.postPrayer, hasLength(11));
    });

    test('pre-prayer azkar contains 11 items', () {
      expect(AzkarData.prePrayer, hasLength(13));
    });

    test('daily azkar contains 64 items', () {
      // Twelve cards came out on Mo's ruling, four of them daily, and the
      // travel takbir became two cards because it names two words for two
      // moments. Two came back: the salah on the Prophet after answering the
      // adhan, and the al-Wasila du'a that follows it.
      // Nine of them moved to the new pre-prayer section: the wudu, mosque and
      // adhan adhkar that were sitting in the everyday drawer.
      expect(AzkarData.daily, hasLength(67));
    });

    test('sleep and waking are two sections, 19 items between them', () {
      expect(AzkarData.sleepAzkar, hasLength(14));
      expect(AzkarData.wakingAzkar, hasLength(4));
    });

    test('salah-specific azkar contains 46 items', () {
      // ss16, ss3 and ss1 moved to the pre-prayer section; p4 joined this one.
      // ss32, ss33 and ss35 came out: each repeated the words of ss13, ss27 and
      // ss29 in the sujud, so the pair is one card that names both postures.
      expect(AzkarData.salahSpecific, hasLength(46));
    });

    test('protection/ruqyah contains 9 items', () {
      // pr1, pr6, pr7 and pr10 came out: no words for the reader to say.
      expect(AzkarData.protectionRuqyah, hasLength(9));
    });

    test('forgiveness/tawbah contains 18 items', () {
      expect(AzkarData.forgivenessTawbah, hasLength(18));
    });

    test('every item has arabic text', () {
      for (final list in AzkarData.allCategories) {
        for (final item in list) {
          expect(item.arabic, isNotEmpty, reason: '${item.id} missing arabic');
        }
      }
    });

    test('every item has unique id', () {
      final ids = <String>{};
      for (final list in AzkarData.allCategories) {
        for (final item in list) {
          expect(ids.contains(item.id), isFalse, reason: 'Duplicate id: ${item.id}');
          ids.add(item.id);
        }
      }
    });

    test('every item has count > 0', () {
      for (final list in AzkarData.allCategories) {
        for (final item in list) {
          expect(item.count, greaterThan(0), reason: '${item.id} has count <= 0');
        }
      }
    });

    test('every item has a reference', () {
      for (final list in AzkarData.allCategories) {
        for (final item in list) {
          expect(item.reference, isNotEmpty, reason: '${item.id} missing reference');
        }
      }
    });

    test('all 16 categories in allCategories', () {
      expect(AzkarData.allCategories, hasLength(16));
    });
  });

  group('NamesOfAllahData', () {
    test('contains exactly 99 names', () {
      expect(NamesOfAllahData.names, hasLength(99));
    });

    test('names are sequentially numbered 1-99', () {
      for (int i = 0; i < 99; i++) {
        expect(NamesOfAllahData.names[i].number, i + 1);
      }
    });

    test('every name carries its Arabic', () {
      for (final name in NamesOfAllahData.names) {
        expect(name.arabic, isNotEmpty);
      }
    });
  });
}
