import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Hafs ayah count per surah, from the `surahs` table of assets/db/aya_seed.db.
///
/// The Warsh tables are checked against these: the correspondence table has to
/// reach the last ayah of every surah it covers, and the quarter table has to
/// place every Warsh ayah somewhere in 1-240.
// dart format off
const Map<int, int> _hafsAyahCounts = {
  1: 7, 2: 286, 3: 200, 4: 176, 5: 120, 6: 165, 7: 206, 8: 75, 9: 129, 10: 109,
  11: 123, 12: 111, 13: 43, 14: 52, 15: 99, 16: 128, 17: 111, 18: 110, 19: 98, 20: 135,
  21: 112, 22: 78, 23: 118, 24: 64, 25: 77, 26: 227, 27: 93, 28: 88, 29: 69, 30: 60,
  31: 34, 32: 30, 33: 73, 34: 54, 35: 45, 36: 83, 37: 182, 38: 88, 39: 75, 40: 85,
  41: 54, 42: 53, 43: 89, 44: 59, 45: 37, 46: 35, 47: 38, 48: 29, 49: 18, 50: 45,
  51: 60, 52: 49, 53: 62, 54: 55, 55: 78, 56: 96, 57: 29, 58: 22, 59: 24, 60: 13,
  61: 14, 62: 11, 63: 11, 64: 18, 65: 12, 66: 12, 67: 30, 68: 52, 69: 52, 70: 44,
  71: 28, 72: 28, 73: 20, 74: 56, 75: 40, 76: 31, 77: 50, 78: 40, 79: 46, 80: 42,
  81: 29, 82: 19, 83: 36, 84: 25, 85: 22, 86: 17, 87: 19, 88: 26, 89: 30, 90: 20,
  91: 15, 92: 21, 93: 11, 94: 8, 95: 8, 96: 19, 97: 5, 98: 8, 99: 8, 100: 11,
  101: 11, 102: 8, 103: 3, 104: 9, 105: 5, 106: 4, 107: 7, 108: 3, 109: 6, 110: 3,
  111: 5, 112: 4, 113: 5, 114: 6,
};

/// Warsh ayah count per surah, counted from assets/quran/warsh.json.gz (6,214).
const Map<int, int> _warshAyahCounts = {
  1: 7, 2: 285, 3: 200, 4: 175, 5: 122, 6: 167, 7: 206, 8: 76, 9: 130, 10: 109,
  11: 121, 12: 111, 13: 44, 14: 54, 15: 99, 16: 128, 17: 110, 18: 105, 19: 99, 20: 134,
  21: 111, 22: 76, 23: 119, 24: 62, 25: 77, 26: 226, 27: 95, 28: 88, 29: 69, 30: 59,
  31: 33, 32: 30, 33: 73, 34: 54, 35: 46, 36: 82, 37: 182, 38: 86, 39: 72, 40: 84,
  41: 53, 42: 50, 43: 89, 44: 56, 45: 36, 46: 34, 47: 39, 48: 29, 49: 18, 50: 45,
  51: 60, 52: 47, 53: 61, 54: 55, 55: 77, 56: 99, 57: 28, 58: 21, 59: 24, 60: 13,
  61: 14, 62: 11, 63: 11, 64: 18, 65: 12, 66: 12, 67: 31, 68: 52, 69: 52, 70: 44,
  71: 30, 72: 28, 73: 18, 74: 55, 75: 39, 76: 31, 77: 50, 78: 40, 79: 45, 80: 42,
  81: 29, 82: 19, 83: 36, 84: 25, 85: 22, 86: 17, 87: 19, 88: 26, 89: 32, 90: 20,
  91: 15, 92: 21, 93: 11, 94: 8, 95: 8, 96: 20, 97: 5, 98: 8, 99: 9, 100: 11,
  101: 10, 102: 8, 103: 3, 104: 9, 105: 5, 106: 5, 107: 6, 108: 3, 109: 6, 110: 3,
  111: 5, 112: 4, 113: 5, 114: 6,
};
// dart format on

Map<String, dynamic> _readJson(String path) =>
    jsonDecode(File(path).readAsStringSync()) as Map<String, dynamic>;

