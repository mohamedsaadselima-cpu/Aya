import 'package:aya_app/data/fiqh_chapters_data.dart';
import 'package:aya_app/services/islamic_book_service.dart';
import 'package:flutter_test/flutter_test.dart';

/// Al-Fiqh Al-Muyassar ships whole: all fourteen books of the print, pages
/// 1-426, in the book's own order. Pages 427-452 of the print are its subject
/// index, not fiqh, so the asset ends at 426 and `totalPages` is 426. The
/// teaching tab in fiqh_data.dart is separate and keeps its content.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late FullIslamicBook book;

  setUpAll(() async {
    book = await IslamicBookService.loadBook('fiqh_muyassar');
  });

  test('the asset holds 426 pages in fourteen chapters, numbered 1 to 426', () {
    expect(book.totalPages, 426);
    expect(book.totalChapters, 14);
    expect(book.allPages.length, 426);
    expect(
      book.allPages.map((p) => p.pageNum).toList(),
      List<int>.generate(426, (i) => i + 1),
      reason: 'pages run 1 to 426 with no gap and no repeat',
    );
  });

  test('no chapter points past the end of the asset', () {
    for (final chapter in book.chapters) {
      expect(chapter.startPage, greaterThanOrEqualTo(1),
          reason: chapter.title);
      expect(chapter.endPage, lessThanOrEqualTo(book.totalPages),
          reason: '${chapter.title} ends at ${chapter.endPage}');
      expect(chapter.endPage, lessThanOrEqualTo(book.allPages.length));
      expect(chapter.pages.length, chapter.endPage - chapter.startPage + 1,
          reason: '${chapter.title} carries one page per number');
    }
  });

  test('the chapters tile the book: no gap and no overlap between them', () {
    var expectedStart = 1;
    for (final chapter in book.chapters) {
      expect(chapter.startPage, expectedStart,
          reason: '${chapter.title} must start where the previous one ended');
      expectedStart = chapter.endPage + 1;
    }
    expect(expectedStart - 1, book.totalPages,
        reason: 'the last chapter ends on the last page of the asset');
  });

  test('الطهارة opens at page 1 and ends at 42', () {
    final chapter = book.chapters.first;
    expect(chapter.title, contains('الطهارة'));
    expect(chapter.startPage, 1);
    expect(chapter.endPage, 42);
    expect(chapter.pages.length, 42);

    final scoped = IslamicBookService.getScopedBook(book, 1, 42);
    expect(scoped.allPages.length, 42);
    expect(scoped.allPages.first.pageNum, 1);
    expect(scoped.allPages.last.pageNum, 42);
    expect(scoped.allPages.first.text, contains('كتاب الطهارة'),
        reason: 'page 1 is the printed opening of the book of purification');
  });

  test('الصلاة opens at page 43 and ends at 120', () {
    final chapter = book.chapters[1];
    expect(chapter.title, contains('الصلاة'));
    expect(chapter.startPage, 43);
    expect(chapter.endPage, 120);
    expect(chapter.pages.length, 78);

    final scoped = IslamicBookService.getScopedBook(book, 43, 120);
    expect(scoped.allPages.length, 78);
    expect(scoped.allPages.first.pageNum, 43);
    expect(scoped.allPages.last.pageNum, 120);
    expect(scoped.allPages.first.text, contains('كتاب الصلاة'),
        reason: 'page 43 is the printed opening of the book of prayer');
  });

  test('each chapter opens on its own heading in the text, not on a number', () {
    // The boundary is proved from the book's own words: the first page of every
    // chapter has to carry that chapter's opening, and the page before it must
    // not carry it.
    final openings = <int, String>{
      1: 'كتاب الطهارة',
      43: 'كتاب الصلاة',
      121: 'كتاب الزكاة',
      149: 'كتاب الصيام',
      171: 'كتاب الحج',
      199: 'كتاب الجهاد',
      211: 'كتاب المعاملات',
      271: 'كتاب المواريث',
      291: 'كتاب النكاح',
      341: 'كتاب الجنايات',
      361: 'كتاب الحدود',
      387: 'كتاب الأيمان',
      397: 'كتاب الأطعمة',
      417: 'كتاب القضاء',
    };
    expect(openings.length, book.chapters.length);
    for (final chapter in book.chapters) {
      final opening = openings[chapter.startPage];
      expect(opening, isNotNull,
          reason: '${chapter.title} starts at ${chapter.startPage}, '
              'which no printed book opens on');
      expect(chapter.pages.first.text, contains(opening!),
          reason: 'page ${chapter.startPage} does not open ${chapter.title}');
      if (chapter.startPage > 1) {
        final previous =
            book.allPages.firstWhere((p) => p.pageNum == chapter.startPage - 1);
        expect(previous.text, isNot(contains(opening)),
            reason: '${chapter.title} already opens on page '
                '${chapter.startPage - 1}, so the boundary is one page late');
      }
    }
  });

  test('the chapter list in the app matches the asset page for page', () {
    expect(FiqhChaptersData.chapters.length, book.chapters.length);
    for (var i = 0; i < FiqhChaptersData.chapters.length; i++) {
      final data = FiqhChaptersData.chapters[i];
      final asset = book.chapters[i];
      expect(data.titleAr, asset.title, reason: 'chapter order and title');
      expect(data.bookStartPage, asset.startPage, reason: data.titleAr);
      expect(data.bookEndPage, asset.endPage, reason: data.titleAr);
      expect(data.bookStartPageEn, data.bookStartPage);
      expect(data.bookEndPageEn, data.bookEndPage);

      // The page the chapter opens on is the page the asset holds there.
      final opening = book.allPages[data.bookStartPage - 1];
      expect(opening.pageNum, data.bookStartPage);
      expect(asset.pages.first.pageNum, data.bookStartPage);
    }
    expect(FiqhChaptersData.chapters.last.bookEndPage, book.totalPages,
        reason: 'the last chapter ends on the last page of the asset');
    expect(FiqhChaptersData.chapters.map((c) => c.id).toList(),
        List<int>.generate(14, (i) => i + 2),
        reason: 'chapter ids stay 2 to 15, so saved reading progress holds');
  });

  test('the subject index is not in the asset', () {
    final everything = book.allPages.map((p) => p.text).join('\n');
    expect(book.totalPages, 426,
        reason: 'the fiqh text of this print ends at 426; 427-452 is the index');
    expect(everything, contains('كتاب الطهارة'));
    expect(everything, contains('كتاب الزكاة'));
    expect(everything, contains('كتاب الصيام'));
    expect(everything, contains('كتاب الحج'));
    expect(everything, contains('كتاب القضاء'));
  });

  test('the print-verified corrections are in the text, the corrupt forms gone',
      () {
    final everything = book.allPages.map((p) => p.text).join('\n');
    for (final corrupt in <String>[
      'مماسته',
      'عاثشة',
      'ساكه عن',
      'شراخ',
      'عمررضي',
      'يببتدئ',
      'الجنائر',
      'اضطبع',
      'وقؤله',
      'والوديم',
      'الجخاري',
      'شيثاً',
      'تعلى',
    ]) {
      expect(everything, isNot(contains(corrupt)),
          reason: '«$corrupt» is the corrupted form the print does not carry');
    }
    for (final corrected in <String>[
      'ممارسته',
      'عائشة',
      'سأله',
      'شرائع',
      'عمر رضي',
      'يبتدئ',
      'الجنائز',
      'اضطجع',
      'وقوله',
      'والوديع',
      'البخاري',
      'شيئاً',
      'تعالى',
    ]) {
      expect(everything, contains(corrected),
          reason: '«$corrected» is what the printed page reads');
    }
  });

  test('the print\'s own odd readings stay as printed', () {
    final everything = book.allPages.map((p) => p.text).join('\n');
    // Mo ruled these stay: the print itself reads them this way.
    expect(everything, contains('الذكورية'),
        reason: 'p45 reads الذكورية in the print, so the asset keeps it');
    expect(everything, contains('الكج'),
        reason: 'p118 reads الكج in the print, so the asset keeps it');
  });
}
