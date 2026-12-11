import 'package:flutter_test/flutter_test.dart';
import 'package:aya_app/data/prophets_data.dart';
import 'package:aya_app/data/sirah_data.dart';
import 'package:aya_app/data/fiqh_chapters_data.dart';
import 'package:aya_app/services/islamic_book_service.dart';

void main() {
  group('Stories of the Prophets (Qisas al-Anbiya) Tests', () {
    test('contains all 25 canonical Quranic prophets', () {
      expect(ProphetsData.prophets.length, equals(25));
    });

    test('prophet IDs are sequentially numbered 1 to 25', () {
      for (int i = 0; i < ProphetsData.prophets.length; i++) {
        expect(ProphetsData.prophets[i].id, equals(i + 1));
      }
    });

    test('every prophet has complete bilingual names and content', () {
      for (final p in ProphetsData.prophets) {
        expect(p.nameAr, isNotEmpty);
        expect(p.nameEn, isNotEmpty);
        expect(p.titleAr, isNotEmpty);
        expect(p.titleEn, isNotEmpty);
        expect(p.summaryAr, isNotEmpty);
        expect(p.summaryEn, isNotEmpty);
        expect(p.periodAr, isNotEmpty);
        expect(p.periodEn, isNotEmpty);
        expect(p.quranMentions, greaterThan(0));
        expect(p.keySurahs, isNotEmpty);
      }
    });

    test('first prophet is Adam and final prophet is Muhammad ﷺ', () {
      expect(ProphetsData.prophets.first.nameAr, contains('آدم'));
      expect(ProphetsData.prophets.first.nameEn, contains('Adam'));
      expect(ProphetsData.prophets.last.nameAr, contains('محمد'));
      expect(ProphetsData.prophets.last.nameEn, contains('Muhammad'));
    });
  });

  group('Prophetic Biography (Al-Sirah al-Nabawiyyah) Tests', () {
    test('contains all 22 chronological epochs/chapters', () {
      expect(SirahData.chapters.length, equals(22));
    });

    test('chapters are sequentially numbered 1 to 22', () {
      for (int i = 0; i < SirahData.chapters.length; i++) {
        expect(SirahData.chapters[i].id, equals(i + 1));
        expect(SirahData.chapters[i].number, equals(i + 1));
      }
    });

    test('period categorization splits into Makkan and Madinan phases', () {
      final makkanChapters = SirahData.chapters
          .where((c) => c.periodEn.contains('Makkan'))
          .toList();
      final madinanChapters = SirahData.chapters
          .where((c) => c.periodEn.contains('Madinan'))
          .toList();

      expect(makkanChapters.length, equals(11));
      expect(madinanChapters.length, equals(11));
      expect(makkanChapters.first.number, equals(1));
      expect(madinanChapters.first.number, equals(12));
    });

    test('every chapter has valid read time and summaries', () {
      for (final ch in SirahData.chapters) {
        expect(ch.titleAr, isNotEmpty);
        expect(ch.titleEn, isNotEmpty);
        expect(ch.summaryAr, isNotEmpty);
        expect(ch.summaryEn, isNotEmpty);
        expect(ch.yearAr, isNotEmpty);
        expect(ch.yearEn, isNotEmpty);
        expect(ch.readTimeMinutes, greaterThan(0));
      }
    });
  });

  group('Full Islamic Books Service Tests', () {
    TestWidgetsFlutterBinding.ensureInitialized();

    test('loads and parses full Raheeq Al-Makhtum book (452 pages)', () async {
      final book = await IslamicBookService.loadBook('raheeq_makhtum');
      expect(book.titleAr, contains('الرحيق المختوم'));
      expect(book.allPages.length, equals(452));
      expect(book.chapters.length, greaterThan(50));

      final searchResults = IslamicBookService.searchBook(book, 'الحديبية');
      expect(searchResults, isNotEmpty);
      expect(searchResults.first.pageNum, greaterThan(0));
    });

    test('loads and parses full Qisas al-Anbiya book (888 pages)', () async {
      final book = await IslamicBookService.loadBook('qisas_al_anbiya');
      expect(book.titleAr, contains('قصص الأنبياء'));
      expect(book.allPages.length, equals(888));
      expect(book.chapters.length, greaterThan(20));

      final searchResults = IslamicBookService.searchBook(book, 'إبراهيم');
      expect(searchResults, isNotEmpty);
      expect(searchResults.first.pageNum, greaterThan(0));
    });

    test('cleanText removes redundant footnotes and editorial brackets', () {
      const sample = 'ابْن كثير: (١) هُوَ أَبُو الْفِدَاء عماد الدّين [١] إِسْمَاعِيل [ص: ٤٥] [ ] ( ) (*) بن عمر [وصفته]';
      final cleaned = IslamicBookService.cleanText(sample);
      expect(cleaned, isNot(contains('(١)')));
      expect(cleaned, isNot(contains('[١]')));
      expect(cleaned, isNot(contains('(*)')));
      expect(cleaned, isNot(contains('[ص: ٤٥]')));
      expect(cleaned, isNot(contains('[]')));
      expect(cleaned, isNot(contains('()')));
      expect(cleaned, contains('إِسْمَاعِيل'));
      expect(cleaned, contains('وصفته'));
    });

    test('normalizeDigits accurately converts Eastern Arabic-Indic numerals', () {
      expect(IslamicBookService.normalizeDigits('١٢٣'), equals('123'));
      expect(IslamicBookService.normalizeDigits('٤٥٦'), equals('456'));
      expect(IslamicBookService.normalizeDigits('٧٨٩٠'), equals('7890'));
      expect(IslamicBookService.normalizeDigits('ص ٤٥ من ٨٨٨'), equals('ص 45 من 888'));
    });

    test('getScopedBook creates perfectly bounded sub-book for Adam and Introduction', () async {
      final fullBook = await IslamicBookService.loadBook('qisas_al_anbiya');
      
      // Introduction: pages 1 to 17
      final intro = IslamicBookService.getScopedBook(
        fullBook,
        1,
        17,
        scopeTitleAr: 'مقدمة كتاب قصص الأنبياء (ابن كثير)',
      );
      expect(intro.titleAr, equals('مقدمة كتاب قصص الأنبياء (ابن كثير)'));
      expect(intro.totalPages, equals(17));
      expect(intro.allPages.length, equals(17));
      expect(intro.allPages.first.pageNum, equals(1));
      expect(intro.allPages.last.pageNum, equals(17));

      // Adam: pages 18 to 87
      final adam = IslamicBookService.getScopedBook(
        fullBook,
        18,
        87,
        scopeTitleAr: 'قصة آدم عليه السلام',
      );
      expect(adam.titleAr, equals('قصة آدم عليه السلام'));
      expect(adam.totalPages, equals(70));
      expect(adam.allPages.length, equals(70));
      expect(adam.allPages.first.pageNum, equals(18));
      expect(adam.allPages.last.pageNum, equals(87));
      expect(adam.chapters, isNotEmpty);
      expect(adam.chapters.first.title, contains('آدم'));
    });

    test('getScopedBook creates perfectly bounded sub-book for Raheeq Al-Makhtum Introduction', () async {
      final fullBook = await IslamicBookService.loadBook('raheeq_makhtum');
      final intro = IslamicBookService.getScopedBook(
        fullBook,
        1,
        6,
        scopeTitleAr: 'مقدمة كتاب الرحيق المختوم',
      );
      expect(intro.titleAr, equals('مقدمة كتاب الرحيق المختوم'));
      expect(intro.totalPages, equals(6));
      expect(intro.allPages.length, equals(6));
      expect(intro.allPages.first.pageNum, equals(1));
      expect(intro.allPages.last.pageNum, equals(6));
      expect(SirahData.chapters.first.bookStartPage, equals(7));
    });

    test('every Prophet carries real book pages, or says why it has none', () {
      var withPages = 0;
      for (final p in ProphetsData.prophets) {
        if (p.bookStartPage == null || p.bookEndPage == null) {
          expect(p.bookStartPage, isNull,
              reason: '${p.nameAr} has one page bound but not the other');
          expect(p.bookEndPage, isNull,
              reason: '${p.nameAr} has one page bound but not the other');
          // An absent locator is only acceptable when the card tells the reader why.
          expect(p.summaryAr.contains('وليس له'),
              isTrue,
              reason: '${p.nameAr} has no book pages and no stated reason in its summary');
          continue;
        }
        withPages++;
        expect(p.bookStartPage!, greaterThan(0));
        expect(p.bookEndPage!, greaterThanOrEqualTo(p.bookStartPage!));
        // An English range is optional: Harun is the one card where the Arabic
        // book names him in a chapter heading (chapter 28, pages 462-488) while
        // the English printing has no chapter of its own for him, and the range
        // it used to carry was Moses's copied over. Where an English range is
        // given it must still be a real one, and never half of one.
        if (p.bookStartPageEn != null || p.bookEndPageEn != null) {
          expect(p.bookStartPageEn, isNotNull,
              reason: '${p.nameEn} missing bookStartPageEn');
          expect(p.bookEndPageEn, isNotNull,
              reason: '${p.nameEn} missing bookEndPageEn');
          expect(p.bookStartPageEn!, greaterThan(0));
          expect(p.bookEndPageEn!, greaterThanOrEqualTo(p.bookStartPageEn!));
        }
      }
      // The relaxation is for a card that states its reason, never a licence to drop locators.
      expect(withPages, greaterThanOrEqualTo(24));
    });

    test('all 22 Sirah chapters have valid non-null bookStartPage and bookEndPage', () {
      for (final c in SirahData.chapters) {
        expect(c.bookStartPage, isNotNull, reason: '${c.titleAr} missing bookStartPage');
        expect(c.bookEndPage, isNotNull, reason: '${c.titleAr} missing bookEndPage');
        expect(c.bookStartPage!, greaterThan(0));
        expect(c.bookEndPage!, greaterThanOrEqualTo(c.bookStartPage!));
        expect(c.bookStartPageEn, isNotNull, reason: '${c.titleEn} missing bookStartPageEn');
        expect(c.bookEndPageEn, isNotNull, reason: '${c.titleEn} missing bookEndPageEn');
        expect(c.bookStartPageEn!, greaterThan(0));
        expect(c.bookEndPageEn!, greaterThanOrEqualTo(c.bookStartPageEn!));
      }
    });

    test('loads the whole Al-Fiqh Al-Muyassar book (426 pages)', () async {
      final book = await IslamicBookService.loadBook('fiqh_muyassar');
      expect(book.titleAr, contains('الفقه الميسر'));
      expect(book.allPages.length, equals(426));
      expect(book.chapters.length, equals(14));

      // The retained text is the printed text: the search still finds it.
      final searchResults = IslamicBookService.searchBook(book, 'الوضوء');
      expect(searchResults, isNotEmpty);
      expect(searchResults.first.pageNum, greaterThan(0));
    });

  });

  group('Al-Fiqh Al-Muyassar Chapters Tests', () {
    test('carries the whole book: الطهارة first, القضاء last', () {
      expect(FiqhChaptersData.chapters.length, equals(14));
      expect(FiqhChaptersData.chapters.first.titleAr, contains('الطهارة'));
      expect(FiqhChaptersData.chapters.last.titleAr, contains('القضاء'));
    });

    test('chapter numbers run 1 to 14, and the ids stay the stable keys', () {
      for (int i = 0; i < FiqhChaptersData.chapters.length; i++) {
        expect(FiqhChaptersData.chapters[i].number, equals(i + 1));
      }
      // The ids are the keys the reader's saved "chapter read" marks use, so
      // they stay with the chapter they were saved for rather than being
      // renumbered along with the book.
      expect(FiqhChaptersData.chapters.map((c) => c.id).toList(),
          List<int>.generate(14, (i) => i + 2));
    });

    test('both chapters have valid non-empty titles, summaries, and categories', () {
      for (final ch in FiqhChaptersData.chapters) {
        expect(ch.titleAr, isNotEmpty);
        expect(ch.titleEn, isNotEmpty);
        expect(ch.summaryAr, isNotEmpty);
        expect(ch.summaryEn, isNotEmpty);
        expect(ch.categoryAr, isNotEmpty);
        expect(ch.categoryEn, isNotEmpty);
        expect(ch.readTimeMinutes, greaterThan(0));
      }
    });

    test('the chapters cover the whole book from page 1 to 426 without gaps', () {
      expect(FiqhChaptersData.chapters.first.bookStartPage, equals(1));
      expect(FiqhChaptersData.chapters.last.bookEndPage, equals(426));

      for (int i = 0; i < FiqhChaptersData.chapters.length; i++) {
        final ch = FiqhChaptersData.chapters[i];
        expect(ch.bookStartPage, greaterThan(0));
        expect(ch.bookEndPage, greaterThanOrEqualTo(ch.bookStartPage));

        if (i > 0) {
          final prev = FiqhChaptersData.chapters[i - 1];
          expect(ch.bookStartPage, equals(prev.bookEndPage + 1),
              reason: '${ch.titleAr} should follow ${prev.titleAr}');
        }
      }
    });

    test('every book of the print is listed', () {
      for (final present in <String>[
        'الزكاة',
        'الصيام',
        'الحج',
        'الجهاد',
        'المعاملات',
        'المواريث',
        'النكاح',
        'الجنايات',
        'الحدود',
        'الأيمان',
        'الأطعمة',
        'القضاء',
      ]) {
        expect(
          FiqhChaptersData.chapters.any((c) => c.titleAr.contains(present)),
          isTrue,
          reason: '$present is part of the print and has to be listed',
        );
      }
    });

    test('getChapterById retrieves the chapters that stayed', () {
      final tahara = FiqhChaptersData.getChapterById(2);
      expect(tahara, isNotNull);
      expect(tahara!.titleAr, contains('الطهارة'));
      expect(FiqhChaptersData.getChapterById(3)!.titleAr, contains('الصلاة'));
      expect(FiqhChaptersData.getChapterById(1), isNull,
          reason: 'the introduction left the book');
      expect(FiqhChaptersData.getChapterById(999), isNull);
    });
  });
}
