import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;

/// Maps the app's own hadith number to the number of the printed edition.
///
/// The bundled corpus keeps its own sequential numbering, which is not the
/// numbering of any printed edition. For the books below the printed number has
/// been established record by record and is shipped as an array:
/// assets/hadith/printed_numbers/<book>.json, index i holding the printed
/// number of the record whose app number is i + 1, or null where no reliable
/// mapping exists.
class PrintedNumberService {
  PrintedNumberService._();
  static final PrintedNumberService instance = PrintedNumberService._();

  /// Books whose cards show the printed number.
  static const Set<String> printedBooks = {
    'bukhari',
    'abudawud',
    'tirmidhi',
    'nasai',
    'ibnmajah',
    'malik',
    'adabalmufrad',
    'bulughalmaram',
    'riyadussalihin',
  };

  /// Books whose cards show no number at all.
  ///
  /// Muslim is numbered differently by the Dar al-Salam print (1..7563) and by
  /// the Arabic print that sunnah.com displays (1..3033): the same hadith is 93
  /// in one and 8a in the other, so a single number would be wrong in one of
  /// them. Its array is bundled for the next pass but not displayed.
  static const Set<String> numberlessBooks = {'muslim'};

  /// Books that keep the app's own number because no mapping exists yet.
  static const Set<String> unmappedBooks = {
    'shamail',
    'mishkat',
    'ahmed',
  };

  final Map<String, List<int?>> _cache = {};
  bool _loaded = false;

  static String assetPath(String bookId) =>
      'assets/hadith/printed_numbers/$bookId.json';

  /// Loads every bundled array once. Safe to call repeatedly.
  Future<void> ensureLoaded() async {
    if (_loaded) return;
    for (final bookId in printedBooks) {
      await _loadBook(bookId);
    }
    _loaded = true;
  }

  Future<void> _loadBook(String bookId) async {
    if (_cache.containsKey(bookId)) return;
    try {
      final raw = await rootBundle.loadString(assetPath(bookId));
      final list = (jsonDecode(raw) as List)
          .map((e) => e == null ? null : (e as num).toInt())
          .toList(growable: false);
      _cache[bookId] = list;
    } catch (_) {
      _cache[bookId] = const <int?>[];
    }
  }

  /// The printed number for [appNumber] in [bookId], or null when there is none:
  /// the record is unmapped, the book is not mapped, or the book shows no
  /// number at all.
  int? printedFor(String bookId, int appNumber) {
    if (numberlessBooks.contains(bookId)) return null;
    if (!printedBooks.contains(bookId)) return null;
    final list = _cache[bookId];
    if (list == null || appNumber < 1 || appNumber > list.length) return null;
    return list[appNumber - 1];
  }

  /// True when [bookId] is driven by a bundled mapping, whether or not this
  /// particular record has a printed number.
  bool appliesTo(String bookId) =>
      printedBooks.contains(bookId) || numberlessBooks.contains(bookId);

  /// The label for a card.
  ///
  /// A mapped record shows the printed number. A mapped record with no printed
  /// number shows no number, never the app's own number. A book with no mapping
  /// keeps showing the app's own number, as it does today.
  static String labelFor({
    required String bookId,
    required int? appNumber,
    required bool isArabic,
  }) {
    final word = isArabic ? 'حديث' : 'Hadith';
    final svc = PrintedNumberService.instance;
    if (!svc.appliesTo(bookId)) {
      return appNumber == null ? word : '$word $appNumber';
    }
    final printed = appNumber == null ? null : svc.printedFor(bookId, appNumber);
    return printed == null ? word : '$word $printed';
  }
}