void main() {
  final correspondence = _readJson('assets/quran/warsh_hafs_ayat_map.json');
  final hizbData = _readJson('assets/quran/warsh_hizb_quarters.json');

  final rangesBySurah = (correspondence['surahs'] as Map<String, dynamic>).map(
    (key, value) => MapEntry(int.parse(key), value as List<dynamic>),
  );
  final quartersBySurah = (hizbData['ayah'] as Map<String, dynamic>).map(
    (key, value) => MapEntry(int.parse(key), value as List<dynamic>),
  );
  final quartersByPage = (hizbData['pages'] as Map<String, dynamic>).map(
    (key, value) => MapEntry(int.parse(key), value as List<dynamic>),
  );

  group('Warsh to Hafs correspondence table', () {
    test('lists the surahs whose verse boundaries differ, and no others', () {
      expect(rangesBySurah.length, 59);
      expect(rangesBySurah.containsKey(1), isTrue);
      expect(rangesBySurah.containsKey(2), isTrue);
      expect(rangesBySurah.containsKey(3), isTrue);
      expect(rangesBySurah.containsKey(103), isTrue);
      expect(rangesBySurah.containsKey(112), isFalse);
      expect(rangesBySurah.containsKey(114), isFalse);
    });

    test('every surah entry is monotone and reaches every Hafs ayah', () {
      rangesBySurah.forEach((surah, rows) {
        final reason = 'surah $surah';
        // Al-Fatihah's Hafs 1:1 is the basmalah, which Warsh leaves
        // unnumbered, so its coverage starts at Hafs 1:2.
        final firstHafsAyah = surah == 1 ? 2 : 1;
        expect(rows, isNotEmpty, reason: reason);
        expect(
          (rows.first as List)[0],
          firstHafsAyah,
          reason: '$reason starts at the wrong ayah',
        );
        expect(
          (rows.last as List).last,
          _hafsAyahCounts[surah],
          reason: '$reason stops before its last ayah',
        );

        // Two Warsh ayat may share one Hafs ayah (59 such places, e.g. 1:6-7),
        // so the next range may start at `previous` again; what it may never do
        // is skip one.
        var previous = firstHafsAyah - 1;
        for (final row in rows) {
          final range = (row as List).cast<int>();
          expect(range.length, inInclusiveRange(1, 2), reason: reason);
          if (range.length == 2) {
            expect(range[1], greaterThan(range[0]), reason: reason);
          }
          expect(
            range.first,
            greaterThanOrEqualTo(previous),
            reason: '$reason is not monotone',
          );
          expect(
            range.first,
            lessThanOrEqualTo(previous + 1),
            reason: '$reason leaves a Hafs ayah uncovered',
          );
          previous = range.last;
        }
      });
    });

    test('the boundaries checked by hand still hold', () {
      expect(rangesBySurah[1], [
        [2],
        [3],
        [4],
        [5],
        [6],
        [7],
        [7],
      ]);
      expect((rangesBySurah[2] as List)[0], [1, 2]); // Warsh 2:1 = Hafs 2:1-2
      expect((rangesBySurah[2] as List)[252], [
        255,
      ]); // Ayat al-Kursi, first half
      expect((rangesBySurah[2] as List)[253], [
        255,
      ]); // Ayat al-Kursi, second half
      expect((rangesBySurah[3] as List)[0], [1, 2]); // Warsh 3:1 = Hafs 3:1-2
      expect(rangesBySurah[103], [
        [1, 2],
        [3],
        [3],
      ]);
    });
  });

  group('Warsh hizb and quarter table', () {
    test('covers all 114 surahs and all 604 pages', () {
      expect(quartersBySurah.length, 114);
      expect(
        quartersByPage.keys.toList()..sort(),
        List<int>.generate(604, (index) => index + 1),
      );
    });

    test('every ayah has a hizb and quarter that agree', () {
      for (var surah = 1; surah <= 114; surah++) {
        final rows = quartersBySurah[surah];
        expect(rows, isNotNull, reason: 'surah $surah is missing');
        expect(
          rows!.length,
          _warshAyahCounts[surah],
          reason: 'surah $surah has the wrong number of Warsh ayat',
        );
        for (final row in rows) {
          final values = (row as List).cast<int>();
          expect(values.length, 2, reason: 'surah $surah');
          final hizb = values[0];
          final quarter = values[1];
          expect(quarter, inInclusiveRange(1, 240), reason: 'surah $surah');
          expect(
            hizb,
            (quarter + 3) ~/ 4,
            reason: 'surah $surah hizb $hizb does not match quarter $quarter',
          );
        }
      }
    });

    test('quarters run 1 to 240 in order, one step at a time', () {
      final quarters = <int>[];
      for (var surah = 1; surah <= 114; surah++) {
        for (final row in quartersBySurah[surah]!) {
          quarters.add(((row as List)[1]) as int);
        }
      }
      expect(quarters.first, 1);
      expect(quarters.last, 240);
      expect(quarters.toSet().length, 240);
      for (var i = 1; i < quarters.length; i++) {
        expect(
          quarters[i] - quarters[i - 1],
          inInclusiveRange(0, 1),
          reason: 'quarter jump at Warsh ayah index $i',
        );
      }
    });

    test('the page table agrees with the ayah table', () {
      final pages = quartersByPage.keys.toList()..sort();
      expect((quartersByPage[pages.first] as List)[1], 1);
      var previous = 0;
      for (final page in pages) {
        final values = (quartersByPage[page] as List).cast<int>();
        expect(values.length, 2, reason: 'page $page');
        expect(values[0], (values[1] + 3) ~/ 4, reason: 'page $page');
        expect(
          values[1],
          greaterThanOrEqualTo(previous),
          reason: 'page $page goes backwards',
        );
        previous = values[1];
      }
    });
  });
}
