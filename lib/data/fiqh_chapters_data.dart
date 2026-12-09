import '../models/islamic_library_models.dart';

class FiqhChaptersData {
  static const List<FiqhChapter> chapters = [
    FiqhChapter(
      id: 2,
      number: 1,
      titleAr: 'كتاب الطهارة',
      titleEn: 'Book of Purification (Kitab at-Taharah)',
      categoryAr: 'فقه العبادات',
      categoryEn: 'Worship Jurisprudence',
      summaryAr:
          'أحكام المياه، الآنية، سنن الفطرة، صفة الوضوء ونواقضه، المسح على الخفين والجبائر، الغسل من الجنابة، التيمم، إزالة النجاسات، وأحكام الحيض والنفاس.',
      summaryEn:
          'Rulings on waters, utensils, natural disposition (Fitrah), ablution (Wudu) and its nullifiers, wiping over socks, ritual bath (Ghusl), dry ablution (Tayammum), impurities, and menses.',
      readTimeMinutes: 15,
      bookStartPage: 1,
      bookEndPage: 42,
      bookStartPageEn: 1,
      bookEndPageEn: 42,
    ),
    FiqhChapter(
      id: 3,
      number: 2,
      titleAr: 'كتاب الصلاة',
      titleEn: 'Book of Prayer (Kitab as-Salah)',
      categoryAr: 'فقه العبادات',
      categoryEn: 'Worship Jurisprudence',
      summaryAr:
          'شروط الصلاة وأركانها وواجباتها وسننها ومكروهاتها ومبطلاتها، صلاة الجماعة والإمامة، سجود السهو والتلاوة، صلاة التطوع، وصلاة أهل الأعذار والجمعة والعيدين والاستسقاء والكسوف والجنائز.',
      summaryEn:
          'Conditions, pillars, obligations, Sunan, and nullifiers of prayer, congregational prayer, prostrations of forgetfulness, voluntary prayers, traveler prayer, Friday, Eid, eclipse, and funerals.',
      readTimeMinutes: 25,
      bookStartPage: 43,
      bookEndPage: 120,
      bookStartPageEn: 43,
      bookEndPageEn: 120,
    ),
  ];


  static FiqhChapter? getChapterById(int id) {
    try {
      return chapters.firstWhere((c) => c.id == id);
    } catch (_) {
      return null;
    }
  }

  /// Only the categories the trimmed book still carries: the book holds
  /// كتاب الطهارة and كتاب الصلاة, both under فقه العبادات.
  static List<String> get categoriesAr => [
        'الكل',
        'فقه العبادات',
      ];

  static List<String> get categoriesEn => [
        'All',
        'Worship Jurisprudence',
      ];
}
