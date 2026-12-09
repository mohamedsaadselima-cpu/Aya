import 'package:aya_app/services/islamic_book_service.dart';
import 'package:flutter_test/flutter_test.dart';

/// Pages 21-140 of the print carry 544 hadith citation numbers in Arabic-Indic
/// parentheses. An earlier ingestion pass stripped every parenthesised number
/// and left the citation word dangling ("برقم ،"). The numbers were re-ingested
/// from Shamela book 22726, so every «برقم»/«رقم» is followed by its number and
/// the body text is otherwise unchanged.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late FullIslamicBook book;
  late List<String> texts;

  setUpAll(() async {
    book = await IslamicBookService.loadBook('fiqh_muyassar');
    texts = book.allPages.map((p) => p.text).toList();
  });

  test('no citation is left dangling', () {
    // The stripping bug left the citation word followed by punctuation or the
    // end of a page: «برقم ،», «برقم .», «برقم» on its own line. Every citation
    // word must now be followed by something: a number, a volume/page, a book
    // title, or a colon.
    final dangling = RegExp(r'(برقم|ورقم|(?<![ء-ي])رقم)\s*[،.؛\n]');
    for (var i = 0; i < texts.length; i++) {
      expect(dangling.hasMatch(texts[i]), isFalse,
          reason: 'page ${i + 1} still shows a citation word with nothing '
              'after it');
      expect(RegExp(r'(برقم|ورقم|(?<![ء-ي])رقم)\s*$').hasMatch(texts[i]),
          isFalse,
          reason: 'page ${i + 1} ends on a bare citation word');
    }
  });

  test('the asset carries all 547 restored citation numbers', () {
    // Scoped to the first 120 pages: those are the pages the restoration pass
    // covered. The rest of the book brings its own numbers with it.
    final all = texts.take(120).join('\n');
    final numbers = RegExp(r'\([٠-٩]+\)').allMatches(all).length;
    expect(numbers, 547,
        reason: '544 numbers from the audit plus 3 the audit list missed');
  });

  test('known citations land on their pages', () {
    expect(texts[1], contains('(٧٤٤)'), reason: 'page 2, Bukhari');
    expect(texts[1], contains('(٥٩٨)'), reason: 'page 2, Muslim');
    expect(texts[42], contains('(٢٣٣)'), reason: 'page 43, Muslim');
    expect(texts[42], contains('(٥٢٨)'), reason: 'page 43, Bukhari');
  });

  test('the digitizer «=» markers are gone, the real one stays', () {
    expect(texts[0].trimRight().endsWith('='), isFalse,
        reason: 'page 1 ended on a continuation marker');
    expect(texts[1].trimLeft().startsWith('='), isFalse,
        reason: 'page 2 opened on a continuation marker');
    expect(texts[2], contains('صاعاً= ١٦٠.٥ لترا'),
        reason: 'page 3 uses «=» as real arithmetic and keeps it');
  });
}
