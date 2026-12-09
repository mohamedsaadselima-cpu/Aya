import 'package:aya_app/data/fiqh_chapters_data.dart';
import 'package:aya_app/services/islamic_book_service.dart';
import 'package:flutter_test/flutter_test.dart';

/// Al-Fiqh Al-Muyassar ships as كتاب الطهارة and كتاب الصلاة only: 120 pages,
/// renumbered from 1 so nothing points at a page that is not in the asset. The
/// teaching tab in fiqh_data.dart is separate and keeps its content.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late FullIslamicBook book;

  setUpAll(() async {
    book = await IslamicBookService.loadBook('fiqh_muyassar');
  });

  test('the asset holds 120 pages in two chapters, numbered 1 to 120', () {
    expect(book.totalPages, 120);
    expect(book.totalChapters, 2);
    expect(book.allPages.length, 120);
    expect(
      book.allPages.map((p) => p.pageNum).toList(),
      List<int>.generate(120, (i) => i + 1),
      reason: 'pages are renumbered from 1 with no gap and no repeat',
    );
  });

  test('no chapter points past the end of the trimmed asset', () {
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
    final chapter = book.chapters.last;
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
  });

  test('the pages that left the book are gone, not orphaned', () {
    final everything = book.allPages.map((p) => p.text).join('\n');
    expect(everything, isNot(contains('كتاب الزكاة')));
    expect(everything, isNot(contains('كتاب الصيام')));
    expect(everything, isNot(contains('كتاب الحج والعمرة')));
    // And the two books that stayed still carry their full text.
    expect(everything, contains('كتاب الطهارة'));
    expect(everything, contains('كتاب الصلاة'));
  });
}
