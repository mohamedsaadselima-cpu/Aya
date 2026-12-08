import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:aya_app/services/printed_number_service.dart';

/// Riyad al-Salihin's bundled corpus is rotated: the array opens on the hadith
/// of modesty that the printed edition numbers 680, and the hadith of
/// intentions is stored at internal number 1218. The reader shows the printed
/// order, and the stored numbers stay exactly as they are, because bookmarks,
/// favourites and last-read are keyed by them.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late List<dynamic> hadiths;

  setUpAll(() async {
    final raw = jsonDecode(
      File('assets/hadith/ara-riyadussalihin.json').readAsStringSync(),
    ) as Map<String, dynamic>;
    hadiths = raw['hadiths'] as List<dynamic>;
    await PrintedNumberService.instance.ensureLoaded();
  });

  test('Riyad opens on the hadith of intentions, not on the stored first row',
      () {
    final order = PrintedNumberService.instance.printedOrder('riyadussalihin');
    expect(order, isNotNull,
        reason: 'the mapping must drive the display order for this book');
    expect(order!.first, 1218);
    final first = hadiths[order.first - 1] as Map<String, dynamic>;
    expect(first['text'].toString(), contains('إنما الأعمال بالنيات'));
  });

  test('a bookmark taken before the change still opens the same hadith', () {
    // The bookmark holds the stored number, which nothing here rewrites.
    const bookmarked = 1218;
    final stored = hadiths[bookmarked - 1] as Map<String, dynamic>;
    expect(stored['hadithnumber'], bookmarked);

    final order = PrintedNumberService.instance.printedOrder('riyadussalihin')!;
    final position = order.indexOf(bookmarked);
    expect(position, greaterThanOrEqualTo(0),
        reason: 'the bookmarked hadith must still appear in the reader');
    final shown = hadiths[order[position] - 1] as Map<String, dynamic>;
    expect(shown['text'], stored['text']);
    expect(shown['hadithnumber'], bookmarked);
  });
}
