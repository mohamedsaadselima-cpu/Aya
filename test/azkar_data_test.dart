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

    test('post-prayer azkar contains 12 items', () {
      expect(AzkarData.postPrayer, hasLength(12));
    });

    test('daily azkar contains 72 items', () {
      // Twelve cards came out on Mo's ruling, four of them daily, and the
      // travel takbir became two cards because it names two words for two
      // moments. Two came back: the salah on the Prophet after answering the
      // adhan, and the al-Wasila du'a that follows it.
      expect(AzkarData.daily, hasLength(72));
    });

    test('sleep/waking azkar contains 19 items', () {
      expect(AzkarData.sleepWaking, hasLength(19));
    });

    test('salah-specific azkar contains 51 items', () {
      expect(AzkarData.salahSpecific, hasLength(51));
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

    test('all 14 categories in allCategories', () {
      expect(AzkarData.allCategories, hasLength(14));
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
