class AzkarItem {
  final String id;
  final String arabic;
  final String transliteration;
  final String translation;
  final int count;
  final String reference;

  /// A dhikr whose count is open: it only goes up, has no target, and is
  /// zeroed from its own reset control. [count] is then only a nominal value.
  final bool freeCount;

  AzkarItem({
    required this.id,
    required this.arabic,
    required this.transliteration,
    required this.translation,
    required this.count,
    required this.reference,
    this.freeCount = false,
  });

  /// What the counter starts at, and what it returns to when it is zeroed.
  int get startCount => freeCount ? 0 : count;

  /// When this dhikr is said. Empty for a dhikr the user added himself.
  String get when => AzkarNotes.byId[id]?.when ?? '';

  /// How many times it is said, in words. Empty for a user-added dhikr.
  String get howMany => AzkarNotes.byId[id]?.howMany ?? '';

  /// The occasion the Prophet ﷺ said it. Only the Ramadan duas carry it.
  String get occasion => AzkarNotes.byId[id]?.occasion ?? '';
}

/// One short explanation shown under a dhikr: when it is said and how many
/// times, plus, for the Ramadan duas, the occasion the Prophet ﷺ said it.
class AzkarNote {
  final String when;
  final String howMany;
  final String occasion;

  const AzkarNote(this.when, this.howMany, {this.occasion = ''});
}

/// The explanation line for every built-in dhikr, keyed by [AzkarItem.id].
///
/// Kept beside the dhikr text rather than inside it so the two can be read
/// against each other. Nothing here is invented: where the sunnah fixes no
/// number the line says «بلا عدد محدد» instead of guessing one.
class AzkarNotes {
  static const Map<String, AzkarNote> byId = <String, AzkarNote>{
    'm1': AzkarNote('في الصباح، وأفضله بعد صلاة الفجر', 'مرة واحدة'),
    'm2': AzkarNote('في الصباح والمساء', 'ثلاث مرات'),
    'm3': AzkarNote('في الصباح والمساء', 'ثلاث مرات'),
    'm4': AzkarNote('في الصباح والمساء', 'ثلاث مرات'),
    'm5': AzkarNote('في الصباح', 'مرة واحدة'),
    'm6': AzkarNote('في الصباح وفي المساء؛ ومن قالها في الصباح ومات من يومه دخل الجنة', 'مرة واحدة'),
    'm7': AzkarNote('في الصباح', 'مرة واحدة'),
    'm8': AzkarNote('في الصباح والمساء', 'ثلاث مرات'),
    'm9': AzkarNote('في الصباح وفي المساء', 'مرة واحدة'),
    'm10': AzkarNote('في الصباح', 'ثلاث مرات'),
    'm11': AzkarNote('عند الهم والكرب، وفي الصباح والمساء', 'مرة واحدة'),
    'm12': AzkarNote('في الصباح والمساء', 'مئة مرة'),
    'm13': AzkarNote('في الصباح والمساء', 'ثلاث مرات'),
    'm14': AzkarNote('في الصباح وفي المساء', 'مرة واحدة'),
    'm15': AzkarNote('في الصباح فقط، وزيادة «وحين نمسي» لم تصح', 'مرة واحدة'),
    'm16': AzkarNote('بعد صلاة الفجر', 'مرة واحدة'),
    'm17': AzkarNote('في الصباح والمساء وفي كل وقت', 'مئة مرة في اليوم'),
    'm18': AzkarNote('في الصباح', 'مئة مرة'),
    'e1': AzkarNote('في المساء، وأفضله بعد المغرب', 'مرة واحدة'),
    'e2': AzkarNote('في المساء', 'ثلاث مرات'),
    'e3': AzkarNote('في المساء', 'ثلاث مرات'),
    'e4': AzkarNote('في المساء', 'ثلاث مرات'),
    'e5': AzkarNote('في المساء', 'مرة واحدة'),
    'e6': AzkarNote('في المساء وفي الصباح', 'مرة واحدة'),
    'e7': AzkarNote('في المساء', 'مرة واحدة'),
    'e8': AzkarNote('في المساء', 'ثلاث مرات'),
    'e9': AzkarNote('في المساء', 'مرة واحدة'),
    'e10': AzkarNote('في المساء', 'مئة مرة'),
    'e11': AzkarNote('في المساء، وعند نزول منزل أو مكان', 'ثلاث مرات'),
    'e12': AzkarNote('في المساء', 'مئة مرة'),
    'e13': AzkarNote('في المساء', 'ثلاث مرات'),
    'e14': AzkarNote('في المساء', 'مرة واحدة'),
    'e15': AzkarNote('في المساء وفي كل وقت', 'مئة مرة في اليوم'),
    'e17': AzkarNote('في المساء', 'مرة واحدة'),
    'p1': AzkarNote('بعد السلام من كل فريضة', 'الاستغفار ثلاث مرات، ثم باقي الذكر مرة'),
    'p2': AzkarNote('بعد السلام من كل فريضة', 'مرة واحدة'),
    'p3': AzkarNote('بعد السلام من كل فريضة', 'مرة واحدة'),
    'p4': AzkarNote('بعد السلام من كل فريضة', 'مرة واحدة'),
    'p5': AzkarNote('بعد السلام من كل فريضة', 'ثلاث وثلاثون لكل ذكر، ويتم بها المئة؛ وصفة التمام تختلف بين المذاهب'),
    'p6': AzkarNote('بعد السلام من كل فريضة، وهي تمام المئة', 'مرة واحدة'),
    'p7': AzkarNote('بعد السلام من كل فريضة', 'مرة واحدة'),
    'p8': AzkarNote('بعد السلام من كل فريضة', 'مرة واحدة'),
    'd1': AzkarNote('عند الخروج من البيت', 'مرة واحدة'),
    'd2': AzkarNote('في أي وقت، وكان النبي ﷺ يكثر منها', 'بلا عدد محدد'),
    'd3': AzkarNote('عند الاستيقاظ من النوم', 'مرة واحدة'),
    'd4': AzkarNote('عند دخول الخلاء', 'مرة واحدة'),
    'd5': AzkarNote('عند الخروج من الخلاء', 'مرة واحدة'),
    'd6': AzkarNote('على الطعام إذا نسيت التسمية في أوله', 'مرة واحدة'),
    'd7': AzkarNote('بعد الفراغ من الطعام', 'مرة واحدة'),
    'd8': AzkarNote('عند لبس ثوب جديد', 'مرة واحدة'),
    'd9': AzkarNote('عند العطاس؛ فتحمد الله، ويقول لك من سمعك: يرحمك الله، فترد: يهديكم الله ويصلح بالكم', 'مرة عند كل عطسة'),
    'd10': AzkarNote('عند الغضب، أو إذا وسوس لك الشيطان', 'مرة واحدة'),
    'd11': AzkarNote('في كل وقت، وأفضله في الصباح والمساء', 'مئة مرة في اليوم'),
    'd12': AzkarNote('في الصباح أو تمسي', 'مرة واحدة'),
    'd13': AzkarNote('في أي وقت، وأفضله في الصباح والمساء', 'مئة مرة في اليوم'),
    'd14': AzkarNote('في كل حال، وأكثر منها عند العجز', 'بلا عدد محدد'),
    'd15': AzkarNote('في أي وقت، وأفضله طرفي النهار', 'مئة مرة'),
    'd16': AzkarNote('في أي وقت، وأكثر منها عند الحاجة', 'بلا عدد محدد'),
    'd17': AzkarNote('عند الهم والحزن وثقل الدين', 'مرة واحدة'),
    'd18': AzkarNote('في أي وقت، وكان النبي ﷺ يقولها', 'مرة واحدة'),
    'd19': AzkarNote('عند الفقر وضيق الرزق وثقل الدين', 'مرة واحدة'),
    'd20': AzkarNote('في الصباح والمساء', 'ثلاث مرات'),
    'd21': AzkarNote('عند نزول المطر', 'مرة واحدة'),
    'sw1': AzkarNote('قبل النوم', 'مرة واحدة'),
    'sw2': AzkarNote('عند الاستيقاظ من النوم', 'مرة واحدة'),
    'sw3': AzkarNote('قبل النوم', 'مرة واحدة'),
    'sw4': AzkarNote('قبل النوم', 'ثلاث وثلاثون وثلاث وثلاثون وأربع وثلاثون'),
    'sw5': AzkarNote('قبل النوم', 'ثلاث مرات'),
    'sw6': AzkarNote('قبل النوم', 'مرة واحدة'),
    'ss1': AzkarNote('بعد الأذان', 'مرة واحدة'),
    'ss2': AzkarNote('في قيام الليل، وتقال في الفريضة أيضا', 'مرة واحدة'),
    'ss3': AzkarNote('عند دخول المسجد', 'مرة واحدة'),
    'ss4': AzkarNote('عند الخروج من المسجد', 'مرة واحدة'),
    'ss5': AzkarNote('بعد ركعتين تصليهما إذا أردت أن تستخير في أمر', 'مرة واحدة'),
    'ss6': AzkarNote('في قنوت الوتر', 'مرة واحدة'),
    'ss7': AzkarNote('في كل تشهد', 'مرة واحدة'),
    'ss8': AzkarNote('بعد التشهد في كل صلاة', 'مرة واحدة'),
    'ss9': AzkarNote('في افتتاح الصلاة', 'مرة واحدة'),
    'ss10': AzkarNote('في الركوع', 'ثلاث مرات'),
    'ss11': AzkarNote('عند الرفع من الركوع', 'مرة واحدة'),
    'ss12': AzkarNote('في السجود', 'ثلاث مرات'),
    'ss13': AzkarNote('في الركوع والسجود', 'مرة في كل منهما'),
    'ss14': AzkarNote('بين السجدتين', 'مرتين'),
    'ss15': AzkarNote('في التشهد قبل السلام', 'مرة واحدة'),
    'ss16': AzkarNote('بعد الفراغ من الوضوء', 'مرة واحدة'),
    'ss17': AzkarNote('في افتتاح الصلاة', 'مرة واحدة'),
    'ss18': AzkarNote('في كل ركعة', 'مرة واحدة'),
    'ss19': AzkarNote('في ختام الصلاة، عن اليمين ثم عن الشمال', 'مرة عن كل جهة'),
    'ss20': AzkarNote('في افتتاح الصلاة', 'مرة واحدة'),
    'ss21': AzkarNote('تقرأ بعد الفاتحة، وكان النبي ﷺ يقرؤها في ركعتي الفجر والوتر', 'مرة واحدة'),
    'ss22': AzkarNote('تقرأ بعد الفاتحة في الصلاة', 'مرة واحدة'),
    'ss23': AzkarNote('في التشهد قبل السلام', 'مرة واحدة'),
    'ss24': AzkarNote('في افتتاح قيام الليل', 'مرة واحدة'),
    'ss25': AzkarNote('عند رؤية الكسوف أو الخسوف', 'بلا عدد محدد، ويكثر من الذكر حتى ينكشف'),
    'le1': AzkarNote('عند الركوب أو ركوب السيارة', 'مرة واحدة'),
    'le2': AzkarNote('عند نزول المطر', 'مرة واحدة'),
    'le3': AzkarNote('بعد نزول المطر', 'مرة واحدة'),
    'le4': AzkarNote('عند كثرة المطر وخشية الضرر', 'مرة واحدة'),
    'le5': AzkarNote('عند لبس ثوب جديد', 'مرة واحدة'),
    'le6': AzkarNote('بعد الطعام', 'مرة واحدة'),
    'le7': AzkarNote('عند إتيان الأهل', 'مرة واحدة'),
    'le8': AzkarNote('عند المصيبة', 'مرة واحدة'),
    'le9': AzkarNote('عند عيادة المريض أو الرقية', 'مرة واحدة'),
    'pr1': AzkarNote('تقرأ على المريض أو على نفسك عند الوجع', 'بلا عدد محدد، وتكرر حتى يشفى'),
    'pr2': AzkarNote('قبل النوم، وعند المرض', 'ثلاث مرات'),
    'pr3': AzkarNote('عند الوجع أو المرض، تقرأ على نفسك', 'بلا عدد محدد'),
    'pr4': AzkarNote('عند نزول منزل أو مكان، وفي المساء', 'ثلاث مرات'),
    'pr5': AzkarNote('تقرأ على الأطفال عند الخوف عليهم', 'مرة واحدة، وتكرر عند الحاجة'),
    'pr6': AzkarNote('عند وجع في الجسد، تضع يدك على موضع الألم', 'البسملة ثلاثا والاستعاذة سبعا'),
    'pr7': AzkarNote('عند الهم والغم والكرب', 'مرة واحدة'),
    'pr8': AzkarNote('تقرأ على المريض، وتُمسح بها موضع الألم', 'بلا عدد محدد'),
    'ft1': AzkarNote('في أي وقت، وعند الذنب', 'مرة واحدة تكفي، ويستكثر منها'),
    'ft2': AzkarNote('في السجود، وفي أي وقت', 'مرة واحدة'),
    'ft3': AzkarNote('في ليلة القدر، وفي أي وقت', 'بلا عدد محدد، وتكرر ما شئت'),
    'ft4': AzkarNote('في أي وقت، ومنه بعد الذنب', 'بلا عدد محدد'),
    'ft5': AzkarNote('عند الذنب، وهي دعاء آدم عليه السلام', 'بلا عدد محدد'),
    'ft6': AzkarNote('قبل النوم', 'مرة واحدة'),
    'ft7': AzkarNote('بين السجدتين، وفي أي وقت', 'مرة واحدة'),
    'ft8': AzkarNote('في آخر المجلس', 'مرة واحدة'),
    'ft9': AzkarNote('في أي وقت، وهي من أفضل ما يدعى به للوالدين', 'بلا عدد محدد'),
    'ft10': AzkarNote('في افتتاح الصلاة', 'مرة واحدة'),
    'ft11': AzkarNote('في المجلس الواحد', 'مئة مرة'),
    'ft12': AzkarNote('في التشهد قبل السلام', 'مرة واحدة'),
    'iv1': AzkarNote('عند عيادة المريض', 'سبع مرات'),
    'iv2': AzkarNote('عند عيادة المريض أو الرقية', 'مرة واحدة'),
    'iv3': AzkarNote('عند المرض، وفي الصباح والمساء', 'ثلاث مرات'),
    'iv4': AzkarNote('في الصباح والمساء، وعند الخوف من المرض', 'مرة واحدة'),
    'iv5': AzkarNote('عند الهم أو المرض', 'مرة واحدة'),
    'iv6': AzkarNote('عند وجع في الجسد، تضع يدك على موضع الألم', 'البسملة ثلاثا والاستعاذة سبعا'),
    'iv7': AzkarNote('عند المرض والحمى', 'بلا عدد محدد'),
    'iv8': AzkarNote('في المرض؛ طلب النبي ﷺ أن يمرَّض في بيت عائشة', 'بلا عدد محدد'),
    'iv9': AzkarNote('في المرض الشديد، وعند دنو الأجل', 'مرة واحدة'),
    'rn1': AzkarNote('عند رؤية الريح أو السحاب أو المطر الشديد', 'مرة واحدة'),
    'rn2': AzkarNote('في الاستسقاء، وعند انقطاع المطر', 'ثلاث مرات، وتكرر حتى يغاث الناس'),
    'rn3': AzkarNote('في الاستسقاء', 'مرة واحدة'),
    'rn4': AzkarNote('عند كثرة المطر وخشية الضرر', 'مرة واحدة'),
    'cl1': AzkarNote('عند الكرب', 'مرة واحدة'),
    'cl2': AzkarNote('في الصباح والمساء، وعند البلاء', 'مرة واحدة'),
    'cl3': AzkarNote('في الصباح والمساء', 'مرة واحدة'),
    'cl4': AzkarNote('عند الهم والكرب', 'مرة واحدة'),
    'cl5': AzkarNote('عند الكرب والغم، وهي دعاء يونس عليه السلام', 'بلا عدد محدد، وتكرر ما شئت'),
    'cl6': AzkarNote('عند الخوف والكرب', 'بلا عدد محدد'),
    'pd1': AzkarNote('عند الدعاء للوالدين، وفي كل وقت', 'بلا عدد محدد'),
    'pd2': AzkarNote('عند الدعاء للوالدين، وفي كل وقت', 'بلا عدد محدد'),
    'pd3': AzkarNote('عند الدعاء للوالدين، وفي كل وقت', 'بلا عدد محدد'),
    'pd4': AzkarNote('في صلاة الجنازة على رجل، بعد التكبيرة الثالثة', 'مرة واحدة'),
    'pd5': AzkarNote('في صلاة الجنازة على امرأة، بعد التكبيرة الثالثة', 'مرة واحدة'),
    'pd6': AzkarNote('في صلاة الجنازة، بعد التكبيرة الثالثة', 'مرة واحدة'),
    'pd7': AzkarNote('عند الدعاء للمتوفين من المسلمين', 'بلا عدد محدد'),
    'pd8': AzkarNote('عند دخول المقبرة', 'مرة واحدة'),
    'pd9': AzkarNote('عند زيارة القبور، وفي أي وقت؛ ولكل مؤمن ومؤمنة تستغفر له حسنة', 'بلا عدد محدد'),
    'pd10': AzkarNote('عند زيارة القبور', 'بلا عدد محدد'),
    'rd1': AzkarNote('في ليلة القدر، وأفضله في العشر الأواخر من رمضان', 'بلا عدد محدد، وتكرر ما شئت', occasion: 'علمها النبي ﷺ عائشة رضي الله عنها لما سألته: أرأيت إن علمت أي ليلة ليلة القدر ما أقول فيها؟'),
    'rd2': AzkarNote('بعد الإفطار', 'مرة واحدة', occasion: 'كان النبي ﷺ يقوله إذا أفطر'),
    'rd3': AzkarNote('لمن أفطر عندك ودعاك', 'مرة واحدة', occasion: 'كان النبي ﷺ يقوله إذا أكل عند قوم'),
    'rd4': AzkarNote('يتذكر بها في رمضان، ويدعى بها عند الإفطار', 'بلا عدد محدد', occasion: 'حديث النبي ﷺ في المواضع التي لا ترد فيها الدعوة، ومنها الصائم حتى يفطر'),
    'rd5': AzkarNote('إذا سابك أحد أو شاتمك وأنت صائم', 'مرة واحدة، وتكرر', occasion: 'أمر بها النبي ﷺ الصائم إذا شتم، وقال: فليقل إني صائم'),
  };
}

class NameOfAllah {
  final int number;
  final String arabic;
  final String transliteration;
  final String translation;

  NameOfAllah({
    required this.number,
    required this.arabic,
    required this.transliteration,
    required this.translation,
  });
}

class AzkarData {
  static List<List<AzkarItem>> get allCategories => [
    morning, evening, postPrayer, salahSpecific, daily,
    sleepWaking, forgivenessTawbah, calamityDistress,
    protectionRuqyah, illnessVisiting, rainIstisqa,
    parentsDuas, maqabir, ramadanDuas,
  ];

  static final List<AzkarItem> morning = [
    AzkarItem(
      id: "m1",
      arabic:
          "أَعُوذُ بِاللهِ مِنَ الشَّيْطَانِ الرَّجِيمِ: اللَّهُ لَا إِلَٰهَ إِلَّا هُوَ الْحَيُّ الْقَيُّومُ ۚ لَا تَأْخُذُهُ سِنَةٌ وَلَا نَوْمٌ ۚ لَّهُ مَا فِي السَّمَاوَاتِ وَمَا فِي الْأَرْضِ ۚ مَن ذَا الَّذِي يَشْفَعُ عِندَهُ إِلَّا بِإِذْنِهِ ۚ يَعْلَمُ مَا بَيْنَ أَيْدِيهِمْ وَمَا خَلْفَهُمْ ۚ وَلَا يُحِيطُونَ بِشَيْءٍ مِّنْ عِلْمِهِ إِلَّا بِمَا شَاءَ ۚ وَسِعَ كُرْسِيُّهُ السَّمَاوَاتِ وَالْأَرْضَ ۚ وَلَا يَئُودُهُ حِفْظُهُمَا ۚ وَهُوَ الْعَلِيُّ الْعَظِيمُ.",
      transliteration:
          "A'oodhu billaahi minash-Shaytaanir-Rajeem. Allaahu laa 'ilaaha 'illaa Huwal-Hayyul-Qayyoom, laa ta'khudhuhu sinatun wa laa nawm, lahu maa fis-samaawaati wa maa fil-'ardh, man dhal-ladhee yashfa'u 'indahu 'illaa bi'idhnih, ya'lamu maa bayna 'aydeehim wa maa khalfahum, wa laa yuheetoona bishay'im-min 'ilmihi 'illaa bimaa shaa'a, wasi'a kursiyyuhus-samaawaati wal-'ardh, wa laa ya'ooduhu hifdhuhumaa, wa Huwal-'Aliyyul-'Adheem.",
      translation:
          "Allahu! There is no deity but He, the Living, the Sustainer of all. Neither drowsiness overtakes Him nor sleep. To Him belongs whatever is in the heavens and whatever is on the earth. Who is it that can intercede with Him except by His permission? He knows what is before them and what will be after them, and they encompass not a thing of His knowledge except for what He wills. His Kursi extends over the heavens and the earth, and their preservation tires Him not. And He is the Most High, the Most Great. (Ayat al-Kursi)",
      count: 1,
      reference: "Surah Al-Baqarah 2:255",
    ),
    AzkarItem(
      id: "m16",
      arabic:
          "اللَّهُمَّ إِنِّي أَسْأَلُكَ عِلْمًا نَافِعًا، وَرِزْقًا طَيِّبًا، وَعَمَلًا مُتَقَبَّلًا.",
      transliteration:
          "Allaahumma 'innee 'as'aluka 'ilman naafi'an, wa rizqan tayyiban, wa 'amalan mutaqabbala.",
      translation:
          "O Allah, I ask You for knowledge that benefits, good provision, and accepted deeds.",
      count: 1,
      reference: "Ibn Majah 925 (Sahih - Darussalam; the chain is disputed) — said after the salam of the Fajr prayer, not as a general morning dhikr",
    ),
    AzkarItem(
      id: "m2",
      arabic:
          "بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ. قُلْ هُوَ اللَّهُ أَحَدٌ. اللَّهُ الصَّمَدُ. لَمْ يَلِدْ وَلَمْ يُولَدْ. وَلَمْ يَكُن لَّهُ كُفُوًا أَحَدٌ.",
      transliteration:
          "Bismillaahir-Rahmaanir-Raheem. Qul Huwallaahu 'Ahad. Allaahus-Samad. Lam yalid wa lam yoolad. Wa lam yakul-lahu kufuwan 'ahad.",
      translation:
          "In the Name of Allah, the Most Gracious, the Most Merciful. Say: He is Allah, the One. Allah, the Eternal Refuge. He neither begets nor is born, nor is there to Him any equivalent. (Surah Al-Ikhlas)",
      count: 3,
      reference:
          "Abu Dawud & Al-Tirmidhi - Recited 3 times morning & evening suffices everything.",
    ),
    AzkarItem(
      id: "m3",
      arabic:
          "بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ. قُلْ أَعُوذُ بِرَبِّ الْفَلَقِ. مِن شَرِّ مَا خَلَقَ. وَمِن شَرِّ غَاسِقٍ إِذَا وَقَبَ. وَمِن شَرِّ النَّفَّاثَاتِ فِي الْعُقَدِ. وَمِن شَرِّ حَاسِدٍ إِذَا حَسَدَ.",
      transliteration:
          "Bismillaahir-Rahmaanir-Raheem. Qul 'a'oodhu birabbil-falaq. Min sharri maa khalaq. Wa min sharri ghaasiqin 'idhaa waqab. Wa min sharrin-naffaathaati fil-'uqad. Wa min sharri haasidin 'idhaa hasad.",
      translation:
          "In the Name of Allah, the Most Gracious, the Most Merciful. Say: I seek refuge in the Lord of daybreak from the evil of that which He created, and from the evil of darkness when it settles, and from the evil of the blowers in knots, and from the evil of an envier when he envies. (Surah Al-Falaq)",
      count: 3,
      reference: "Abu Dawud & Al-Tirmidhi",
    ),
    AzkarItem(
      id: "m4",
      arabic:
          "بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ. قُلْ أَعُوذُ بِرَبِّ النَّاسِ. مَلِكِ النَّاسِ. إِلَٰهِ النَّاسِ. مِن شَرِّ الْوَسْوَاسِ الْخَنَّاسِ. الَّذِي يُوَسْوِسُ فِي صُدُورِ النَّاسِ. مِنَ الْجِنَّةِ وَالنَّاسِ.",
      transliteration:
          "Bismillaahir-Rahmaanir-Raheem. Qul 'a'oodhu birabbin-naas. Malikin-naas. 'Ilaahin-naas. Min sharril-waswaasil-khannaas. Alladhee yuwaswisu fee sudoorin-naas. Minal-jinnati wannaas.",
      translation:
          "In the Name of Allah, the Most Gracious, the Most Merciful. Say: I seek refuge in the Lord of mankind, the Sovereign of mankind, the God of mankind, from the evil of the retreating whisperer - who whispers [evil] into the breasts of mankind - from among the jinn and mankind. (Surah An-Nas)",
      count: 3,
      reference: "Abu Dawud & Al-Tirmidhi",
    ),
    AzkarItem(
      id: "m5",
      arabic:
          "أَصْبَحْنَا وَأَصْبَحَ الْمُلْكُ لِلَّهِ وَالْحَمْدُ لِلَّهِ، لَا إِلَهَ إِلَّا اللهُ وَحْدَهُ لَا شَرِيكَ لَهُ، لَهُ الْمُلْكُ وَلَهُ الْحَمْدُ وَهُوَ عَلَى كُلِّ شَيْءٍ قَدِيرٌ. رَبِّ أَسْأَلُكَ خَيْرَ مَا فِي هَذَا الْيَوْمِ وَخَيْرَ مَا بَعْدَهُ، وَأَعُوذُ بِكَ مِنْ شَرِّ مَا فِي هَذَا الْيَوْمِ وَشَرِّ مَا بَعْدَهُ، رَبِّ أَعُوذُ بِكَ مِنَ الْكَسَلِ، وَسُوءِ الْكِبَرِ، رَبِّ أَعُوذُ بِكَ مِنْ عَذَابٍ فِي النَّارِ وَعَذَابٍ فِي الْقَبْرِ.",
      transliteration:
          "Asbahnaa wa 'asbahal-mulku lillaahi walhamdu lillaahi, laa 'ilaaha 'illallaahu wahdahu laa shareeka lahu, lahul-mulku wa lahul-hamdu wa Huwa 'alaa kulli shay'in Qadeer. Rabbi 'as'aluka khayra maa fee hadhal-yawmi wa khayra maa ba'dahu, wa 'a'oodhu bika min sharri maa fee hadhal-yawmi wa sharri maa ba'dahu, Rabbi 'a'oodhu bika minal-kasali wa soo'il-kibar, Rabbi 'a'oodhu bika min 'adhaabin fin-naari wa 'adhaabin fil-qabr.",
      translation:
          "We have entered the morning and at this very time the whole universe belongs to Allah, and all praise is for Allah. There is no deity but Allah, Alone, with no partner. His is the sovereignty and His is the praise, and He is Able to do all things. My Lord, I ask You for the good of this day and the good of what follows it, and I seek refuge in You from the evil of this day and the evil of what follows it. My Lord, I seek refuge in You from laziness and senility. My Lord, I seek refuge in You from punishment in the Fire and punishment in the grave.",
      count: 1,
      reference: "Muslim 2723",
    ),
    AzkarItem(
      id: "m6",
      arabic:
          "اللَّهُمَّ أَنْتَ رَبِّي لَا إِلَهَ إِلَّا أَنْتَ، خَلَقْتَنِي وَأَنَا عَبْدُكَ، وَأَنَا عَلَى عَهْدِكَ وَوَعْدِكَ مَا اسْتَطَعْتُ، أَعُوذُ بِكَ مِنْ شَرِّ مَا صَنَعْتُ، أَبُوءُ لَكَ بِنِعْمَتِكَ عَلَيَّ، وَأَبُوءُ بِذَنْبِي فَاغْفِرْ لِي فَإِنَّهُ لَا يَغْفِرُ الذُّنُوبَ إِلَّا أَنْتَ.",
      transliteration:
          "Allaahumma 'Anta Rabbee laa 'ilaaha 'illaa 'Anta, khalaqtanee wa 'anaa 'abduka, wa 'anaa 'alaa 'ahdika wa wa'dika mas-tata'tu, 'a'oodhu bika min sharri maa sana'tu, 'aboo'u laka bini'matika 'alayya, wa 'aboo'u bidhanbee faghfir lee fa'innahu laa yaghfirudh-dhunooba 'illaa 'Anta.",
      translation:
          "O Allah, You are my Lord, there is no deity but You. You created me and I am Your servant, and I am faithful to Your covenant and promise as much as I am able. I seek refuge in You from the evil of what I have done. I acknowledge before You Your favor upon me, and I acknowledge my sin, so forgive me, for indeed, no one forgives sins except You. (Sayyid al-Istighfar)",
      count: 1,
      reference:
          "Al-Bukhari 6306 - Entry to Paradise if recited and dying on the same day.",
    ),
    AzkarItem(
      id: "m7",
      arabic:
          "اللَّهُمَّ بِكَ أَصْبَحْنَا، وَبِكَ أَمْسَيْنَا، وَبِكَ نَحْيَا، وَبِكَ نَمُوتُ وَإِلَيْكَ الْمَصِيرُ.",
      transliteration:
          "Allaahumma bika 'asbahnaa, wa bika 'amsaynaa, wa bika nahyaa, wa bika namootu wa 'ilaykal-maseer.",
      translation:
          "O Allah, by Your leave we have reached the morning and by Your leave we have reached the evening, by Your leave we live and by Your leave we die, and unto You is our return.",
      count: 1,
      reference: "Al-Tirmidhi 3391",
    ),
    AzkarItem(
      id: "m8",
      arabic:
          "بِسْمِ اللَّهِ الَّذِي لَا يَضُرُّ مَعَ اسْمِهِ شَيْءٌ فِي الْأَرْضِ وَلَا فِي السَّمَاءِ وَهُوَ السَّمِيعُ الْعَلِيمُ.",
      transliteration:
          "Bismillaahil-ladhee laa yadhurru ma'as-mihi shay'un fil-'ardhi wa laa fis-samaa'i wa Huwas-Samee'ul-'Aleem.",
      translation:
          "In the Name of Allah, Who with His Name nothing can cause harm in the earth nor in the heavens, and He is the All-Hearing, the All-Knowing.",
      count: 3,
      reference:
          "Abu Dawud 5088 - Nothing will harm whoever recites it 3 times.",
    ),
    AzkarItem(
      id: "m9",
      arabic:
          "اللَّهُمَّ عَالِمَ الْغَيْبِ وَالشَّهَادَةِ، فَاطِرَ السَّمَاوَاتِ وَالْأَرْضِ، رَبَّ كُلِّ شَيْءٍ وَمَلِيكَهُ، أَشْهَدُ أَنْ لَا إِلَهَ إِلَّا أَنْتَ، أَعُوذُ بِكَ مِنْ شَرِّ نَفْسِي وَمِنْ شَرِّ الشَّيْطَانِ وَشِرْكِهِ، وَأَنْ أَقْتَرِفَ عَلَى نَفْسِي سُوءًا، أَوْ أَجُرَّهُ إِلَى مُسْلِمٍ.",
      transliteration:
          "Allaahumma 'Aalimal-ghaybi wash-shahaadah, Faatiras-samaawaati wal-'ardh, Rabba kulli shay'in wa Maleekah, 'ash-hadu 'an laa 'ilaaha 'illaa 'Anta, 'a'oodhu bika min sharri nafsee wa min sharrish-Shaytaani wa shirkih, wa 'an 'aqtarifa 'alaa nafsee soo'an, 'aw 'ajurrahu 'ilaa muslim.",
      translation:
          "O Allah, Knower of the unseen and the seen, Creator of the heavens and the earth, Lord and Sovereign of all things, I bear witness that none has the right to be worshipped except You. I seek refuge in You from the evil of my soul and from the evil of Shaytan and his shirk, and from committing an evil against myself or bringing it upon a Muslim.",
      count: 1,
      reference: "Abu Dawud 5067; At-Tirmidhi 3392, 3529; An-Nasa'i 7699",
    ),
    AzkarItem(
      id: "m10",
      arabic:
          "سُبْحَانَ اللَّهِ وَبِحَمْدِهِ، عَدَدَ خَلْقِهِ، وَرِضَا نَفْسِهِ، وَزِنَةَ عَرْشِهِ، وَمِدَادَ كَلِمَاتِهِ.",
      transliteration:
          "Subhaanallaahi wa bihamdih, 'adada khalqih, wa ridhaa nafsih, wa zinata 'Arshih, wa midaada kalimaatih.",
      translation:
          "Glory be to Allah and praise be to Him, by the multitude of His creation, by His pleasure, by the weight of His Throne, and by the ink of His words.",
      count: 3,
      reference: "Sahih Muslim 2726",
    ),
    AzkarItem(
      id: "m12",
      arabic: "سُبْحَانَ اللَّهِ وَبِحَمْدِهِ.",
      transliteration: "Subhaanallaahi wa bihamdih.",
      translation: "Glory be to Allah and His is the praise.",
      count: 100,
      reference:
          "Muslim 2691; Al-Bukhari 6405 - Sins are wiped away even if they are like the foam of the sea, a hundred times a day; in the morning and evening: Muslim 2692.",
    ),
    AzkarItem(
      id: "m13",
      arabic:
          "اللَّهُمَّ عَافِنِي فِي بَدَنِي، اللَّهُمَّ عَافِنِي فِي سَمْعِي، اللَّهُمَّ عَافِنِي فِي بَصَرِي، لَا إِلَهَ إِلَّا أَنْتَ. اللَّهُمَّ إِنِّي أَعُوذُ بِكَ مِنَ الْكُفْرِ وَالْفَقْرِ، وَأَعُوذُ بِكَ مِنْ عَذَابِ الْقَبْرِ، لَا إِلَهَ إِلَّا أَنْتَ.",
      transliteration:
          "Allaahumma 'aafinee fee badanee, Allaahumma 'aafinee fee sam'ee, Allaahumma 'aafinee fee basaree, laa 'ilaaha 'illaa 'Anta. Allaahumma 'innee 'a'oodhu bika minal-kufri wal-faqr, wa 'a'oodhu bika min 'adhaabil-qabr, laa 'ilaaha 'illaa 'Anta.",
      translation:
          "O Allah, grant my body health, my hearing health, my sight health. There is no deity but You. O Allah, I seek refuge in You from disbelief and poverty, and I seek refuge in You from the punishment of the grave. There is no deity but You.",
      count: 3,
      reference: "Abu Dawud 5090 (Hasan in chain - Al-Albani)",
    ),
    AzkarItem(
      id: "m14",
      arabic:
          "اللَّهُمَّ إِنِّي أَسْأَلُكَ الْعَفْوَ وَالْعَافِيَةَ فِي الدُّنْيَا وَالْآخِرَةِ، اللَّهُمَّ إِنِّي أَسْأَلُكَ الْعَفْوَ وَالْعَافِيَةَ فِي دِينِي وَدُنْيَايَ وَأَهْلِي وَمَالِي، اللَّهُمَّ اسْتُرْ عَوْرَاتِي وَآمِنْ رَوْعَاتِي، اللَّهُمَّ احْفَظْنِي مِنْ بَيْنِ يَدَيَّ وَمِنْ خَلْفِي وَعَنْ يَمِينِي وَعَنْ شِمَالِي وَمِنْ فَوْقِي، وَأَعُوذُ بِعَظَمَتِكَ أَنْ أُغْتَالَ مِنْ تَحْتِي.",
      transliteration:
          "Allaahumma 'innee 'as'alukal-'afwa wal-'aafiyata fid-dunyaa wal-'aakhirah, Allaahumma 'innee 'as'alukal-'afwa wal-'aafiyata fee deenee wa dunyaaya wa 'ahlee wa maalee, Allaahummas-tur 'awraatee wa 'aamin raw'aatee, Allaahummah-fadhnee min bayni yadayya wa min khalfee wa 'an yameenee wa 'an shimaalee wa min fawqee, wa 'a'oodhu bi'adhamatika 'an 'ughtaala min tahtee.",
      translation:
          "O Allah, I ask You for pardon and well-being in this world and the next. O Allah, I ask You for pardon and well-being in my religion, my worldly affairs, my family and my wealth. O Allah, conceal my faults and calm my fears. O Allah, guard me from in front, from behind, from my right, from my left and from above, and I seek refuge in Your greatness from being taken from beneath me.",
      count: 1,
      reference: "Abu Dawud 5074; Ibn Majah 3871 (Sahih - Al-Albani)",
    ),
    AzkarItem(
      id: "m15",
      arabic:
          "أَصْبَحْنَا عَلَى فِطْرَةِ الْإِسْلَامِ، وَعَلَى كَلِمَةِ الْإِخْلَاصِ، وَعَلَى دِينِ نَبِيِّنَا مُحَمَّدٍ صَلَّى اللَّهُ عَلَيْهِ وَسَلَّمَ، وَعَلَى مِلَّةِ أَبِينَا إِبْرَاهِيمَ حَنِيفًا مُسْلِمًا وَمَا كَانَ مِنَ الْمُشْرِكِينَ.",
      transliteration:
          "Asbahnaa 'alaa fitratil-Islaam, wa 'alaa kalimatil-ikhlaas, wa 'alaa deeni nabiyyinaa Muhammadin sallallaahu 'alayhi wa sallam, wa 'alaa millati 'abeenaa Ibraaheema haneefan musliman wa maa kaana minal-mushrikeen.",
      translation:
          "We have entered the morning upon the natural religion of Islam, upon the word of sincere devotion, upon the religion of our Prophet Muhammad, and upon the way of our father Ibrahim, upright and Muslim, and he was not of those who associate partners with Allah.",
      count: 1,
      reference: "Ahmad 15363 (Sahih - Al-Albani, Silsilah Sahihah 6/1230) — morning only; the addition 'and when evening comes' is shadhdh",
    ),
    AzkarItem(
      id: "m17",
      arabic: "أَسْتَغْفِرُ اللَّهَ وَأَتُوبُ إِلَيْهِ.",
      transliteration: "Astaghfirullaaha wa 'atoobu 'ilayh.",
      translation: "I seek the forgiveness of Allah and I turn to Him in repentance.",
      count: 100,
      reference: "Muslim 2702 (Sahih) — a hundred times a day",
    ),
    AzkarItem(
      id: "m18",
      arabic:
          "لَا إِلَهَ إِلَّا اللَّهُ وَحْدَهُ لَا شَرِيكَ لَهُ، لَهُ الْمُلْكُ وَلَهُ الْحَمْدُ وَهُوَ عَلَى كُلِّ شَيْءٍ قَدِيرٌ.",
      transliteration:
          "Laa 'ilaaha 'illallaahu wahdahu laa shareeka lah, lahul-mulku wa lahul-hamdu wa Huwa 'alaa kulli shay'in Qadeer.",
      translation:
          "There is no deity but Allah alone, with no partner. His is the dominion and His is the praise, and He is able to do all things.",
      count: 100,
      reference: "Al-Bukhari 3293; Muslim 2691 (Sahih) — a hundred times daily",
    ),
    AzkarItem(
      id: "m11",
      arabic:
          "يَا حَيُّ يَا قَيُّومُ بِرَحْمَتِكَ أَسْتَغِيثُ أَصْلِحْ لِي شَأْنِي كُلَّهُ وَلَا تَكِلْنِي إِلَى نَفْسِي طَرْفَةَ عَيْنٍ.",
      transliteration:
          "Yaa Hayyu yaa Qayyoomu birahmatika 'astagheethu 'aslih lee sha'nee kullahu wa laa takilnee 'ilaa nafsee tarfata 'aynin.",
      translation:
          "O Ever Living One, O Self-Sustaining One, in Your mercy I seek relief. Correct all of my affairs for me and do not leave me to myself even for the blink of an eye.",
      count: 1,
      reference: "Al-Hakim 1/545; An-Nasa'i, Amal al-Yawm 570; Sahihah 227",
    ),

  ];

  static final List<AzkarItem> evening = [
    AzkarItem(
      id: "e1",
      arabic:
          "أَعُوذُ بِاللهِ مِنَ الشَّيْطَانِ الرَّجِيمِ: اللَّهُ لَا إِلَٰهَ إِلَّا هُوَ الْحَيُّ الْقَيُّومُ ۚ لَا تَأْخُذُهُ سِنَةٌ وَلَا نَوْمٌ ۚ لَّهُ مَا فِي السَّمَاوَاتِ وَمَا فِي الْأَرْضِ ۚ مَن ذَا الَّذِي يَشْفَعُ عِندَهُ إِلَّا بِإِذْنِهِ ۚ يَعْلَمُ مَا بَيْنَ أَيْدِيهِمْ وَمَا خَلْفَهُمْ ۚ وَلَا يُحِيطُونَ بِشَيْءٍ مِّنْ عِلْمِهِ إِلَّا بِمَا شَاءَ ۚ وَسِعَ كُرْسِيُّهُ السَّمَاوَاتِ وَالْأَرْضَ ۚ وَلَا يَئُودُهُ حِفْظُهُمَا ۚ وَهُوَ الْعَلِيُّ الْعَظِيمُ.",
      transliteration:
          "A'oodhu billaahi minash-Shaytaanir-Rajeem. Allaahu laa 'ilaaha 'illaa Huwal-Hayyul-Qayyoom, laa ta'khudhuhu sinatun wa laa nawm, lahu maa fis-samaawaati wa maa fil-'ardh, man dhal-ladhee yashfa'u 'indahu 'illaa bi'idhnih, ya'lamu maa bayna 'aydeehim wa maa khalfahum, wa laa yuheetoona bishay'im-min 'ilmihi 'illaa bimaa shaa'a, wasi'a kursiyyuhus-samaawaati wal-'ardh, wa laa ya'ooduhu hifdhuhumaa, wa Huwal-'Aliyyul-'Adheem.",
      translation:
          "Allahu! There is no deity but He, the Living, the Sustainer of all. Neither drowsiness overtakes Him nor sleep. To Him belongs whatever is in the heavens and whatever is on the earth. Who is it that can intercede with Him except by His permission? He knows what is before them and what will be after them, and they encompass not a thing of His knowledge except for what He wills. His Kursi extends over the heavens and the earth, and their preservation tires Him not. And He is the Most High, the Most Great. (Ayat al-Kursi)",
      count: 1,
      reference: "Surah Al-Baqarah 2:255",
    ),
    AzkarItem(
      id: "e2",
      arabic:
          "بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ. قُلْ هُوَ اللَّهُ أَحَدٌ. اللَّهُ الصَّمَدُ. لَمْ يَلِدْ وَلَمْ يُولَدْ. وَلَمْ يَكُن لَّهُ كُفُوًا أَحَدٌ.",
      transliteration:
          "Bismillaahir-Rahmaanir-Raheem. Qul Huwallaahu 'Ahad. Allaahus-Samad. Lam yalid wa lam yoolad. Wa lam yakul-lahu kufuwan 'ahad.",
      translation:
          "In the Name of Allah, the Most Gracious, the Most Merciful. Say: He is Allah, the One. Allah, the Eternal Refuge. He neither begets nor is born, nor is there to Him any equivalent. (Surah Al-Ikhlas)",
      count: 3,
      reference: "Abu Dawud & Al-Tirmidhi",
    ),
    AzkarItem(
      id: "e3",
      arabic:
          "بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ. قُلْ أَعُوذُ بِرَبِّ الْفَلَقِ. مِن شَرِّ مَا خَلَقَ. وَمِن شَرِّ غَاسِقٍ إِذَا وَقَبَ. وَمِن شَرِّ النَّفَّاثَاتِ فِي الْعُقَدِ. وَمِن شَرِّ حَاسِدٍ إِذَا حَسَدَ.",
      transliteration:
          "Bismillaahir-Rahmaanir-Raheem. Qul 'a'oodhu birabbil-falaq. Min sharri maa khalaq. Wa min sharri ghaasiqin 'idhaa waqab. Wa min sharrin-naffaathaati fil-'uqad. Wa min sharri haasidin 'idhaa hasad.",
      translation:
          "In the Name of Allah, the Most Gracious, the Most Merciful. Say: I seek refuge in the Lord of daybreak from the evil of that which He created, and from the evil of darkness when it settles, and from the evil of the blowers in knots, and from the evil of an envier when he envies. (Surah Al-Falaq)",
      count: 3,
      reference: "Abu Dawud & Al-Tirmidhi",
    ),
    AzkarItem(
      id: "e4",
      arabic:
          "بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ. قُلْ أَعُوذُ بِرَبِّ النَّاسِ. مَلِكِ النَّاسِ. إِلَٰهِ النَّاسِ. مِن شَرِّ الْوَسْوَاسِ الْخَنَّاسِ. الَّذِي يُوَسْوِسُ فِي صُدُورِ النَّاسِ. مِنَ الْجِنَّةِ وَالنَّاسِ.",
      transliteration:
          "Bismillaahir-Rahmaanir-Raheem. Qul 'a'oodhu birabbin-naas. Malikin-naas. 'Ilaahin-naas. Min sharril-waswaasil-khannaas. Alladhee yuwaswisu fee sudoorin-naas. Minal-jinnati wannaas.",
      translation:
          "In the Name of Allah, the Most Gracious, the Most Merciful. Say: I seek refuge in the Lord of mankind, the Sovereign of mankind, the God of mankind, from the evil of the retreating whisperer - who whispers [evil] into the breasts of mankind - from among the jinn and mankind. (Surah An-Nas)",
      count: 3,
      reference: "Abu Dawud & Al-Tirmidhi",
    ),
    AzkarItem(
      id: "e5",
      arabic:
          "أَمْسَيْنَا وَأَمْسَى الْمُلْكُ لِلَّهِ وَالْحَمْدُ لِلَّهِ، لَا إِلَهَ إِلَّا اللهُ وَحْدَهُ لَا شَرِيكَ لَهُ، لَهُ الْمُلْكُ وَلَهُ الْحَمْدُ وَهُوَ عَلَى كُلِّ شَيْءٍ قَدِيرٌ. رَبِّ أَسْأَلُكَ خَيْرَ مَا فِي هَذِهِ اللَّيْلَةِ وَخَيْرَ مَا بَعْدَهَا، وَأَعُوذُ بِكَ مِنْ شَرِّ مَا فِي هَذِهِ اللَّيْلَةِ وَشَرِّ مَا بَعْدَهَا، رَبِّ أَعُوذُ بِكَ مِنَ الْكَسَلِ، وَسُوءِ الْكِبَرِ، رَبِّ أَعُوذُ بِكَ مِنْ عَذَابٍ فِي النَّارِ وَعَذَابٍ فِي الْقَبْرِ.",
      transliteration:
          "Amsaynaa wa 'amsayal-mulku lillaahi walhamdu lillaahi, laa 'ilaaha 'illallaahu wahdahu laa shareeka lahu, lahul-mulku wa lahul-hamdu wa Huwa 'alaa kulli shay'in Qadeer. Rabbi 'as'aluka khayra maa fee hadhihil-laylati wa khayra maa ba'dahaa, wa 'a'oodhu bika min sharri maa fee hadhihil-laylati wa sharri maa ba'dahaa, Rabbi 'a'oodhu bika minal-kasali wa soo'il-kibar, Rabbi 'a'oodhu bika min 'adhaabin fin-naari wa 'adhaabin fil-qabr.",
      translation:
          "We have entered the evening and at this very time the whole universe belongs to Allah, and all praise is for Allah. There is no deity but Allah, Alone, with no partner. His is the sovereignty and His is the praise, and He is Able to do all things. My Lord, I ask You for the good of this night and the good of what follows it, and I seek refuge in You from the evil of this night and the evil of what follows it. My Lord, I seek refuge in You from laziness and senility. My Lord, I seek refuge in You from punishment in the Fire and punishment in the grave.",
      count: 1,
      reference: "Muslim 2723",
    ),
    AzkarItem(
      id: "e6",
      arabic:
          "اللَّهُمَّ أَنْتَ رَبِّي لَا إِلَهَ إِلَّا أَنْتَ، خَلَقْتَنِي وَأَنَا عَبْدُكَ، وَأَنَا عَلَى عَهْدِكَ وَوَعْدِكَ مَا اسْتَطَعْتُ، أَعُوذُ بِكَ مِنْ شَرِّ مَا صَنَعْتُ، أَبُوءُ لَكَ بِنِعْمَتِكَ عَلَيَّ، وَأَبُوءُ بِذَنْبِي فَاغْفِرْ لِي فَإِنَّهُ لَا يَغْفِرُ الذُّنُوبَ إِلَّا أَنْتَ.",
      transliteration:
          "Allaahumma 'Anta Rabbee laa 'ilaaha 'illaa 'Anta, khalaqtanee wa 'anaa 'abduka, wa 'anaa 'alaa 'ahdika wa wa'dika mas-tata'tu, 'a'oodhu bika min sharri maa sana'tu, 'aboo'u laka bini'matika 'alayya, wa 'aboo'u bidhanbee faghfir lee fa'innahu laa yaghfirudh-dhunooba 'illaa 'Anta.",
      translation:
          "O Allah, You are my Lord, there is no deity but You. You created me and I am Your servant, and I am faithful to Your covenant and promise as much as I am able. I seek refuge in You from the evil of what I have done. I acknowledge before You Your favor upon me, and I acknowledge my sin, so forgive me, for indeed, no one forgives sins except You. (Sayyid al-Istighfar)",
      count: 1,
      reference: "Al-Bukhari 6306",
    ),
    AzkarItem(
      id: "e7",
      arabic:
          "اللَّهُمَّ بِكَ أَمْسَيْنَا، وَبِكَ أَصْبَحْنَا، وَبِكَ نَحْيَا، وَبِكَ نَمُوتُ وَإِلَيْكَ النُّشُورُ.",
      transliteration:
          "Allaahumma bika 'amsaynaa, wa bika 'asbahnaa, wa bika nahyaa, wa bika namootu wa 'ilaykan-nushoor.",
      translation:
          "O Allah, by Your leave we have reached the evening and by Your leave we have reached the morning, by Your leave we live and by Your leave we die, and unto You is our resurrection.",
      count: 1,
      reference: "Al-Tirmidhi 3391",
    ),
    AzkarItem(
      id: "e8",
      arabic:
          "بِسْمِ اللَّهِ الَّذِي لَا يَضُرُّ مَعَ اسْمِهِ شَيْءٌ فِي الْأَرْضِ وَلَا فِي السَّمَاءِ وَهُوَ السَّمِيعُ الْعَلِيمُ.",
      transliteration:
          "Bismillaahil-ladhee laa yadhurru ma'as-mihi shay'un fil-'ardhi wa laa fis-samaa'i wa Huwas-Samee'ul-'Aleem.",
      translation:
          "In the Name of Allah, Who with His Name nothing can cause harm in the earth nor in the heavens, and He is the All-Hearing, the All-Knowing.",
      count: 3,
      reference: "Abu Dawud 5088",
    ),
    AzkarItem(
      id: "e9",
      arabic:
          "اللَّهُمَّ عَالِمَ الْغَيْبِ وَالشَّهَادَةِ، فَاطِرَ السَّمَاوَاتِ وَالْأَرْضِ، رَبَّ كُلِّ شَيْءٍ وَمَلِيكَهُ، أَشْهَدُ أَنْ لَا إِلَهَ إِلَّا أَنْتَ، أَعُوذُ بِكَ مِنْ شَرِّ نَفْسِي وَمِنْ شَرِّ الشَّيْطَانِ وَشِرْكِهِ، وَأَنْ أَقْتَرِفَ عَلَى نَفْسِي سُوءًا، أَوْ أَجُرَّهُ إِلَى مُسْلِمٍ.",
      transliteration:
          "Allaahumma 'Aalimal-ghaybi wash-shahaadah, Faatiras-samaawaati wal-'ardh, Rabba kulli shay'in wa Maleekah, 'ash-hadu 'an laa 'ilaaha 'illaa 'Anta, 'a'oodhu bika min sharri nafsee wa min sharrish-Shaytaani wa shirkih, wa 'an 'aqtarifa 'alaa nafsee soo'an, 'aw 'ajurrahu 'ilaa muslim.",
      translation:
          "O Allah, Knower of the unseen and the seen, Creator of the heavens and the earth, Lord and Sovereign of all things, I bear witness that none has the right to be worshipped except You. I seek refuge in You from the evil of my soul and from the evil of Shaytan and his shirk, and from committing an evil against myself or bringing it upon a Muslim.",
      count: 1,
      reference: "Abu Dawud 5067; At-Tirmidhi 3392, 3529; An-Nasa'i 7699",
    ),
    AzkarItem(
      id: "e10",
      arabic:
          "لَا إِلَهَ إِلَّا اللَّهُ وَحْدَهُ لَا شَرِيكَ لَهُ، لَهُ الْمُلْكُ وَلَهُ الْحَمْدُ وَهُوَ عَلَى كُلِّ شَيْءٍ قَدِيرٌ.",
      transliteration:
          "Laa 'ilaaha 'illallaahu wahdahu laa shareeka lah, lahul-mulku wa lahul-hamdu wa Huwa 'alaa kulli shay'in Qadeer.",
      translation:
          "There is no deity worthy of worship except Allah alone, without any partner. To Him belongs sovereignty, to Him belongs all praise, and He is over all things Omnipotent.",
      count: 100,
      reference: "Al-Bukhari 3293; Muslim 2691 (Sahih) — recite 100x daily",
    ),
    AzkarItem(
      id: "e11",
      arabic: "أَعُوذُ بِكَلِمَاتِ اللَّهِ التَّامَّاتِ مِنْ شَرِّ مَا خَلَقَ.",
      transliteration:
          "A'oodhu bikalimaatillaahit-taammaati min sharri maa khalaq.",
      translation:
          "I seek refuge in the perfect words of Allah from the evil of what He has created.",
      count: 3,
      reference:
          "Al-Tirmidhi 3/187 - Protected from poisonous bites and general evil at night.",
    ),
    AzkarItem(
      id: "e12",
      arabic: "سُبْحَانَ اللَّهِ وَبِحَمْدِهِ.",
      transliteration: "Subhaanallaahi wa bihamdih.",
      translation: "Glory be to Allah and His is the praise.",
      count: 100,
      reference: "Muslim 2691; Al-Bukhari 6405 - Sins are wiped away even if they are like the foam of the sea, a hundred times a day; in the morning and evening: Muslim 2692.",
    ),
    AzkarItem(
      id: "e13",
      arabic:
          "اللَّهُمَّ عَافِنِي فِي بَدَنِي، اللَّهُمَّ عَافِنِي فِي سَمْعِي، اللَّهُمَّ عَافِنِي فِي بَصَرِي، لَا إِلَهَ إِلَّا أَنْتَ. اللَّهُمَّ إِنِّي أَعُوذُ بِكَ مِنَ الْكُفْرِ وَالْفَقْرِ، وَأَعُوذُ بِكَ مِنْ عَذَابِ الْقَبْرِ، لَا إِلَهَ إِلَّا أَنْتَ.",
      transliteration:
          "Allaahumma 'aafinee fee badanee, Allaahumma 'aafinee fee sam'ee, Allaahumma 'aafinee fee basaree, laa 'ilaaha 'illaa 'Anta. Allaahumma 'innee 'a'oodhu bika minal-kufri wal-faqr, wa 'a'oodhu bika min 'adhaabil-qabr, laa 'ilaaha 'illaa 'Anta.",
      translation:
          "O Allah, grant my body health, my hearing health, my sight health. There is no deity but You. O Allah, I seek refuge in You from disbelief and poverty, and I seek refuge in You from the punishment of the grave. There is no deity but You.",
      count: 3,
      reference: "Abu Dawud 5090 (Hasan in chain - Al-Albani)",
    ),
    AzkarItem(
      id: "e14",
      arabic:
          "اللَّهُمَّ إِنِّي أَسْأَلُكَ الْعَفْوَ وَالْعَافِيَةَ فِي الدُّنْيَا وَالْآخِرَةِ، اللَّهُمَّ إِنِّي أَسْأَلُكَ الْعَفْوَ وَالْعَافِيَةَ فِي دِينِي وَدُنْيَايَ وَأَهْلِي وَمَالِي، اللَّهُمَّ اسْتُرْ عَوْرَاتِي وَآمِنْ رَوْعَاتِي، اللَّهُمَّ احْفَظْنِي مِنْ بَيْنِ يَدَيَّ وَمِنْ خَلْفِي وَعَنْ يَمِينِي وَعَنْ شِمَالِي وَمِنْ فَوْقِي، وَأَعُوذُ بِعَظَمَتِكَ أَنْ أُغْتَالَ مِنْ تَحْتِي.",
      transliteration:
          "Allaahumma 'innee 'as'alukal-'afwa wal-'aafiyata fid-dunyaa wal-'aakhirah, Allaahumma 'innee 'as'alukal-'afwa wal-'aafiyata fee deenee wa dunyaaya wa 'ahlee wa maalee, Allaahummas-tur 'awraatee wa 'aamin raw'aatee, Allaahummah-fadhnee min bayni yadayya wa min khalfee wa 'an yameenee wa 'an shimaalee wa min fawqee, wa 'a'oodhu bi'adhamatika 'an 'ughtaala min tahtee.",
      translation:
          "O Allah, I ask You for pardon and well-being in this world and the next. O Allah, I ask You for pardon and well-being in my religion, my worldly affairs, my family and my wealth. O Allah, conceal my faults and calm my fears. O Allah, guard me from in front, from behind, from my right, from my left and from above, and I seek refuge in Your greatness from being taken from beneath me.",
      count: 1,
      reference: "Abu Dawud 5074; Ibn Majah 3871 (Sahih - Al-Albani)",
    ),
    AzkarItem(
      id: "e15",
      arabic: "أَسْتَغْفِرُ اللَّهَ وَأَتُوبُ إِلَيْهِ.",
      transliteration: "Astaghfirullaaha wa 'atoobu 'ilayh.",
      translation: "I seek the forgiveness of Allah and I turn to Him in repentance.",
      count: 100,
      reference: "Muslim 2702 (Sahih) — a hundred times a day",
    ),
    AzkarItem(
      id: "e17",
      arabic:
          "يَا حَيُّ يَا قَيُّومُ بِرَحْمَتِكَ أَسْتَغِيثُ أَصْلِحْ لِي شَأْنِي كُلَّهُ وَلَا تَكِلْنِي إِلَى نَفْسِي طَرْفَةَ عَيْنٍ.",
      transliteration:
          "Yaa Hayyu yaa Qayyoomu birahmatika 'astagheethu 'aslih lee sha'nee kullahu wa laa takilnee 'ilaa nafsee tarfata 'aynin.",
      translation:
          "O Ever Living One, O Self-Sustaining One, in Your mercy I seek relief. Correct all of my affairs for me and do not leave me to myself even for the blink of an eye.",
      count: 1,
      reference: "An-Nasa'i, Amal al-Yawm 570; Sahihah 227",
    ),

  ];

  static final List<AzkarItem> postPrayer = [
    AzkarItem(
      id: "p1",
      arabic:
          "أَسْتَغْفِرُ اللهَ ، أَسْتَغْفِرُ اللهَ ، أَسْتَغْفِرُ اللهَ. اللَّهُمَّ أَنْتَ السَّلَامُ وَمِنْكَ السَّلَامُ، تَبَارَكْتَ يَا ذَا الْجَلَالِ وَالْإِكْرَامِ.",
      transliteration:
          "Astaghfirullaah, Astaghfirullaah, Astaghfirullaah. Allaahumma 'Antas-Salaamu wa minkas-salaamu, tabaarakta yaa Dhal-Jalaali wal-'Ikraam.",
      translation:
          "I seek the forgiveness of Allah (three times). O Allah, You are Peace and from You comes peace. Blessed are You, O Owner of majesty and honor.",
      count: 1,
      reference: "Muslim 591",
    ),
    AzkarItem(
      id: "p2",
      arabic:
          "لَا إِلَهَ إِلَّا اللهُ وَحْدَهُ لَا شَرِيكَ لَهُ، لَهُ الْمُلْكُ وَلَهُ الْحَمْدُ وَهُوَ عَلَى كُلِّ شَيْءٍ قَدِيرٌ، لَا حَوْلَ وَلَا قُوَّةَ إِلَّا بِاللهِ، لَا إِلَهَ إِلَّا اللهُ وَلَا نَعْبُدُ إِلَّا إِيَّاهُ، لَهُ النِّعْمَةُ وَلَهُ الْفَضْلُ وَلَهُ الثَّنَاءُ الْحَسَنُ، لَا إِلَهَ إِلَّا اللهُ مُخْلِصِينَ لَهُ الدِّينَ وَلَوْ كَرِهَ الْكَافِرُونَ.",
      transliteration:
          "Laa 'ilaaha 'illallaahu wahdahu laa shareeka lahu, lahul-mulku wa lahul-hamdu wa Huwa 'alaa kulli shay'in Qadeer. Laa hawla wa laa quwwata 'illaa billaah, laa 'ilaaha 'illallaahu wa laa na'budu 'illaa 'iyyaah, lahun-ni'matu wa lahul-fadhlu wa lahuth-thanaa'ul-hasan, laa 'ilaaha 'illallaahu mukhliseena lahud-deena wa law karihal-kaafiroon.",
      translation:
          "There is no deity but Allah Alone, with no partner. His is the sovereignty and His is the praise, and He is Able to do all things. There is no might or power except with Allah. There is no deity but Allah, and we worship none but Him. To Him belongs all favor, grace, and noble praise. There is no deity but Allah, to Whom we are sincere in devotion, even if the disbelievers dislike it.",
      count: 1,
      reference: "Muslim 594",
    ),
    AzkarItem(
      id: "p3",
      arabic:
          "اللَّهُمَّ لَا مَانِعَ لِمَا أَعْطَيْتَ، وَلَا مُعْطِيَ لِمَا مَنَعْتَ، وَلَا يَنْفَعُ ذَا الْجَدِّ مِنْكَ الْجَدُّ.",
      transliteration:
          "Allaahumma laa maani'a limaa 'a'tayta, wa laa mu'tiya limaa mana'ta, wa laa yanfa'u dhal-jaddi minkal-jadd.",
      translation:
          "O Allah, none can prevent what You have given, and none can give what You have prevented, and no wealth or majesty can benefit its possessor against You.",
      count: 1,
      reference: "Al-Bukhari 844, Muslim 593",
    ),
    AzkarItem(
      id: "p4",
      arabic:
          "اللَّهُمَّ أَعِنِّي عَلَى ذِكْرِكَ، وَشُكْرِكَ، وَحُسْنِ عِبَادَتِكَ.",
      transliteration:
          "Allaahumma 'a'innee 'alaa dhikrika, wa shukrika, wa husni 'ibaadatik.",
      translation:
          "O Allah, help me to remember You, to give thanks to You, and to worship You in the best manner.",
      count: 1,
      reference: "Abu Dawud 1522, An-Nasa'i 1303",
    ),
    AzkarItem(
      id: "p5",
      arabic: "سُبْحَانَ اللهِ ، وَالْحَمْدُ للهِ ، وَاللهُ أَكْبَرُ.",
      transliteration: "Subhaanallaah, Walhamdulillaah, Wallaahu 'Akbar.",
      translation:
          "Glory be to Allah, Praise be to Allah, Allah is the Greatest. (Recited 33 times each)",
      count: 33,
      reference: "Muslim 597",
    ),
    AzkarItem(
      id: "p6",
      arabic:
          "لَا إِلَهَ إِلَّا اللهُ وَحْدَهُ لَا شَرِيكَ لَهُ، لَهُ الْمُلْكُ وَلَهُ الْحَمْدُ وَهُوَ عَلَى كُلِّ شَيْءٍ قَدِيرٌ.",
      transliteration:
          "Laa 'ilaaha 'illallaahu wahdahu laa shareeka lahu, lahul-mulku wa lahul-hamdu wa Huwa 'alaa kulli shay'in Qadeer.",
      translation:
          "There is no deity but Allah Alone, with no partner. His is the sovereignty and His is the praise, and He is Able to do all things. (Recite once after Tasbih to complete 100)",
      count: 1,
      reference: "Muslim 597",
    ),
    AzkarItem(
      id: "p7",
      arabic:
          "اللَّهُ لَا إِلَٰهَ إِلَّا هُوَ الْحَيُّ الْقَيُّومُ ۚ لَا تَأْخُذُهُ سِنَةٌ وَلَا نَوْمٌ ۚ لَّهُ مَا فِي السَّمَاوَاتِ وَمَا فِي الْأَرْضِ ۚ مَن ذَا الَّذِي يَشْفَعُ عِندَهُ إِلَّا بِإِذْنِهِ ۚ يَعْلَمُ مَا بَيْنَ أَيْدِيهِمْ وَمَا خَلْفَهُمْ ۚ وَلَا يُحِيطُونَ بِشَيْءٍ مِّنْ عِلْمِهِ إِلَّا بِمَا شَاءَ ۚ وَسِعَ كُرْسِيُّهُ السَّمَاوَاتِ وَالْأَرْضَ ۚ وَلَا يَئُودُهُ حِفْظُهُمَا ۚ وَهُوَ الْعَلِيُّ الْعَظِيمُ.",
      transliteration:
          "Allaahahu laa 'ilaaha 'illaa Huwal-Hayyul-Qayyoom, laa ta'khudhuhu sinatun wa laa nawm, lahu maa fis-samaawaati wa maa fil-'ardh, man dhal-ladhee yashfa'u 'indahu 'illaa bi'idhnih, ya'lamu maa bayna 'aydeehim wa maa khalfahum, wa laa yuheetoona bishay'im-min 'ilmihi 'illaa bimaa shaa'a, wasi'a kursiyyuhus-samaawaati wal-'ardh, wa laa ya'ooduhu hifdhuhumaa, wa Huwal-'Aliyyul-'Adheem.",
      translation:
          "Allahu! There is no deity but He, the Living, the Sustainer of all. Neither drowsiness overtakes Him nor sleep. To Him belongs whatever is in the heavens and whatever is on the earth. Who is it that can intercede with Him except by His permission? He knows what is before them and what will be after them, and they encompass not a thing of His knowledge except for what He wills. His Kursi extends over the heavens and the earth, and their preservation tires Him not. And He is the Most High, the Most Great. (Ayat al-Kursi)",
      count: 1,
      reference: "An-Nasa'i - Recited after every obligatory prayer.",
    ),
    AzkarItem(
      id: "p8",
      arabic:
          "بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ. قُلْ هُوَ اللَّهُ أَحَدٌ. اللَّهُ الصَّمَدُ. لَمْ يَلِدْ وَلَمْ يُولَدْ. وَلَمْ يَكُن لَّهُ كُفُوًا أَحَدٌ. بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ. قُلْ أَعُوذُ بِرَبِّ الْفَلَقِ. مِن شَرِّ مَا خَلَقَ. وَمِن شَرِّ غَاسِقٍ إِذَا وَقَبَ. وَمِن شَرِّ النَّفَّاثَاتِ فِي الْعُقَدِ. وَمِن شَرِّ حَاسِدٍ إِذَا حَسَدَ. بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ. قُلْ أَعُوذُ بِرَبِّ النَّاسِ. مَلِكِ النَّاسِ. إِلَٰهِ النَّاسِ. مِن شَرِّ الْوَسْوَاسِ الْخَنَّاسِ. الَّذِي يُوَسْوِسُ فِي صُدُورِ النَّاسِ. مِنَ الْجِنَّةِ وَالنَّاسِ.",
      transliteration:
          "Bismillaahir-Rahmaanir-Raheem. Qul Huwallaahu 'Ahad. Allaahus-Samad. Lam yalid wa lam yoolad. Wa lam yakul-lahu kufuwan 'ahad. Bismillaahir-Rahmaanir-Raheem. Qul 'a'oodhu birabbil-falaq... Bismillaahir-Rahmaanir-Raheem. Qul 'a'oodhu birabbin-naas...",
      translation: "Surah Al-Ikhlas, Surah Al-Falaq, and Surah An-Nas.",
      count: 1,
      reference:
          "Abu Dawud & Al-Tirmidhi - Recited after every obligatory prayer.",
    ),

  ];

  static final List<AzkarItem> daily = [
    AzkarItem(
      id: "d3",
      arabic:
          "الْحَمْدُ لِلَّهِ الَّذِي أَحْيَانَا بَعْدَ مَا أَمَاتَنَا وَإِلَيْهِ النُّشُورُ.",
      transliteration:
          "Alhamdu lillaahil-ladhee 'ahyaanaa ba'da maa 'amaatanaa wa 'ilayhin-nushoor.",
      translation:
          "All praise is for Allah who gave us life after He had caused us to die, and to Him is the return. (On waking)",
      count: 1,
      reference: "Al-Bukhari 6312; Muslim 2711",
    ),
    AzkarItem(
      id: "d1",
      arabic:
          "بِسْمِ اللَّهِ، تَوَكَّلْتُ عَلَى اللَّهِ، وَلَا حَوْلَ وَلَا قُوَّةَ إِلَّا بِاللَّهِ.",
      transliteration:
          "Bismillaahi, tawakkaltu 'alallaahi, wa laa hawla wa laa quwwata 'illaa billaah.",
      translation:
          "In the name of Allah, I place my trust in Allah, and there is no might or power except with Allah. (Dua when leaving home)",
      count: 1,
      reference: "Abu Dawud 5095",
    ),
    AzkarItem(
      id: "le1",
      arabic: "سُبْحَانَ الَّذِي سَخَّرَ لَنَا هَذَا وَمَا كُنَّا لَهُ مُقْرِنِينَ. وَإِنَّا إِلَى رَبِّنَا لَمُنْقَلِبُونَ.",
      transliteration: "Subhaanal-ladhee sakhkhara lanaa haadhaa wa maa kunnaa lahu muqrineen. Wa 'innaa 'ilaa Rabbinaa lamunqaliboon.",
      translation: "Glory be to the One who has subjected this for us, for we could never have accomplished it. And indeed, to our Lord we will return. (When mounting a vehicle / travel)",
      count: 1,
      reference: "Surah Az-Zukhruf 43:13-14",
    ),
    AzkarItem(
      id: "d4",
      arabic: "اللَّهُمَّ إِنِّي أَعُوذُ بِكَ مِنَ الْخُبُثِ وَالْخَبَائِثِ.",
      transliteration: "Allaahumma 'innee 'a'oodhu bika minal-khubuthi wal-khabaa'ith.",
      translation:
          "O Allah, I seek refuge in You from male and female devils. (On entering the toilet)",
      count: 1,
      reference: "Al-Bukhari 142",
    ),
    AzkarItem(
      id: "d5",
      arabic: "غُفْرَانَكَ.",
      transliteration: "Ghufraanak.",
      translation: "Your forgiveness. (On leaving the toilet)",
      count: 1,
      reference: "Abu Dawud 30 (Sahih - Al-Albani)",
    ),
    AzkarItem(
      id: "d6",
      arabic: "بِسْمِ اللَّهِ أَوَّلَهُ وَآخِرَهُ.",
      transliteration: "Bismillaahi 'awwalahu wa 'aakhirah.",
      translation:
          "In the name of Allah at its beginning and its end. (Said over food if you forgot to name Allah first)",
      count: 1,
      reference: "At-Tirmidhi 1858 (Sahih - Darussalam)",
    ),
    AzkarItem(
      id: "d7",
      arabic:
          "الْحَمْدُ لِلَّهِ الَّذِي أَطْعَمَنِي هَذَا وَرَزَقَنِيهِ مِنْ غَيْرِ حَوْلٍ مِنِّي وَلَا قُوَّةٍ.",
      transliteration:
          "Alhamdu lillaahil-ladhee 'at'amanee haadhaa wa razaqaneehi min ghayri hawlin minnee wa laa quwwah.",
      translation:
          "All praise is for Allah who fed me this and provided it for me without any strength or power on my part. (After eating)",
      count: 1,
      reference: "At-Tirmidhi 3458 (Hasan - Darussalam)",
    ),
    AzkarItem(
      id: "d8",
      arabic:
          "اللَّهُمَّ لَكَ الْحَمْدُ أَنْتَ كَسَوْتَنِيهِ، أَسْأَلُكَ مِنْ خَيْرِهِ وَخَيْرِ مَا صُنِعَ لَهُ، وَأَعُوذُ بِكَ مِنْ شَرِّهِ وَشَرِّ مَا صُنِعَ لَهُ.",
      transliteration:
          "Allaahumma lakal-hamdu 'Anta kasawtaneeh, 'as'aluka min khayrihi wa khayri maa suni'a lah, wa 'a'oodhu bika min sharrihi wa sharri maa suni'a lah.",
      translation:
          "O Allah, praise is Yours; You clothed me with it. I ask You for its good and the good of what it was made for, and I seek refuge in You from its evil and the evil of what it was made for. (On wearing a new garment)",
      count: 1,
      reference: "Abu Dawud 4020 (Sahih - Al-Albani)",
    ),
    AzkarItem(
      id: "le5",
      arabic: "الْحَمْدُ لِلَّهِ الَّذِي كَسَانِي هَذَا الثَّوْبَ وَرَزَقَنِيهِ مِنْ غَيْرِ حَوْلٍ مِنِّي وَلَا قُوَّةٍ.",
      transliteration: "Alhamdu lillaahil-ladhee kasaanee haadhaath-thawba wa razaqaneehi min ghayri hawlim-minnee wa laa quwwah.",
      translation: "All praise is for Allah who clothed me with this garment and provided it for me without any might or power from me. (When wearing new clothes)",
      count: 1,
      reference: "Abu Dawud 4023",
    ),
    AzkarItem(
      id: "d9",
      arabic:
          "الْحَمْدُ لِلَّهِ، فَيَقُولُ لَهُ أَخُوهُ: يَرْحَمُكَ اللَّهُ، فَيَقُولُ: يَهْدِيكُمُ اللَّهُ وَيُصْلِحُ بَالَكُمْ.",
      transliteration:
          "Alhamdu lillaah. — Yarhamukallaah. — Yahdeekumullaahu wa yuslihu baalakum.",
      translation:
          "All praise is for Allah (when you sneeze). Your brother says: may Allah have mercy on you. You reply: may Allah guide you and set your affairs right. (The sneeze and its reply)",
      count: 1,
      reference: "Al-Bukhari 6224",
    ),
    AzkarItem(
      id: "d10",
      arabic: "أَعُوذُ بِاللَّهِ مِنَ الشَّيْطَانِ.",
      transliteration: "'A'oodhu billaahi minash-shaytaan.",
      translation:
          "I seek refuge in Allah from the devil. (Said when anger rises, or when a whisper comes)",
      count: 1,
      reference: "Al-Bukhari 3282",
    ),
    AzkarItem(
      id: "le7",
      arabic: "بِسْمِ اللَّهِ، اللَّهُمَّ جَنِّبْنَا الشَّيْطَانَ وَجَنِّبِ الشَّيْطَانَ مَا رَزَقْتَنَا.",
      transliteration: "Bismillaahi, Allaahumma jannibnash-shaytaana wa jannibish-shaytaana maa razaqtanaa.",
      translation: "In the name of Allah. O Allah, keep Satan away from us and keep Satan away from what You provide us. (Before intimate relations)",
      count: 1,
      reference: "Al-Bukhari 141, Muslim 1434",
    ),
    AzkarItem(
      id: "d21",
      arabic: "صَيِّبًا نَافِعًا.",
      transliteration: "Sayyiban naafi'aa.",
      translation: "A beneficial rain. (When the Prophet saw rain he said this)",
      count: 1,
      reference: "Al-Bukhari 1032",
    ),
    AzkarItem(
      id: "le8",
      arabic: "إِنَّا لِلَّهِ وَإِنَّا إِلَيْهِ رَاجِعُونَ. اللَّهُمَّ أْجُرْنِي فِي مُصِيبَتِي وَأَخْلِفْ لِي خَيْرًا مِنْهَا.",
      transliteration: "'Innaa lillaahi wa 'innaa 'ilayhi raaji'oon. Allaahumma'jurni fee museebatee wa 'akhlif lee khayran minhaa.",
      translation: "Indeed, to Allah we belong and to Him we shall return. O Allah, reward me in my affliction and replace it with something better. (When a calamity strikes)",
      count: 1,
      reference: "Muslim 918",
    ),
    AzkarItem(
      id: "d2",
      arabic:
          "رَبَّنَا آتِنَا فِي الدُّنْيَا حَسَنَةً وَفِي الْآخِرَةِ حَسَنَةً وَقِنَا عَذَابَ النَّارِ.",
      transliteration:
          "Rabbanaa 'aatinaa fid-dunyaa hasanatan wa fil-'Aakhirati hasanatan wa qinaa 'adhaaban-Naar.",
      translation:
          "Our Lord, give us in this world [that which is] good and in the Hereafter [that which is] good and protect us from the punishment of the Fire.",
      count: 1,
      reference: "Surah Al-Baqarah 2:201",
    ),
    AzkarItem(
      id: "d11",
      arabic: "أَسْتَغْفِرُ اللَّهَ وَأَتُوبُ إِلَيْهِ.",
      transliteration: "'Astaghfirullaaha wa 'atoobu 'ilayh.",
      translation:
          "I seek the forgiveness of Allah and turn to Him in repentance. (The Prophet said he said it more than seventy times a day)",
      count: 100,
      reference: "Al-Bukhari 6307",
    ),
    AzkarItem(
      id: "d13",
      arabic: "سُبْحَانَ اللَّهِ وَبِحَمْدِهِ.",
      transliteration: "Subhaanallaahi wa bihamdih.",
      translation:
          "Glory be to Allah and praise be to Him. (Whoever says it a hundred times a day, his sins fall away even if they are like the foam of the sea)",
      count: 100,
      reference: "Muslim 2691",
    ),
    AzkarItem(
      id: "d14",
      arabic: "لَا حَوْلَ وَلَا قُوَّةَ إِلَّا بِاللَّهِ.",
      transliteration: "Laa hawla wa laa quwwata 'illaa billaah.",
      translation:
          "There is no might and no power except with Allah. (A treasure from the treasures of Paradise)",
      count: 1,
      reference: "Al-Bukhari 6384",
    ),
    AzkarItem(
      id: "d15",
      arabic: "سُبْحَانَ اللَّهِ الْعَظِيمِ، سُبْحَانَ اللَّهِ وَبِحَمْدِهِ.",
      transliteration: "Subhaanallaahil-'Adheem, subhaanallaahi wa bihamdih.",
      translation:
          "Glory be to Allah the Mighty, glory be to Allah and praise be to Him. (Two words light on the tongue, heavy in the balance, beloved to the Most Merciful)",
      count: 1,
      reference: "Al-Bukhari 6406",
    ),
    AzkarItem(
      id: "d16",
      arabic: "سُبْحَانَ اللَّهِ، وَالْحَمْدُ لِلَّهِ، وَلَا إِلَهَ إِلَّا اللَّهُ، وَاللَّهُ أَكْبَرُ.",
      transliteration: "Subhaanallaah, walhamdu lillaah, wa laa 'ilaaha 'illallaah, wallaahu 'akbar.",
      translation:
          "Glory be to Allah, praise be to Allah, there is no god but Allah, and Allah is the Greatest. (The most beloved words to Allah; it does not matter which you begin with)",
      count: 1,
      reference: "Muslim 2137",
    ),
    AzkarItem(
      id: "d18",
      arabic: "اللَّهُمَّ إِنِّي أَسْأَلُكَ الْهُدَى وَالتُّقَى وَالْعَفَافَ وَالْغِنَى.",
      transliteration: "Allaahumma 'innee 'as'alukal-hudaa wat-tuqaa wal-'afaafa wal-ghinaa.",
      translation:
          "O Allah, I ask You for guidance, piety, chastity and contentment. (The Prophet used to say it)",
      count: 1,
      reference: "Muslim 2721",
    ),
    AzkarItem(
      id: "d17",
      arabic:
          "اللَّهُمَّ إِنِّي أَعُوذُ بِكَ مِنَ الْهَمِّ وَالْحَزَنِ، وَالْعَجْزِ وَالْكَسَلِ، وَالْجُبْنِ وَالْبُخْلِ، وَضَلَعِ الدَّيْنِ، وَغَلَبَةِ الرِّجَالِ.",
      transliteration:
          "Allaahumma 'innee 'a'oodhu bika minal-hammi wal-hazan, wal-'ajzi wal-kasal, wal-jubni wal-bukhl, wa dala'id-dayni wa ghalabatir-rijaal.",
      translation:
          "O Allah, I seek refuge in You from worry and grief, from weakness and laziness, from cowardice and miserliness, from the burden of debt and from being overpowered by others. (The Prophet said it often)",
      count: 1,
      reference: "Al-Bukhari 6369",
    ),
    AzkarItem(
      id: "d19",
      arabic: "اللَّهُمَّ اكْفِنِي بِحَلَالِكَ عَنْ حَرَامِكَ، وَأَغْنِنِي بِفَضْلِكَ عَمَّنْ سِوَاكَ.",
      transliteration: "Allaahummak-finee bihalaalika 'an haraamik, wa 'aghninee bifadlika 'amman siwaak.",
      translation:
          "O Allah, suffice me with what You have made lawful against what You have made unlawful, and make me independent of everyone but You. (Taught for a man burdened by debt)",
      count: 1,
      reference: "At-Tirmidhi 3563 (Hasan - Darussalam)",
    ),
    AzkarItem(
      id: "d12",
      arabic:
          "اللَّهُمَّ أَنْتَ رَبِّي لَا إِلَهَ إِلَّا أَنْتَ، خَلَقْتَنِي وَأَنَا عَبْدُكَ، وَأَنَا عَلَى عَهْدِكَ وَوَعْدِكَ مَا اسْتَطَعْتُ، أَعُوذُ بِكَ مِنْ شَرِّ مَا صَنَعْتُ، أَبُوءُ لَكَ بِنِعْمَتِكَ عَلَيَّ، وَأَبُوءُ لَكَ بِذَنْبِي، فَاغْفِرْ لِي، فَإِنَّهُ لَا يَغْفِرُ الذُّنُوبَ إِلَّا أَنْتَ.",
      transliteration:
          "Allaahumma 'Anta Rabbee laa 'ilaaha 'illaa 'Ant, khalaqtanee wa 'anaa 'abduk, wa 'anaa 'alaa 'ahdika wa wa'dika mastata't, 'a'oodhu bika min sharri maa sana't, 'aboo'u laka bini'matika 'alayy, wa 'aboo'u laka bidhanbee, faghfir lee fa'innahu laa yaghfirudh-dhunooba 'illaa 'Ant.",
      translation:
          "O Allah, You are my Lord, there is no god but You. You created me and I am Your servant, and I keep Your covenant and promise as much as I can. I seek refuge in You from the evil I have done. I acknowledge Your favour on me and I acknowledge my sin, so forgive me, for no one forgives sins but You. (Sayyid al-Istighfar: whoever says it in the day or the night, certain of it, and dies that day or night, is of the people of Paradise)",
      count: 1,
      reference: "Al-Bukhari 6306",
    ),
    AzkarItem(
      id: "d20",
      arabic:
          "اللَّهُمَّ عَافِنِي فِي بَدَنِي، اللَّهُمَّ عَافِنِي فِي سَمْعِي، اللَّهُمَّ عَافِنِي فِي بَصَرِي، لَا إِلَهَ إِلَّا أَنْتَ.",
      transliteration:
          "Allaahumma 'aafinee fee badanee, Allaahumma 'aafinee fee sam'ee, Allaahumma 'aafinee fee basaree, laa 'ilaaha 'illaa 'Ant.",
      translation:
          "O Allah, grant my body health, O Allah, grant my hearing health, O Allah, grant my sight health. There is no god but You. (Said three times in the morning and three times in the evening)",
      count: 3,
      reference: "Abu Dawud 5090 (Hasan in chain - Al-Albani)",
    ),

  ];

  // ========== SLEEP / WAKING AZKAR ==========
  static final List<AzkarItem> sleepWaking = [
    AzkarItem(
      id: "sw1",
      arabic: "بِاسْمِكَ اللَّهُمَّ أَمُوتُ وَأَحْيَا.",
      transliteration: "Bismika Allaahumma 'amootu wa 'ahyaa.",
      translation: "In Your name, O Allah, I die and I live. (Before sleeping)",
      count: 1,
      reference: "Al-Bukhari 6324",
    ),
    AzkarItem(
      id: "sw3",
      arabic: "اللَّهُمَّ أَسْلَمْتُ نَفْسِي إِلَيْكَ، وَوَجَّهْتُ وَجْهِي إِلَيْكَ، وَفَوَّضْتُ أَمْرِي إِلَيْكَ، وَأَلْجَأْتُ ظَهْرِي إِلَيْكَ، رَغْبَةً وَرَهْبَةً إِلَيْكَ، لَا مَلْجَأَ وَلَا مَنْجَا مِنْكَ إِلَّا إِلَيْكَ، آمَنْتُ بِكِتَابِكَ الَّذِي أَنْزَلْتَ، وَبِنَبِيِّكَ الَّذِي أَرْسَلْتَ.",
      transliteration: "Allaahumma 'aslamtu nafsee 'ilayka, wa wajjahtu wajhee 'ilayka, wa fawwadhtu 'amree 'ilayka, wa 'alja'tu dhahree 'ilayka, raghbatan wa rahbatan 'ilayka, laa malja'a wa laa manjaa minka 'illaa 'ilayka, 'aamantu bikitaabikal-ladhee 'anzalta, wa binabiyyikal-ladhee 'arsalta.",
      translation: "O Allah, I submit myself to You, I turn my face to You, I entrust my affairs to You, and I lean my back upon You, out of hope and fear of You. There is no refuge or escape from You except to You. I believe in Your Book which You have revealed and in Your Prophet whom You have sent. (Before sleeping — if you die that night, you die upon fitrah)",
      count: 1,
      reference: "Al-Bukhari 247, Muslim 2710",
    ),
    AzkarItem(
      id: "sw4",
      arabic: "سُبْحَانَ اللهِ (٣٣)، الْحَمْدُ لِلَّهِ (٣٣)، اللهُ أَكْبَرُ (٣٤).",
      transliteration: "Subhaanallaah (33x), Alhamdulillaah (33x), Allaahu 'Akbar (34x).",
      translation: "Glory be to Allah (33 times), Praise be to Allah (33 times), Allah is the Greatest (34 times). (Recite before sleeping — better than a servant to help you)",
      count: 100,
      reference: "Al-Bukhari 3705, Muslim 2727",
    ),
    AzkarItem(
      id: "sw5",
      arabic: "اللَّهُمَّ قِنِي عَذَابَكَ يَوْمَ تَبْعَثُ عِبَادَكَ.",
      transliteration: "Allaahumma qinee 'adhaabaka yawma tab'athu 'ibaadak.",
      translation: "O Allah, protect me from Your punishment on the Day You resurrect Your servants. (Before sleep)",
      count: 3,
      reference: "Abu Dawud 5045",
    ),
    AzkarItem(
      id: "sw6",
      arabic: "اللَّهُمَّ رَبَّ السَّمَاوَاتِ وَرَبَّ الْأَرْضِ وَرَبَّ الْعَرْشِ الْعَظِيمِ، رَبَّنَا وَرَبَّ كُلِّ شَيْءٍ، فَالِقَ الْحَبِّ وَالنَّوَى، وَمُنْزِلَ التَّوْرَاةِ وَالْإِنْجِيلِ وَالْفُرْقَانِ، أَعُوذُ بِكَ مِنْ شَرِّ كُلِّ شَيْءٍ أَنْتَ آخِذٌ بِنَاصِيَتِهِ، اللَّهُمَّ أَنْتَ الْأَوَّلُ فَلَيْسَ قَبْلَكَ شَيْءٌ، وَأَنْتَ الْآخِرُ فَلَيْسَ بَعْدَكَ شَيْءٌ، وَأَنْتَ الظَّاهِرُ فَلَيْسَ فَوْقَكَ شَيْءٌ، وَأَنْتَ الْبَاطِنُ فَلَيْسَ دُونَكَ شَيْءٌ، اقْضِ عَنَّا الدَّيْنَ وَأَغْنِنَا مِنَ الْفَقْرِ.",
      transliteration: "Allaahumma Rabbas-samaawaati wa Rabbal-'ardhi wa Rabbal-'Arshil-'Adheem, Rabbanaa wa Rabba kulli shay', Faaliqal-habbi wan-nawaa, wa Munzilat-Tawraati wal-'Injeeli wal-Furqaan, 'a'oodhu bika min sharri kulli shay'in 'Anta 'aakhidhun binaasiyatih. Allaahumma 'Antal-'Awwalu fa laysa qablaka shay', wa 'Antal-'Aakhiru fa laysa ba'daka shay', wa 'Antadh-Dhaahiru fa laysa fawqaka shay', wa 'Antal-Baatinu fa laysa doonaka shay', iqdhi 'annad-dayna wa 'aghninaa minal-faqr.",
      translation: "O Allah, Lord of the heavens and the earth and Lord of the Great Throne, our Lord and Lord of everything, Splitter of the grain and the date-stone, Revealer of the Torah, the Gospel, and the Furqan (Quran), I seek refuge in You from the evil of everything that You seize by the forelock. O Allah, You are the First, there is nothing before You; You are the Last, there is nothing after You; You are the Manifest, there is nothing above You; You are the Hidden, there is nothing beyond You. Settle our debt and enrich us from poverty. (Before sleep)",
      count: 1,
      reference: "Muslim 2713",
    ),
    AzkarItem(
      id: "sw2",
      arabic: "الْحَمْدُ لِلَّهِ الَّذِي أَحْيَانَا بَعْدَ مَا أَمَاتَنَا وَإِلَيْهِ النُّشُورُ.",
      transliteration: "Alhamdu lillaahil-ladhee 'ahyaanaa ba'da maa 'amaatanaa wa 'ilayhin-nushoor.",
      translation: "All praise is for Allah who gave us life after having taken it from us, and unto Him is the resurrection. (Upon waking up)",
      count: 1,
      reference: "Al-Bukhari 6312",
    ),

  ];

  // ========== SALAH-SPECIFIC AZKAR ==========
  static final List<AzkarItem> salahSpecific = [
    AzkarItem(
      id: "ss16",
      arabic: "أَشْهَدُ أَنْ لَا إِلَهَ إِلَّا اللهُ وَحْدَهُ لَا شَرِيكَ لَهُ، وَأَنَّ مُحَمَّدًا عَبْدُهُ وَرَسُولُهُ.",
      transliteration: "'Ash-hadu 'an laa 'ilaaha 'illallaahu wahdahu laa shareeka lah, wa 'anna Muhammadan 'abduhu wa Rasooluh.",
      translation: "I bear witness that there is no deity but Allah alone, with no partner, and that Muhammad is His servant and Messenger. (Said after finishing the wudu)",
      count: 1,
      reference: "Muslim 234; Abu Dawud 169 (Sahih - Al-Albani)",
    ),
    AzkarItem(
      id: "ss1",
      arabic: "اللَّهُمَّ رَبَّ هَذِهِ الدَّعْوَةِ التَّامَّةِ، وَالصَّلَاةِ الْقَائِمَةِ، آتِ مُحَمَّدًا الْوَسِيلَةَ وَالْفَضِيلَةَ، وَابْعَثْهُ مَقَامًا مَحمُودًا الَّذِي وَعَدْتَهُ.",
      transliteration: "Allaahumma Rabba haadhihid-da'watit-taammah, was-Salaatil-qaa'imah, 'aati Muhammadanil-waseelata wal-fadheelah, wab'athhu maqaaman mahmoodanil-ladhee wa'adtah.",
      translation: "O Allah, Lord of this perfect call and established prayer, grant Muhammad the Wasilah (a station in Paradise) and the Fadheelah (superiority over creation), and raise him to the Praised Station which You promised him. (After the Adhan)",
      count: 1,
      reference: "Al-Bukhari 614",
    ),
    AzkarItem(
      id: "ss3",
      arabic: "اللَّهُمَّ اغْفِرْ لِي ذُنُوبِي، وَافْتَحْ لِي أَبْوَابَ رَحْمَتِكَ.",
      transliteration: "Allaahummagh-fir lee dhunoobee, waftah lee 'abwaaba rahmatik.",
      translation: "O Allah, forgive my sins and open for me the doors of Your mercy. (When entering the masjid)",
      count: 1,
      reference: "Muslim 713",
    ),
    AzkarItem(
      id: "ss4",
      arabic: "اللَّهُمَّ إِنِّي أَسْأَلُكَ مِنْ فَضْلِكَ.",
      transliteration: "Allaahumma 'innee 'as'aluka min fadhlik.",
      translation: "O Allah, I ask You from Your bounty. (When leaving the masjid)",
      count: 1,
      reference: "Muslim 713",
    ),
    AzkarItem(
      id: "ss9",
      arabic: "سُبْحَانَكَ اللَّهُمَّ وَبِحَمْدِكَ، وَتَبَارَكَ اسْمُكَ، وَتَعَالَى جَدُّكَ، وَلَا إِلَهَ غَيْرُكَ.",
      transliteration: "Subhaanakallaahumma wa bihamdika, wa tabaarakasmuka, wa ta'aalaa jadduka, wa laa 'ilaaha ghayruk.",
      translation: "Glory be to You, O Allah, and praise be to You. Blessed is Your name, exalted is Your majesty, and there is no deity besides You. (Dua al-Istiftah, said at the start of the prayer)",
      count: 1,
      reference: "Abu Dawud 775 (Sahih - Al-Albani); At-Tirmidhi 243 (Hasan - Darussalam)",
    ),
    AzkarItem(
      id: "ss17",
      arabic: "اللهُ أَكْبَرُ.",
      transliteration: "Allaahu 'Akbar.",
      translation: "Allah is the Greatest. (Takbirat al-Ihram, said to begin the prayer)",
      count: 1,
      reference: "Abu Dawud 618 (Hasan Sahih - Al-Albani)",
    ),
    AzkarItem(
      id: "ss20",
      arabic:
          "اللَّهُمَّ بَاعِدْ بَيْنِي وَبَيْنَ خَطَايَايَ كَمَا بَاعَدْتَ بَيْنَ الْمَشْرِقِ وَالْمَغْرِبِ، اللَّهُمَّ نَقِّنِي مِنَ الْخَطَايَا كَمَا يُنَقَّى الثَّوْبُ الْأَبْيَضُ مِنَ الدَّنَسِ، اللَّهُمَّ اغْسِلْنِي مِنْ خَطَايَايَ بِالثَّلْجِ وَالْمَاءِ وَالْبَرَدِ.",
      transliteration:
          "Allaahumma baa'id baynee wa bayna khataayaaya kamaa baa'adta baynal-mashriqi wal-maghrib. Allaahumma naqqinee minal-khataayaa kamaa yunaqqath-thawbul-'abyadu minad-danas. Allaahummagh-silnee min khataayaaya bith-thalji wal-maa'i wal-barad.",
      translation:
          "O Allah, put a distance between me and my sins as You have put a distance between the East and the West. O Allah, cleanse me of my sins as a white garment is cleansed of dirt. O Allah, wash away my sins with snow, water and hail. (A second authentic form of the opening supplication)",
      count: 1,
      reference: "Al-Bukhari 744; Muslim 598",
    ),
    AzkarItem(
      id: "ss18",
      arabic: "بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ. الْحَمْدُ لِلَّهِ رَبِّ الْعَالَمِينَ. الرَّحْمَٰنِ الرَّحِيمِ. مَالِكِ يَوْمِ الدِّينِ. إِيَّاكَ نَعْبُدُ وَإِيَّاكَ نَسْتَعِينُ. اهْدِنَا الصِّرَاطَ الْمُسْتَقِيمَ. صِرَاطَ الَّذِينَ أَنْعَمْتَ عَلَيْهِمْ غَيْرِ الْمَغْضُوبِ عَلَيْهِمْ وَلَا الضَّالِّينَ.",
      transliteration: "Bismillaahir-Rahmaanir-Raheem. Al-hamdu lillaahi Rabbil-'aalameen. Ar-Rahmaanir-Raheem. Maaliki yawmid-deen. 'Iyyaaka na'budu wa 'iyyaaka nasta'een. Ihdinas-siraatal-mustaqeem. Siraatal-ladheena 'an'amta 'alayhim ghayril-maghdoobi 'alayhim wa lad-daalleen.",
      translation: "In the Name of Allah, the Most Gracious, the Most Merciful. All praise is for Allah, Lord of the worlds, the Most Gracious, the Most Merciful, Master of the Day of Judgment. You alone we worship, and You alone we ask for help. Guide us to the straight path, the path of those You have favored, not of those who earned anger, nor of those who went astray. (Surah Al-Fatiha, recited in every rak'ah)",
      count: 1,
      reference: "Surah Al-Fatiha 1:1-7; Al-Bukhari 756",
    ),
    AzkarItem(
      id: "ss21",
      arabic:
          "بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ. قُلْ هُوَ اللَّهُ أَحَدٌ. اللَّهُ الصَّمَدُ. لَمْ يَلِدْ وَلَمْ يُولَدْ. وَلَمْ يَكُن لَّهُ كُفُوًا أَحَدٌ.",
      transliteration:
          "Bismillaahir-Rahmaanir-Raheem. Qul Huwallaahu 'Ahad. Allaahus-Samad. Lam yalid wa lam yoolad. Wa lam yakul-lahu kufuwan 'ahad.",
      translation:
          "In the Name of Allah, the Most Gracious, the Most Merciful. Say: He is Allah, the One. Allah, the Eternal Refuge. He neither begets nor is born, and there is nothing comparable to Him. (Surah Al-Ikhlas 112, an example of a surah recited after al-Fatiha)",
      count: 1,
      reference: "Surah Al-Ikhlas 112:1-4",
    ),
    AzkarItem(
      id: "ss22",
      arabic:
          "بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ. إِنَّا أَعْطَيْنَاكَ الْكَوْثَرَ. فَصَلِّ لِرَبِّكَ وَانْحَرْ. إِنَّ شَانِئَكَ هُوَ الْأَبْتَرُ.",
      transliteration:
          "Bismillaahir-Rahmaanir-Raheem. Innaa 'a'taynaakal-Kawthar. Fasalli li Rabbika wanhar. Inna shaani'aka huwal-'abtar.",
      translation:
          "In the Name of Allah, the Most Gracious, the Most Merciful. Indeed, We have granted you al-Kawthar. So pray to your Lord and sacrifice. Indeed, the one who hates you, he is the one cut off. (Surah Al-Kawthar 108, a short surah for the second rak'ah)",
      count: 1,
      reference: "Surah Al-Kawthar 108:1-3",
    ),
    AzkarItem(
      id: "ss10",
      arabic: "سُبْحَانَ رَبِّيَ الْعَظِيمِ.",
      transliteration: "Subhaana Rabbiyal-'Adheem.",
      translation: "Glory be to my Lord, the Most Great. (In ruku, said three times)",
      count: 3,
      reference: "Abu Dawud 874 (Sahih - Al-Albani); Muslim 772",
    ),
    AzkarItem(
      id: "ss11",
      arabic: "سَمِعَ اللَّهُ لِمَنْ حَمِدَهُ، رَبَّنَا وَلَكَ الْحَمْدُ، حَمْدًا كَثِيرًا طَيِّبًا مُبَارَكًا فِيهِ.",
      transliteration: "Sami'allaahu liman hamidah, Rabbanaa wa lakal-hamd, hamdan katheeran tayyiban mubaarakan feeh.",
      translation: "Allah hears whoever praises Him. Our Lord, to You belongs all praise, abundant, good and blessed praise. (When rising from ruku)",
      count: 1,
      reference: "Al-Bukhari 799",
    ),
    AzkarItem(
      id: "ss12",
      arabic: "سُبْحَانَ رَبِّيَ الْأَعْلَى.",
      transliteration: "Subhaana Rabbiyal-'A'laa.",
      translation: "Glory be to my Lord, the Most High. (In sujud, said three times)",
      count: 3,
      reference: "Abu Dawud 874 (Sahih - Al-Albani); Muslim 772",
    ),
    AzkarItem(
      id: "ss13",
      arabic: "سُبْحَانَكَ اللَّهُمَّ رَبَّنَا وَبِحَمْدِكَ، اللَّهُمَّ اغْفِرْ لِي.",
      transliteration: "Subhaanakallaahumma Rabbanaa wa bihamdika, Allaahummagh-fir lee.",
      translation: "Glory be to You, O Allah, our Lord, and praise be to You. O Allah, forgive me. (Said in ruku and in sujud, acting on Surah An-Nasr 110:3)",
      count: 1,
      reference: "Al-Bukhari 794; Muslim 484",
    ),
    AzkarItem(
      id: "ss14",
      arabic: "رَبِّ اغْفِرْ لِي، رَبِّ اغْفِرْ لِي.",
      transliteration: "Rabbigh-fir lee, Rabbigh-fir lee.",
      translation: "My Lord, forgive me. My Lord, forgive me. (Sitting between the two sujud)",
      count: 1,
      reference: "Abu Dawud 874 (Sahih - Al-Albani)",
    ),
    AzkarItem(
      id: "ss7",
      arabic: "التَّحِيَّاتُ لِلَّهِ، وَالصَّلَوَاتُ وَالطَّيِّبَاتُ، السَّلَامُ عَلَيْكَ أَيُّهَا النَّبِيُّ وَرَحْمَةُ اللهِ وَبَرَكَاتُهُ، السَّلَامُ عَلَيْنَا وَعَلَى عِبَادِ اللهِ الصَّالِحِينَ. أَشْهَدُ أَنْ لَا إِلَهَ إِلَّا اللهُ، وَأَشْهَدُ أَنَّ مُحَمَّدًا عَبْدُهُ وَرَسُولُهُ.",
      transliteration: "At-Tahiyyaatu lillaahi was-Salawaatu wat-Tayyibaat. As-Salaamu 'alayka 'ayyuhan-Nabiyyu wa rahmatullaahi wa barakaatuh. As-Salaamu 'alaynaa wa 'alaa 'ibaadillaahis-saaliheen. 'Ash-hadu 'allaa 'ilaaha 'illallaahu, wa 'ash-hadu 'anna Muhammadan 'abduhu wa Rasooluh.",
      translation: "All greetings, prayers, and pure words are for Allah. Peace be upon you, O Prophet, and the mercy of Allah and His blessings. Peace be upon us and upon the righteous servants of Allah. I bear witness that there is no deity but Allah, and I bear witness that Muhammad is His servant and Messenger. (At-Tashahhud)",
      count: 1,
      reference: "Al-Bukhari 831, Muslim 402",
    ),
    AzkarItem(
      id: "ss15",
      arabic: "اللَّهُمَّ إِنِّي أَعُوذُ بِكَ مِنْ عَذَابِ الْقَبْرِ، وَمِنْ عَذَابِ النَّارِ، وَمِنْ فِتْنَةِ الْمَحْيَا وَالْمَمَاتِ، وَمِنْ فِتْنَةِ الْمَسِيحِ الدَّجَّالِ.",
      transliteration: "Allaahumma 'innee 'a'oodhu bika min 'adhaabil-qabr, wa min 'adhaabin-naar, wa min fitnatil-mahyaa wal-mamaat, wa min fitnatil-Maseehid-Dajjaal.",
      translation: "O Allah, I seek refuge in You from the punishment of the grave, from the punishment of the Fire, from the trial of life and death, and from the trial of the false Messiah. (Before the salam, after the tashahhud)",
      count: 1,
      reference: "Al-Bukhari 1377; Muslim 588",
    ),
    AzkarItem(
      id: "ss23",
      arabic:
          "اللَّهُمَّ إِنِّي ظَلَمْتُ نَفْسِي ظُلْمًا كَثِيرًا، وَلَا يَغْفِرُ الذُّنُوبَ إِلَّا أَنْتَ، فَاغْفِرْ لِي مَغْفِرَةً مِنْ عِنْدِكَ، وَارْحَمْنِي، إِنَّكَ أَنْتَ الْغَفُورُ الرَّحِيمُ.",
      transliteration:
          "Allaahumma 'innee zalamtu nafsee zulman katheeran, wa laa yaghfirudh-dhunooba 'illaa 'Ant, faghfir lee maghfiratan min 'indik, warhamnee, 'innaka 'Antal-Ghafoorur-Raheem.",
      translation:
          "O Allah, I have wronged myself greatly, and no one forgives sins but You, so forgive me with a forgiveness from You and have mercy on me. You are the Forgiving, the Merciful. (Said before the salam, taught to Abu Bakr)",
      count: 1,
      reference: "Al-Bukhari 834; Muslim 2705",
    ),
    AzkarItem(
      id: "ss8",
      arabic: "اللَّهُمَّ صَلِّ عَلَى مُحَمَّدٍ وَعَلَى آلِ مُحَمَّدٍ، كَمَا صَلَّيْتَ عَلَى إِبْرَاهِيمَ وَعَلَى آلِ إِبْرَاهِيمَ، إِنَّكَ حَمِيدٌ مَجِيدٌ. اللَّهُمَّ بَارِكْ عَلَى مُحَمَّدٍ وَعَلَى آلِ مُحَمَّدٍ، كَمَا بَارَكْتَ عَلَى إِبْرَاهِيمَ وَعَلَى آلِ إِبْرَاهِيمَ، إِنَّكَ حَمِيدٌ مَجِيدٌ.",
      transliteration: "Allaahumma salli 'alaa Muhammadin wa 'alaa 'aali Muhammadin, kamaa sallayta 'alaa 'Ibraaheema wa 'alaa 'aali 'Ibraaheem, 'innaka Hameedun Majeed. Allaahumma baarik 'alaa Muhammadin wa 'alaa 'aali Muhammadin, kamaa baarakta 'alaa 'Ibraaheema wa 'alaa 'aali 'Ibraaheem, 'innaka Hameedun Majeed.",
      translation: "O Allah, send Your blessings upon Muhammad and the family of Muhammad, as You sent blessings upon Ibrahim and the family of Ibrahim. Indeed, You are Praiseworthy, Glorious. O Allah, send Your grace upon Muhammad and the family of Muhammad, as You sent grace upon Ibrahim and the family of Ibrahim. Indeed, You are Praiseworthy, Glorious. (Salawat Ibrahimiyyah)",
      count: 1,
      reference: "Al-Bukhari 3370, Muslim 406",
    ),
    AzkarItem(
      id: "ss19",
      arabic: "السَّلَامُ عَلَيْكُمْ وَرَحْمَةُ اللهِ، السَّلَامُ عَلَيْكُمْ وَرَحْمَةُ اللهِ.",
      transliteration: "As-Salaamu 'alaykum wa rahmatullaah, As-Salaamu 'alaykum wa rahmatullaah.",
      translation: "Peace be upon you and the mercy of Allah. (The two salams that end the prayer, turning to the right and then to the left)",
      count: 1,
      reference: "Abu Dawud 996 (Sahih - Al-Albani)",
    ),
    AzkarItem(
      id: "ss2",
      arabic: "اللَّهُمَّ اجْعَلْ فِي قَلْبِي نُورًا، وَفِي لِسَانِي نُورًا، وَفِي سَمْعِي نُورًا، وَفِي بَصَرِي نُورًا، وَمِنْ فَوْقِي نُورًا، وَمِنْ تَحْتِي نُورًا، وَعَنْ يَمِينِي نُورًا، وَعَنْ شِمَالِي نُورًا، وَمِنْ أَمَامِي نُورًا، وَمِنْ خَلْفِي نُورًا، وَاجْعَلْ فِي نَفْسِي نُورًا، وَأَعْظِمْ لِي نُورًا.",
      transliteration: "Allaahummaj'al fee qalbee noora, wa fee lisaanee noora, wa fee sam'ee noora, wa fee basaree noora, wa min fawqee noora, wa min tahtee noora, wa 'an yameenee noora, wa 'an shimaalee noora, wa min 'amaamee noora, wa min khalfee noora, waj'al fee nafsee noora, wa 'a'dhim lee noora.",
      translation: "O Allah, place light in my heart, light on my tongue, light in my hearing, light in my sight, light above me, light below me, light on my right, light on my left, light in front of me, light behind me, place light in my soul, and magnify light for me. (Dua when going to the masjid)",
      count: 1,
      reference: "Al-Bukhari 6316, Muslim 763",
    ),
    AzkarItem(
      id: "ss24",
      arabic:
          "اللَّهُمَّ لَكَ الْحَمْدُ أَنْتَ قَيِّمُ السَّمَوَاتِ وَالأَرْضِ وَمَنْ فِيهِنَّ وَلَكَ الْحَمْدُ، لَكَ مُلْكُ السَّمَوَاتِ وَالأَرْضِ وَمَنْ فِيهِنَّ، وَلَكَ الْحَمْدُ أَنْتَ نُورُ السَّمَوَاتِ وَالأَرْضِ، وَلَكَ الْحَمْدُ أَنْتَ الْحَقُّ، وَوَعْدُكَ الْحَقُّ، وَلِقَاؤُكَ حَقٌّ، وَقَوْلُكَ حَقٌّ، وَالْجَنَّةُ حَقٌّ، وَالنَّارُ حَقٌّ، وَالنَّبِيُّونَ حَقٌّ، وَمُحَمَّدٌ صلى الله عليه وسلم حَقٌّ، وَالسَّاعَةُ حَقٌّ، اللَّهُمَّ لَكَ أَسْلَمْتُ، وَبِكَ آمَنْتُ وَعَلَيْكَ تَوَكَّلْتُ، وَإِلَيْكَ أَنَبْتُ، وَبِكَ خَاصَمْتُ، وَإِلَيْكَ حَاكَمْتُ، فَاغْفِرْ لِي مَا قَدَّمْتُ وَمَا أَخَّرْتُ، وَمَا أَسْرَرْتُ وَمَا أَعْلَنْتُ، أَنْتَ الْمُقَدِّمُ وَأَنْتَ الْمُؤَخِّرُ، لاَ إِلَهَ إِلاَّ أَنْتَ.",
      transliteration: "",
      translation:
          "O Allah, all praise is Yours: You are the Sustainer of the heavens and the earth and all who are in them. Yours is the dominion of the heavens and the earth and all who are in them. You are the light of the heavens and the earth. You are the Truth, Your promise is true, meeting You is true, Your word is true, Paradise is true, the Fire is true, the prophets are true, Muhammad is true, and the Hour is true. O Allah, to You I submit, in You I believe, on You I rely, to You I turn, by You I argue, and to You I bring my case. Forgive me what I sent ahead and what I left behind, what I hid and what I made public. You are the One who brings forward and the One who holds back. There is no god but You. (The dua the Prophet said when he rose for the night prayer)",
      count: 1,
      reference: "Al-Bukhari 1120",
    ),
    AzkarItem(
      id: "ss6",
      arabic: "اللَّهُمَّ اهْدِنِي فِيمَنْ هَدَيْتَ، وَعَافِنِي فِيمَنْ عَافَيْتَ، وَتَوَلَّنِي فِيمَنْ تَوَلَّيْتَ، وَبَارِكْ لِي فِيمَا أَعْطَيْتَ، وَقِنِي شَرَّ مَا قَضَيْتَ، فَإِنَّكَ تَقْضِي وَلَا يُقْضَى عَلَيْكَ، وَإِنَّهُ لَا يَذِلُّ مَنْ وَالَيْتَ وَلَا يَعِزُّ مَنْ عَادَيْتَ، تَبَارَكْتَ رَبَّنَا وَتَعَالَيْتَ.",
      transliteration: "Allaahummah-dinee feeman hadayta, wa 'aafinee feeman 'aafayta, wa tawallanee feeman tawallayta, wa baarik lee feemaa 'a'tayta, wa qinee sharra maa qadhayta, fa'innaka taqdhee wa laa yuqdhaa 'alayka, wa 'innahu laa yadhillu man waalayta wa laa ya'izzu man 'aadayta, tabaarakta Rabbanaa wa ta'aalayta.",
      translation: "O Allah, guide me among those whom You have guided, grant me well-being among those You have granted well-being, protect me among those You have protected, bless for me what You have given me, and shield me from the evil of what You have decreed. Blessed are You, our Lord, and Exalted. (Qunoot in Witr)",
      count: 1,
      reference: "Abu Dawud 1425, At-Tirmidhi 464",
    ),
    AzkarItem(
      id: "ss5",
      arabic: "اللَّهُمَّ إِنِّي أَسْتَخِيرُكَ بِعِلْمِكَ، وَأَسْتَقْدِرُكَ بِقُدْرَتِكَ، وَأَسْأَلُكَ مِنْ فَضْلِكَ الْعَظِيمِ، فَإِنَّكَ تَقْدِرُ وَلَا أَقْدِرُ، وَتَعْلَمُ وَلَا أَعْلَمُ، وَأَنْتَ عَلَّامُ الْغُيُوبِ. اللَّهُمَّ إِنْ كُنْتَ تَعْلَمُ أَنَّ هَذَا الْأَمْرَ خَيْرٌ لِي فِي دِينِي وَمَعَاشِي وَعَاقِبَةِ أَمْرِي فَاقْدُرْهُ لِي وَيَسِّرْهُ لِي ثُمَّ بَارِكْ لِي فِيهِ، وَإِنْ كُنْتَ تَعْلَمُ أَنَّ هَذَا الْأَمْرَ شَرٌّ لِي فِي دِينِي وَمَعَاشِي وَعَاقِبَةِ أَمْرِي فَاصْرِفْهُ عَنِّي وَاصْرِفْنِي عَنْهُ، وَاقْدُرْ لِيَ الْخَيْرَ حَيْثُ كَانَ ثُمَّ أَرْضِنِي بِهِ.",
      transliteration: "Allaahumma 'innee 'astakheeruka bi'ilmika, wa 'astaqdiruka biqudratika, wa 'as'aluka min fadhlikal-'adheem, fa'innaka taqdiru wa laa 'aqdiru, wa ta'lamu wa laa 'a'lamu, wa 'Anta 'Allaamul-Ghuyoob. Allaahumma 'in kunta ta'lamu 'anna haadhal-'amra khayrun lee fee deenee wa ma'aashee wa 'aaqibati 'amree faqdurhu lee wa yassirhu lee thumma baarik lee feeh, wa 'in kunta ta'lamu 'anna haadhal-'amra sharrun lee fee deenee wa ma'aashee wa 'aaqibati 'amree fasrifhu 'annee wasrifnee 'anh, waqdur liyal-khayra haythu kaana thumma 'ardhinee bih.",
      translation: "O Allah, I seek Your guidance by Your knowledge, and I seek empowerment by Your power, and I ask You from Your immense bounty. For You have power and I have none; You know and I know not; You are the Knower of hidden things. O Allah, if You know this matter to be good for my religion, my livelihood, and the outcome of my affairs, then decree it for me, facilitate it for me, and bless me in it. If You know this matter to be evil for my religion, my livelihood, and the outcome of my affairs, then turn it away from me and turn me away from it, and decree for me good wherever it may be, and make me content with it. (Salat al-Istikhara)",
      count: 1,
      reference: "Al-Bukhari 1166",
    ),
    AzkarItem(
      id: "ss25",
      arabic:
          "إِنَّ الشَّمْسَ وَالْقَمَرَ آيَتَانِ مِنْ آيَاتِ اللَّهِ، لَا يَنْخَسِفَانِ لِمَوْتِ أَحَدٍ وَلَا لِحَيَاتِهِ، فَإِذَا رَأَيْتُمْ ذَلِكَ فَادْعُوا اللَّهَ وَكَبِّرُوا، وَصَلُّوا وَتَصَدَّقُوا.",
      transliteration:
          "Innash-shamsa wal-qamara aayaataani min aayaatillaah, laa yankhasifaani limawti ahadin wa laa lihayaatih, fa-idhaa ra-aytum dhaalika fad'ullaaha wa kabbiruu, wa salluu wa tasaddaquu.",
      translation:
          "The sun and the moon are two signs of Allah; they are not eclipsed for anyone's death or life. So when you see that, call on Allah, say the takbir, pray and give charity.",
      count: 1,
      reference: "Al-Bukhari 1044; Muslim 901",
    ),

  ];


  // ========== PROTECTION / RUQYAH AZKAR ==========
    static final List<AzkarItem> protectionRuqyah = [
    AzkarItem(
      id: "pr1",
      arabic:
          "بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ. الْحَمْدُ لِلَّهِ رَبِّ الْعَالَمِينَ. الرَّحْمَٰنِ الرَّحِيمِ. مَالِكِ يَوْمِ الدِّينِ. إِيَّاكَ نَعْبُدُ وَإِيَّاكَ نَسْتَعِينُ. اهْدِنَا الصِّرَاطَ الْمُسْتَقِيمَ. صِرَاطَ الَّذِينَ أَنْعَمْتَ عَلَيْهِمْ غَيْرِ الْمَغْضُوبِ عَلَيْهِمْ وَلَا الضَّالِّينَ.",
      transliteration:
          "Bismillaahir-Rahmaanir-Raheem. Alhamdu lillaahi Rabbil-'aalameen. Ar-Rahmaanir-Raheem. Maaliki yawmid-deen. Iyyaaka na'budu wa iyyaaka nasta'een. Ihdinas-siraatal-mustaqeem. Siraatal-ladheena an'amta 'alayhim ghayril-maghdoobi 'alayhim wa lad-daalleen.",
      translation:
          "In the Name of Allah, the Most Gracious, the Most Merciful. All praise is for Allah, Lord of the worlds, the Most Gracious, the Most Merciful, Master of the Day of Judgement. You alone we worship and You alone we ask for help. Guide us to the straight path, the path of those You have blessed, not of those who incurred Your anger nor of those who went astray. (Al-Fatihah — recited over the sick)",
      count: 1,
      reference: "Al-Bukhari 5736 (Sahih) — the Companion recited it as ruqyah and the Prophet approved it",
    ),
    AzkarItem(
      id: "pr3",
      arabic:
          "بِسْمِ اللَّهِ أَرْقِيكَ مِنْ كُلِّ شَيْءٍ يُؤْذِيكَ، وَمِنْ شَرِّ كُلِّ نَفْسٍ أَوْ عَيْنِ حَاسِدٍ، اللَّهُ يَشْفِيكَ، بِسْمِ اللَّهِ أَرْقِيكَ.",
      transliteration:
          "Bismillaahi arqeeka min kulli shay'in yu'dheek, wa min sharri kulli nafsin aw 'ayni haasid, Allaahu yashfeek, bismillaahi arqeek.",
      translation:
          "In the Name of Allah I recite over you, from everything that harms you, and from the evil of every soul or envious eye. Allah heals you; in the Name of Allah I recite over you.",
      count: 1,
      reference: "Muslim 2186 (Sahih) — the ruqyah Jibril recited over the Prophet",
    ),
    AzkarItem(
      id: "pr6",
      arabic:
          "بِسْمِ اللَّهِ (ثَلَاثًا). أَعُوذُ بِعِزَّةِ اللَّهِ وَقُدْرَتِهِ مِنْ شَرِّ مَا أَجِدُ وَأُحَاذِرُ (سَبْعًا).",
      transliteration:
          "Bismillaah (3x). A'oodhu bi'izzatillaahi wa qudratihi min sharri maa 'ajidu wa 'uhaadhir (7x).",
      translation:
          "In the Name of Allah (three times). I seek refuge in the might and power of Allah from the evil of what I feel and fear (seven times). Place your hand on the place of pain while saying it.",
      count: 7,
      reference: "Muslim 2202 (Sahih)",
    ),
    AzkarItem(
      id: "pr5",
      arabic:
          "أَعُوذُ بِكَلِمَاتِ اللَّهِ التَّامَّةِ مِنْ كُلِّ شَيْطَانٍ وَهَامَّةٍ، وَمِنْ كُلِّ عَيْنٍ لَامَّةٍ.",
      transliteration:
          "A'oodhu bikalimaatillaahit-taammati min kulli shaytaanin wa haammah, wa min kulli 'aynin laammah.",
      translation:
          "I seek refuge in the perfect words of Allah from every devil, every poisonous creature, and every harmful eye.",
      count: 1,
      reference: "Al-Bukhari 3371 (Sahih) — the Prophet used it to seek refuge for Hasan and Husayn",
    ),
    AzkarItem(
      id: "pr2",
      arabic:
          "قُلْ هُوَ اللَّهُ أَحَدٌ ... قُلْ أَعُوذُ بِرَبِّ الْفَلَقِ ... قُلْ أَعُوذُ بِرَبِّ النَّاسِ ... (المعوذتان والإخلاص)",
      transliteration:
          "Qul Huwallaahu 'Ahad ... Qul 'a'oodhu birabbil-falaq ... Qul 'a'oodhu birabbin-naas ...",
      translation:
          "Surah Al-Ikhlas, Al-Falaq and An-Nas. Recite them, blow gently into the hands and wipe over the body. The Prophet used to do this when ill and in his final illness Aishah did it for him.",
      count: 3,
      reference: "Muslim 2192 (Sahih) — he blew over himself with the Mu'awwidhat and wiped with his hand",
    ),
    AzkarItem(
      id: "pr4",
      arabic: "أَعُوذُ بِكَلِمَاتِ اللَّهِ التَّامَّاتِ مِنْ شَرِّ مَا خَلَقَ.",
      transliteration: "A'oodhu bikalimaatillaahit-taammaati min sharri maa khalaq.",
      translation:
          "I seek refuge in the perfect words of Allah from the evil of what He has created.",
      count: 3,
      reference: "Muslim 2708 (Sahih) — whoever says it on landing anywhere, nothing harms him until he leaves",
    ),
    AzkarItem(
      id: "pr8",
      arabic:
          "بِسْمِ اللَّهِ، تُرْبَةُ أَرْضِنَا، بِرِيقَةِ بَعْضِنَا، يُشْفَى سَقِيمُنَا بِإِذْنِ رَبِّنَا.",
      transliteration:
          "Bismillaahi, turbatu 'ardhinaa, bireeqati ba'dhinaa, yushfaa saqeemunaa bi'idhni Rabbinaa.",
      translation:
          "In the Name of Allah. The earth of our land, with the saliva of some of us, heals our sick one by the permission of our Lord.",
      count: 1,
      reference: "Al-Bukhari 5745 (Sahih) — the ruqyah the Prophet said to the sick",
    ),

  ];

  // ========== FORGIVENESS / TAWBAH AZKAR ==========
  static final List<AzkarItem> forgivenessTawbah = [
    AzkarItem(
      id: "ft1",
      arabic: "أَسْتَغْفِرُ اللهَ الْعَظِيمَ الَّذِي لَا إِلَهَ إِلَّا هُوَ الْحَيَّ الْقَيُّومَ وَأَتُوبُ إِلَيْهِ.",
      transliteration: "Astaghfirullaahal-'Adheemal-ladhee laa 'ilaaha 'illaa Huwal-Hayyul-Qayyoomu wa 'atoobu 'ilayh.",
      translation: "I seek forgiveness from Allah the Mighty, besides whom there is no deity, the Ever-Living, the Self-Sustaining, and I repent to Him. (A comprehensive Istighfar; whoever recites it sincerely is forgiven)",
      count: 1,
      reference: "Abu Dawud 1517, At-Tirmidhi 3577",
    ),
    AzkarItem(
      id: "ft5",
      arabic: "رَبَّنَا ظَلَمْنَا أَنْفُسَنَا وَإِنْ لَمْ تَغْفِرْ لَنَا وَتَرْحَمْنَا لَنَكُونَنَّ مِنَ الْخَاسِرِينَ.",
      transliteration: "Rabbanaa dhalamnaa 'anfusanaa wa 'in lam taghfir lanaa wa tarhamnaa lanakoonanna minal-khaasireen.",
      translation: "Our Lord, we have wronged ourselves. If You do not forgive us and have mercy on us, we will surely be among the losers. (Dua of Adam and Hawwa)",
      count: 1,
      reference: "Surah Al-A'raf 7:23",
    ),
    AzkarItem(
      id: "ft4",
      arabic: "رَبَّنَا اغْفِرْ لَنَا ذُنُوبَنَا وَإِسْرَافَنَا فِي أَمْرِنَا وَثَبِّتْ أَقْدَامَنَا وَانْصُرْنَا عَلَى الْقَوْمِ الْكَافِرِينَ.",
      transliteration: "Rabbanagh-fir lanaa dhunoobanaa wa 'israafanaa feee 'amrinaa wa thabbit 'aqdaamanaa wansurnaa 'alal-qawmil-kaafireen.",
      translation: "Our Lord, forgive us our sins and our excesses in our affairs, make our feet firm, and give us victory over the disbelieving people.",
      count: 1,
      reference: "Surah Aal-Imran 3:147",
    ),
    AzkarItem(
      id: "ft10",
      arabic: "اللَّهُمَّ بَاعِدْ بَيْنِي وَبَيْنَ خَطَايَايَ كَمَا بَاعَدْتَ بَيْنَ الْمَشْرِقِ وَالْمَغْرِبِ. اللَّهُمَّ نَقِّنِي مِنْ خَطَايَايَ كَمَا يُنَقَّى الثَّوْبُ الْأَبْيَضُ مِنَ الدَّنَسِ. اللَّهُمَّ اغْسِلْنِي مِنْ خَطَايَايَ بِالثَّلْجِ وَالْمَاءِ وَالْبَرَدِ.",
      transliteration: "Allaahumma baa'id baynee wa bayna khataayaaya kamaa baa'adta baynal-mashriqi wal-maghrib. Allaahumma naqqinee min khataayaaya kamaa yunaqqath-thawbul-'abyadhu minad-danas. Allaahummagh-silnee min khataayaaya bith-thalji wal-maa'i wal-barad.",
      translation: "O Allah, distance me from my sins as You have distanced the East from the West. O Allah, cleanse me of my sins as a white garment is cleansed of dirt. O Allah, wash away my sins with snow, water, and hail. (Opening supplication in Salah)",
      count: 1,
      reference: "Al-Bukhari 744, Muslim 598",
    ),
    AzkarItem(
      id: "ft7",
      arabic: "اللَّهُمَّ اغْفِرْ لِي، وَارْحَمْنِي، وَاهْدِنِي، وَعَافِنِي، وَارْزُقْنِي.",
      transliteration: "Allaahummagh-fir lee, warhamnee, wahdinee, wa 'aafinee, warzuqnee.",
      translation: "O Allah, forgive me, have mercy on me, guide me, grant me well-being, and provide for me.",
      count: 1,
      reference: "Muslim 2697, Abu Dawud 850",
    ),
    AzkarItem(
      id: "ft2",
      arabic: "اللَّهُمَّ اغْفِرْ لِي ذَنْبِي كُلَّهُ، دِقَّهُ وَجِلَّهُ، وَأَوَّلَهُ وَآخِرَهُ، وَعَلَانِيَتَهُ وَسِرَّهُ.",
      transliteration: "Allaahummagh-fir lee dhanbee kullahu, diqqahu wa jillahu, wa 'awwalahu wa 'aakhirahu, wa 'alaaniyatahu wa sirrahu.",
      translation: "O Allah, forgive all my sins — the small and the great, the first and the last, the open and the secret.",
      count: 1,
      reference: "Muslim 483",
    ),
    AzkarItem(
      id: "ft12",
      arabic:
          "اللَّهُمَّ إِنِّي ظَلَمْتُ نَفْسِي ظُلْمًا كَثِيرًا، وَلَا يَغْفِرُ الذُّنُوبَ إِلَّا أَنْتَ، فَاغْفِرْ لِي مَغْفِرَةً مِنْ عِنْدِكَ، وَارْحَمْنِي، إِنَّكَ أَنْتَ الْغَفُورُ الرَّحِيمُ.",
      transliteration:
          "Allaahumma 'innee zalamtu nafsee zulman katheeran, wa laa yaghfirudh-dhunooba 'illaa 'Ant, faghfir lee maghfiratan min 'indik, warhamnee, 'innaka 'Antal-Ghafoorur-Raheem.",
      translation:
          "O Allah, I have wronged myself greatly, and none forgives sins but You. Grant me forgiveness from You and have mercy on me; You are the Forgiving, the Merciful.",
      count: 1,
      reference: "Al-Bukhari 834; Muslim 2705 (Sahih)",
    ),
    AzkarItem(
      id: "ft11",
      arabic: "رَبِّ اغْفِرْ لِي وَتُبْ عَلَيَّ، إِنَّكَ أَنْتَ التَّوَّابُ الرَّحِيمُ.",
      transliteration: "Rabbigh-fir lee wa tub 'alayya, 'innaka 'Antat-Tawwaabur-Raheem.",
      translation:
          "My Lord, forgive me and accept my repentance; You are the Ever-Relenting, the Most Merciful.",
      count: 100,
      reference: "Abu Dawud 1516 (Sahih - Al-Albani) — a hundred times in one sitting",
    ),
    AzkarItem(
      id: "ft8",
      arabic: "سُبْحَانَكَ اللَّهُمَّ وَبِحَمْدِكَ، أَشْهَدُ أَنْ لَا إِلَهَ إِلَّا أَنْتَ، أَسْتَغْفِرُكَ وَأَتُوبُ إِلَيْكَ.",
      transliteration: "Subhaanaka Allaahumma wa bihamdika, 'ash-hadu 'allaa 'ilaaha 'illaa 'Anta, 'astaghfiruka wa 'atoobu 'ilayk.",
      translation: "Glory be to You, O Allah, and all praise. I bear witness that there is no deity but You. I seek Your forgiveness and repent to You. (Kaffarat al-Majlis — expiation for the gathering)",
      count: 1,
      reference: "At-Tirmidhi 3433, Abu Dawud 4859",
    ),
    AzkarItem(
      id: "ft6",
      arabic: "آمَنَ الرَّسُولُ بِمَا أُنزِلَ إِلَيْهِ مِن رَّبِّهِ وَالْمُؤْمِنُونَ ۚ كُلٌّ آمَنَ بِاللَّهِ وَمَلَائِكَتِهِ وَكُتُبِهِ وَرُسُلِهِ لَا نُفَرِّقُ بَيْنَ أَحَدٍ مِّن رُّسُلِهِ ۚ وَقَالُوا سَمِعْنَا وَأَطَعْنَا ۖ غُفْرَانَكَ رَبَّنَا وَإِلَيْكَ الْمَصِيرُ ۝ لَا يُكَلِّفُ اللَّهُ نَفْسًا إِلَّا وُسْعَهَا ۚ لَهَا مَا كَسَبَتْ وَعَلَيْهَا مَا اكْتَسَبَتْ ۗ رَبَّنَا لَا تُؤَاخِذْنَا إِن نَّسِينَا أَوْ أَخْطَأْنَا ۚ رَبَّنَا وَلَا تَحْمِلْ عَلَيْنَا إِصْرًا كَمَا حَمَلْتَهُ عَلَى الَّذِينَ مِن قَبْلِنَا ۚ رَبَّنَا وَلَا تُحَمِّلْنَا مَا لَا طَاقَةَ لَنَا بِهِ ۖ وَاعْفُ عَنَّا وَاغْفِرْ لَنَا وَارْحَمْنَا ۚ أَنتَ مَوْلَانَا فَانصُرْنَا عَلَى الْقَوْمِ الْكَافِرِينَ.",
      transliteration: "Aamanar-Rasoolu bimaa 'unzila 'ilayhi mir-Rabbihi wal-mu'minoon; kullun 'aamana billaahi wa malaa'ikatihi wa kutubihi wa rusulih; laa nufarriqu bayna 'ahadim-mir-rusulih; wa qaaloo sami'naa wa 'ata'naa ghufraanaka Rabbanaa wa 'ilaykal-maseer. Laa yukallifullaahu nafsan 'illaa wus'ahaa; lahaa maa kasabat wa 'alayhaa mak-tasabat. Rabbanaa laa tu'aakhidhnaa 'in naseenaa 'aw 'akhta'naa. Rabbanaa wa laa tahmil 'alaynaa 'isran kamaa hamaltahu 'alal-ladheena min qablinaa. Rabbanaa wa laa tuhammilnaa maa laa taaqata lanaa bih; wa'fu 'annaa waghfir lanaa warhamnaa; 'Anta Mawlaanaa fansurnaa 'alal-qawmil-kaafireen.",
      translation: "The Messenger has believed in what was revealed to him from his Lord, and [so have] the believers... Allah does not charge a soul except [with that within] its capacity... Our Lord, do not impose blame upon us if we forget or err... You are our Protector, so give us victory over the disbelieving people. (Last two verses of Surah Al-Baqarah)",
      count: 1,
      reference: "Surah Al-Baqarah 2:285–286 (Al-Bukhari 5009, Muslim 808)",
    ),
    AzkarItem(
      id: "ft3",
      arabic: "اللَّهُمَّ إِنَّكَ عَفُوٌّ تُحِبُّ الْعَفْوَ فَاعْفُ عَنِّي.",
      transliteration: "Allaahumma 'innaka 'Afuwwun tuhibbul-'afwa fa'fu 'annee.",
      translation: "O Allah, You are the Oft-Pardoning, You love to pardon, so pardon me. (Especially recommended in the last 10 nights of Ramadan)",
      count: 1,
      reference: "At-Tirmidhi 3513, Ibn Majah 3850",
    ),
    AzkarItem(
      id: "ft9",
      arabic: "رَبِّ اغْفِرْ لِي وَلِوَالِدَيَّ وَلِمَنْ دَخَلَ بَيْتِيَ مُؤْمِنًا وَلِلْمُؤْمِنِينَ وَالْمُؤْمِنَاتِ.",
      transliteration: "Rabbigh-fir lee wa liwaalidayya wa liman dakhala baytiya mu'minan wa lilmu'mineena walmu'minaat.",
      translation: "My Lord, forgive me and my parents, and whoever enters my house as a believer, and the believing men and believing women. (Dua of Nuh for parents and believers)",
      count: 1,
      reference: "Surah Nuh 71:28",
    ),

  ];

  // Ailments and visiting the sick.
  static final List<AzkarItem> illnessVisiting = [
    AzkarItem(
      id: "iv1",
      arabic: "أَسْأَلُ اللَّهَ الْعَظِيمَ رَبَّ الْعَرْشِ الْعَظِيمِ أَنْ يَشْفِيَكَ.",
      transliteration: "As'alullaahal-'Adheema Rabbal-'Arshil-'Adheemi 'an yashfiyak.",
      translation:
          "I ask Allah the Mighty, Lord of the Mighty Throne, to cure you. (Seven times, for a sick person whose time has not come.)",
      count: 7,
      reference: "Abu Dawud 3106 (Sahih - Al-Albani)",
    ),
    AzkarItem(
      id: "iv2",
      arabic:
          "اللَّهُمَّ رَبَّ النَّاسِ، أَذْهِبِ الْبَاسَ، اشْفِ أَنْتَ الشَّافِي، لَا شَافِيَ إِلَّا أَنْتَ.",
      transliteration:
          "Allaahumma Rabban-naas, adhhibil-baas, ishfi 'Antash-Shaafee, laa shaafiya 'illaa 'Anta.",
      translation:
          "O Allah, Lord of mankind, remove the harm. Heal, for You are the Healer; there is no healer but You.",
      count: 1,
      reference: "Al-Bukhari 5675 (Sahih) — what the Prophet said when visiting a patient",
    ),
    AzkarItem(
      id: "iv3",
      arabic:
          "اللَّهُمَّ عَافِنِي فِي بَدَنِي، اللَّهُمَّ عَافِنِي فِي سَمْعِي، اللَّهُمَّ عَافِنِي فِي بَصَرِي، لَا إِلَهَ إِلَّا أَنْتَ.",
      transliteration:
          "Allaahumma 'aafinee fee badanee, Allaahumma 'aafinee fee sam'ee, Allaahumma 'aafinee fee basaree, laa 'ilaaha 'illaa 'Anta.",
      translation:
          "O Allah, grant my body health, my hearing health, my sight health. There is no deity but You.",
      count: 3,
      reference: "Abu Dawud 5090 (Hasan in chain - Al-Albani)",
    ),
    AzkarItem(
      id: "iv5",
      arabic:
          "اللَّهُمَّ إِنِّي أَعُوذُ بِكَ مِنَ الْهَمِّ وَالْحَزَنِ، وَالْعَجْزِ وَالْكَسَلِ، وَالْبُخْلِ وَالْجُبْنِ، وَضَلَعِ الدَّيْنِ وَغَلَبَةِ الرِّجَالِ.",
      transliteration:
          "Allaahumma 'innee 'a'oodhu bika minal-hammi wal-hazan, wal-'ajzi wal-kasal, wal-bukhli wal-jubn, wa dhala'id-dayni wa ghalabatir-rijaal.",
      translation:
          "O Allah, I seek refuge in You from anxiety and sorrow, from inability and laziness, from miserliness and cowardice, from the burden of debt and from being overpowered by others.",
      count: 1,
      reference: "Al-Bukhari 6369 (Sahih)",
    ),
    AzkarItem(
      id: "iv6",
      arabic:
          "بِسْمِ اللَّهِ (ثَلَاثًا). أَعُوذُ بِعِزَّةِ اللَّهِ وَقُدْرَتِهِ مِنْ شَرِّ مَا أَجِدُ وَأُحَاذِرُ (سَبْعًا).",
      transliteration:
          "Bismillaah (3x). A'oodhu bi'izzatillaahi wa qudratihi min sharri maa 'ajidu wa 'uhaadhir (7x).",
      translation:
          "In the Name of Allah (three times). I seek refuge in the might and power of Allah from the evil of what I feel and fear (seven times). Say it with your hand on the place of pain.",
      count: 7,
      reference: "Muslim 2202 (Sahih)",
    ),
    AzkarItem(
      id: "iv4",
      arabic:
          "اللَّهُمَّ إِنِّي أَعُوذُ بِكَ مِنَ الْبَرَصِ وَالْجُنُونِ وَالْجُذَامِ وَمِنْ سَيِّئِ الْأَسْقَامِ.",
      transliteration:
          "Allaahumma 'innee 'a'oodhu bika minal-barasi wal-junooni wal-judhaami wa min sayyi'il-'asqaam.",
      translation:
          "O Allah, I seek refuge in You from vitiligo, madness, leprosy, and from all evil diseases.",
      count: 1,
      reference: "Abu Dawud 1554 (Sahih - Al-Albani)",
    ),
    AzkarItem(
      id: "iv7",
      arabic:
          "مَا مِنْ مُسْلِمٍ يُصِيبُهُ أَذًى شَوْكَةٌ فَمَا فَوْقَهَا، إِلَّا كَفَّرَ اللَّهُ بِهَا سَيِّئَاتِهِ، كَمَا تَحُطُّ الشَّجَرَةُ وَرَقَهَا.",
      transliteration:
          "Maa min muslimin yuseebuhu adhan shawkatun famaa fawqahaa, 'illaa kaffarallaahu bihaa sayyi'aatihi, kamaa tahuttush-shajaratu waraqahaa.",
      translation:
          "No Muslim is afflicted with any harm, even the prick of a thorn, but that Allah expiates his sins because of it, as a tree sheds its leaves.",
      count: 1,
      reference: "Al-Bukhari 5648 (Sahih) — fever and illness wipe out sins as a tree sheds its leaves",
    ),
    AzkarItem(
      id: "iv8",
      arabic:
          "لَمَّا ثَقُلَ النَّبِيُّ صَلَّى اللَّهُ عَلَيْهِ وَسَلَّمَ وَاشْتَدَّ بِهِ وَجَعُهُ، اسْتَأْذَنَ أَزْوَاجَهُ فِي أَنْ يُمَرَّضَ فِي بَيْتِي، فَأَذِنَّ لَهُ.",
      transliteration:
          "Lammaa thaqulan-nabiyyu sallallaahu 'alayhi wa sallam wash-tadda bihi waja'uhu, ista'dhana azwaajahu fee 'an yumarrada fee baytee, fa'adhinnahu.",
      translation:
          "When the Prophet's illness grew severe he asked his wives to let him be nursed in my house, and they gave him permission. (Aishah)",
      count: 1,
      reference: "Al-Bukhari 198 (Sahih) — the Prophet asked to be nursed in Aishah's house in his final illness",
    ),
    AzkarItem(
      id: "iv9",
      arabic: "اللَّهُمَّ اغْفِرْ لِي وَارْحَمْنِي، وَأَلْحِقْنِي بِالرَّفِيقِ.",
      transliteration: "Allaahummagh-fir lee warhamnee, wa 'alhiqnee bir-rafeeq.",
      translation:
          "O Allah, forgive me, have mercy on me, and join me with the highest companions.",
      count: 1,
      reference: "Al-Bukhari 4440 (Sahih) — what the Prophet said leaning on Aishah in his final illness",
    ),

  ];

  // ========== RAIN AND ISTISQA ==========
  static final List<AzkarItem> rainIstisqa = [
    AzkarItem(
      id: "rn1",
      arabic: "اللَّهُمَّ إِنِّي أَعُوذُ بِكَ مِنْ شَرِّهَا.",
      transliteration: "Allaahumma 'innee 'a'oodhu bika min sharrihaa.",
      translation: "O Allah, I seek refuge in You from its evil. (When a cloud formation appears in the sky)",
      count: 1,
      reference: "Abu Dawud 5099 (Sahih - Al-Albani)",
    ),
    AzkarItem(
      id: "le3",
      arabic: "مُطِرْنَا بِفَضْلِ اللَّهِ وَرَحْمَتِهِ.",
      transliteration: "Mutirnaa bifadhlillaahi wa rahmatih.",
      translation: "We have received rain by the grace of Allah and His mercy. (After rainfall)",
      count: 1,
      reference: "Al-Bukhari 846",
    ),
    AzkarItem(
      id: "rn3",
      arabic: "اللَّهُمَّ اسْقِ عِبَادَكَ وَبَهَائِمَكَ، وَانْشُرْ رَحْمَتَكَ، وَأَحْيِ بَلَدَكَ الْمَيِّتَ.",
      transliteration: "Allaahummasqi 'ibaadaka wa bahaa'imaka, wanshur rahmataka, wa 'ahyi baladakal-mayyit.",
      translation: "O Allah, give water to Your servants and Your livestock, spread Your mercy, and revive Your dead land. (The Prophet's dua when he prayed for rain)",
      count: 1,
      reference: "Abu Dawud 1176 (Hasan - Al-Albani)",
    ),
    AzkarItem(
      id: "rn2",
      arabic: "اللَّهُمَّ أَغِثْنَا، اللَّهُمَّ أَغِثْنَا، اللَّهُمَّ أَغِثْنَا.",
      transliteration: "Allaahumma 'aghithnaa, Allaahumma 'aghithnaa, Allaahumma 'aghithnaa.",
      translation: "O Allah, send us rain. O Allah, send us rain. O Allah, send us rain. (The Prophet's dua for rain, said three times)",
      count: 1,
      reference: "Al-Bukhari 1014; Muslim 897",
    ),
    AzkarItem(
      id: "rn4",
      arabic: "اللَّهُمَّ حَوَالَيْنَا وَلَا عَلَيْنَا، اللَّهُمَّ عَلَى الْآكَامِ وَالظِّرَابِ وَبُطُونِ الْأَوْدِيَةِ وَمَنَابِتِ الشَّجَرِ.",
      transliteration: "Allaahumma hawaalaynaa wa laa 'alaynaa, Allaahumma 'alal-'aakaami waz-ziraabi wa butoonil-'awdiyati wa manaabitish-shajar.",
      translation: "O Allah, around us and not upon us. O Allah, upon the hills, the mounds, the valleys and the places where trees grow. (When rain is heavy)",
      count: 1,
      reference: "Al-Bukhari 1014; Muslim 897",
    ),

  ];

  // ========== CALAMITY AND DISTRESS ==========
  static final List<AzkarItem> calamityDistress = [
    AzkarItem(
      id: "cl1",
      arabic: "لَا إِلَهَ إِلَّا اللهُ الْعَظِيمُ الْحَلِيمُ، لَا إِلَهَ إِلَّا اللهُ رَبُّ الْعَرْشِ الْعَظِيمِ، لَا إِلَهَ إِلَّا اللهُ رَبُّ السَّمَاوَاتِ وَرَبُّ الْأَرْضِ وَرَبُّ الْعَرْشِ الْكَرِيمِ.",
      transliteration: "Laa 'ilaaha 'illallaahul-'Adheemul-Haleem, laa 'ilaaha 'illallaahu Rabbul-'Arshil-'Adheem, laa 'ilaaha 'illallaahu Rabbus-samaawaati wa Rabbul-'ardhi wa Rabbul-'Arshil-Kareem.",
      translation: "There is no deity but Allah, the Mighty, the Forbearing. There is no deity but Allah, Lord of the Mighty Throne. There is no deity but Allah, Lord of the heavens and Lord of the earth, and Lord of the Noble Throne. (Dua al-Karb, said at times of distress)",
      count: 1,
      reference: "Al-Bukhari 6346; Muslim 2730",
    ),
    AzkarItem(
      id: "cl4",
      arabic: "اللَّهُمَّ رَحْمَتَكَ أَرْجُو، فَلَا تَكِلْنِي إِلَى نَفْسِي طَرْفَةَ عَيْنٍ، وَأَصْلِحْ لِي شَأْنِي كُلَّهُ، لَا إِلَهَ إِلَّا أَنْتَ.",
      transliteration: "Allaahumma rahmataka 'arjoo, fa laa takilnee 'ilaa nafsee tarfata 'ayn, wa 'aslih lee sha'nee kullah, laa 'ilaaha 'illaa 'Ant.",
      translation: "O Allah, it is Your mercy that I hope for, so do not leave me to myself for the blink of an eye. Set right all my affairs. There is no deity but You. (The dua of the distressed)",
      count: 1,
      reference: "Abu Dawud 5090 (Hasan in chain - Al-Albani)",
    ),
    AzkarItem(
      id: "cl5",
      arabic: "لَا إِلَهَ إِلَّا أَنْتَ سُبْحَانَكَ إِنِّي كُنْتُ مِنَ الظَّالِمِينَ.",
      transliteration: "Laa 'ilaaha 'illaa 'Anta subhaanaka 'innee kuntu minaz-zaalimeen.",
      translation: "There is no deity but You. Glory be to You. I have indeed been among the wrongdoers. (The dua of Yunus, from Surah Al-Anbiya 21:87)",
      count: 1,
      reference: "At-Tirmidhi 3505 (Sahih - Darussalam); Surah Al-Anbiya 21:87",
    ),
    AzkarItem(
      id: "cl6",
      arabic: "حَسْبُنَا اللهُ وَنِعْمَ الْوَكِيلُ.",
      transliteration: "Hasbunallaahu wa ni'mal-wakeel.",
      translation: "Allah is sufficient for us, and He is the best disposer of affairs. (Said by Ibrahim when he was thrown into the fire, and by the Prophet when the armies gathered against him)",
      count: 1,
      reference: "Al-Bukhari 4563; Surah Aal-Imran 3:173",
    ),
    AzkarItem(
      id: "cl2",
      arabic: "اللَّهُمَّ إِنِّي أَعُوذُ بِكَ مِنْ جَهْدِ الْبَلَاءِ، وَدَرَكِ الشَّقَاءِ، وَسُوءِ الْقَضَاءِ، وَشَمَاتَةِ الْأَعْدَاءِ.",
      transliteration: "Allaahumma 'innee 'a'oodhu bika min jahdil-balaa', wa darakish-shaqaa', wa soo'il-qadaa', wa shamaaatatil-'a'daa'.",
      translation: "O Allah, I seek refuge in You from crushing calamity, from being overtaken by misery, from an evil decree, and from the gloating of enemies.",
      count: 1,
      reference: "Al-Bukhari 6347",
    ),
    AzkarItem(
      id: "cl3",
      arabic: "اللَّهُمَّ إِنِّي أَعُوذُ بِكَ مِنْ زَوَالِ نِعْمَتِكَ، وَتَحَوُّلِ عَافِيَتِكَ، وَفُجَاءَةِ نِقْمَتِكَ، وَجَمِيعِ سَخَطِكَ.",
      transliteration: "Allaahumma 'innee 'a'oodhu bika min zawaali ni'matika, wa tahawwuli 'aafiyatika, wa fujaa'ati niqmatika, wa jamee'i sakhatik.",
      translation: "O Allah, I seek refuge in You from the loss of Your favor, the change of Your protection, the suddenness of Your punishment, and all that displeases You.",
      count: 1,
      reference: "Muslim 2739",
    ),
    AzkarItem(
      id: "pr7",
      arabic:
          "اللَّهُمَّ إِنِّي عَبْدُكَ، ابْنُ عَبْدِكَ، ابْنُ أَمَتِكَ، نَاصِيَتِي بِيَدِكَ، مَاضٍ فِيَّ حُكْمُكَ، عَدْلٌ فِيَّ قَضَاؤُكَ. أَسْأَلُكَ بِكُلِّ اسْمٍ هُوَ لَكَ سَمَّيْتَ بِهِ نَفْسَكَ، أَوْ أَنْزَلْتَهُ فِي كِتَابِكَ، أَوْ عَلَّمْتَهُ أَحَدًا مِنْ خَلْقِكَ، أَوِ اسْتَأْثَرْتَ بِهِ فِي عِلْمِ الْغَيْبِ عِنْدَكَ، أَنْ تَجْعَلَ الْقُرْآنَ رَبِيعَ قَلْبِي، وَنُورَ صَدْرِي، وَجَلَاءَ حُزْنِي، وَذَهَابَ هَمِّي وَغَمِّي.",
      transliteration:
          "Allaahumma 'innee 'abduka, ibnu 'abdika, ibnu 'amatika, naasiyatee biyadika, maadhin fiyya hukmuka, 'adlun fiyya qadhaa'uka. 'As'aluka bikulli ismin huwa laka sammayta bihi nafsaka, 'aw 'anzaltahu fee kitaabika, 'aw 'allamtahu 'ahadan min khalqika, 'awista'tharta bihi fee 'ilmil-ghaybi 'indaka, 'an taj'alal-Qur'aana rabee'a qalbee, wa noora sadree, wa jalaa'a huznee, wa dhahaaba hammee wa ghammee.",
      translation:
          "O Allah, I am Your servant, son of Your servant, son of Your maidservant. My forelock is in Your hand; Your command over me is executed and Your decree over me is just. I ask You by every Name belonging to You, which You named Yourself with, or revealed in Your Book, or taught to any of Your creation, or kept in the knowledge of the unseen with You, to make the Quran the life of my heart, the light of my breast, the departure of my sorrow, and the removal of my anxiety and grief.",
      count: 1,
      reference: "Ahmad 3712; Ibn Hibban 972 (Sahih — Shu'ayb al-Arna'ut)",
    ),

  ];

  // ========== DUAS FOR DECEASED PARENTS ==========
  // Qur'anic verses and duas from the two Sahih collections only.
  static final List<AzkarItem> parentsDuas = [
    AzkarItem(
      id: "pd1",
      arabic:
          "وَاخْفِضْ لَهُمَا جَنَاحَ الذُّلِّ مِنَ الرَّحْمَةِ وَقُل رَّبِّ ارْحَمْهُمَا كَمَا رَبَّيَانِي صَغِيرًا.",
      transliteration:
          "Wakhfid lahumaa janaahadh-dhulli minar-rahmah, wa qul Rabbir-hamhumaa kamaa rabbayaanee sagheeraa.",
      translation:
          "And lower to them the wing of humility out of mercy, and say: My Lord, have mercy on them both as they raised me when I was small. (Surah Al-Isra 17:24)",
      count: 1,
      reference: "Surah Al-Isra 17:24",
    ),
    AzkarItem(
      id: "pd2",
      arabic:
          "رَبَّنَا اغْفِرْ لِي وَلِوَالِدَيَّ وَلِلْمُؤْمِنِينَ يَوْمَ يَقُومُ الْحِسَابُ.",
      transliteration:
          "Rabbana-ghfir lee wa liwaalidayya wa lil-mu'mineena yawma yaqoomul-hisaab.",
      translation:
          "Our Lord, forgive me and my parents and the believers on the Day the account is established. (Surah Ibrahim 14:41)",
      count: 1,
      reference: "Surah Ibrahim 14:41",
    ),
    AzkarItem(
      id: "pd3",
      arabic:
          "رَبِّ اغْفِرْ لِي وَلِوَالِدَيَّ وَلِمَن دَخَلَ بَيْتِيَ مُؤْمِنًا وَلِلْمُؤْمِنِينَ وَالْمُؤْمِنَاتِ.",
      transliteration:
          "Rabbigh-fir lee wa liwaalidayya wa liman dakhala baytiya mu'minan wa lil-mu'mineena wal-mu'minaat.",
      translation:
          "My Lord, forgive me and my parents, and whoever enters my house as a believer, and the believing men and women. (Surah Nuh 71:28)",
      count: 1,
      reference: "Surah Nuh 71:28",
    ),
    AzkarItem(
      id: "pd6",
      arabic:
          "اللَّهُمَّ اغْفِرْ لِحَيِّنَا وَمَيِّتِنَا، وَشَاهِدِنَا وَغَائِبِنَا، وَصَغِيرِنَا وَكَبِيرِنَا، وَذَكَرِنَا وَأُنْثَانَا. اللَّهُمَّ مَنْ أَحْيَيْتَهُ مِنَّا فَأَحْيِهِ عَلَى الْإِسْلَامِ، وَمَنْ تَوَفَّيْتَهُ مِنَّا فَتَوَفَّهُ عَلَى الْإِيمَانِ.",
      transliteration:
          "Allaahummagh-fir li hayyinaa wa mayyitinaa, wa shaahidinaa wa ghaa'ibinaa, wa sagheerinaa wa kabeerinaa, wa dhakarinaa wa unthaanaa. Allaahumma man 'ahyaytahu minnaa fa'ahyihi 'alal-Islaam, wa man tawaffaytahu minnaa fatawaffahu 'alal-eemaan.",
      translation:
          "O Allah, forgive our living and our dead, those present and those absent, our young and our old, our males and our females. O Allah, whoever of us You keep alive, keep him alive in Islam, and whoever of us You take, take him in faith.",
      count: 1,
      reference: "Abu Dawud 3201 (Sahih - Al-Albani); At-Tirmidhi 1024 (Sahih - Darussalam)",
    ),
    AzkarItem(
      id: "pd4",
      arabic:
          "اللَّهُمَّ اغْفِرْ لَهُ وَارْحَمْهُ وَعَافِهِ وَاعْفُ عَنْهُ، وَأَكْرِمْ نُزُلَهُ وَوَسِّعْ مُدْخَلَهُ، وَاغْسِلْهُ بِالْمَاءِ وَالثَّلْجِ وَالْبَرَدِ، وَنَقِّهِ مِنَ الْخَطَايَا كَمَا نَقَّيْتَ الثَّوْبَ الْأَبْيَضَ مِنَ الدَّنَسِ، وَأَبْدِلْهُ دَارًا خَيْرًا مِنْ دَارِهِ، وَأَهْلًا خَيْرًا مِنْ أَهْلِهِ، وَأَدْخِلْهُ الْجَنَّةَ، وَأَعِذْهُ مِنْ عَذَابِ الْقَبْرِ وَمِنْ عَذَابِ النَّارِ.",
      transliteration:
          "Allaahummagh-fir lahu warhamhu wa 'aafihi wa'fu 'anh, wa 'akrim nuzulahu wa wassi' mudkhalah, wagh-silhu bil-maa'i wath-thalji wal-barad, wa naqqihi minal-khataayaa kamaa naqqaytath-thawbal-'abyada minad-danas, wa 'abdilhu daaran khayran min daarih, wa 'ahlan khayran min 'ahlih, wa 'adkhilhul-jannah, wa 'a'idhhu min 'adhaabil-qabri wa min 'adhaabin-naar.",
      translation:
          "O Allah, forgive him and have mercy on him, grant him peace and pardon him, honour his place and make his resting place wide, wash him with water, snow and hail, cleanse him of his faults as a white garment is cleansed of dirt, give him a home better than his home and a family better than his family, admit him to Paradise, and protect him from the punishment of the grave and the Fire. (For a father; the same words in the feminine form are for a mother)",
      count: 1,
      reference: "Muslim 963 (the Prophet's dua in the funeral prayer)",
    ),
    AzkarItem(
      id: "pd5",
      arabic:
          "اللَّهُمَّ اغْفِرْ لَهَا وَارْحَمْهَا وَعَافِهَا وَاعْفُ عَنْهَا، وَأَكْرِمْ نُزُلَهَا وَوَسِّعْ مُدْخَلَهَا، وَاغْسِلْهَا بِالْمَاءِ وَالثَّلْجِ وَالْبَرَدِ، وَنَقِّهَا مِنَ الْخَطَايَا كَمَا نَقَّيْتَ الثَّوْبَ الْأَبْيَضَ مِنَ الدَّنَسِ، وَأَبْدِلْهَا دَارًا خَيْرًا مِنْ دَارِهَا، وَأَهْلًا خَيْرًا مِنْ أَهْلِهَا، وَأَدْخِلْهَا الْجَنَّةَ، وَأَعِذْهَا مِنْ عَذَابِ الْقَبْرِ وَمِنْ عَذَابِ النَّارِ.",
      transliteration:
          "Allaahummagh-fir lahaa warhamhaa wa 'aafihaa wa'fu 'anhaa, wa 'akrim nuzulahaa wa wassi' mudkhalahaa, wagh-silhaa bil-maa'i wath-thalji wal-barad, wa naqqihaa minal-khataayaa kamaa naqqaytath-thawbal-'abyada minad-danas, wa 'abdilhaa daaran khayran min daarihaa, wa 'ahlan khayran min 'ahlihaa, wa 'adkhilhal-jannah, wa 'a'idhhaa min 'adhaabil-qabri wa min 'adhaabin-naar.",
      translation:
          "O Allah, forgive her and have mercy on her, grant her peace and pardon her, honour her place and make her resting place wide, wash her with water, snow and hail, cleanse her of her faults as a white garment is cleansed of dirt, give her a home better than her home and a family better than her family, admit her to Paradise, and protect her from the punishment of the grave and the Fire. (For a mother)",
      count: 1,
      reference: "Muslim 963, in the feminine form taught in the funeral prayer",
    ),
    AzkarItem(
      id: "pd7",
      arabic:
          "رَبَّنَا اغْفِرْ لَنَا وَلِإِخْوَانِنَا الَّذِينَ سَبَقُونَا بِالْإِيمَانِ وَلَا تَجْعَلْ فِي قُلُوبِنَا غِلًّا لِّلَّذِينَ آمَنُوا رَبَّنَا إِنَّكَ رَءُوفٌ رَّحِيمٌ.",
      transliteration:
          "Rabbanagh-fir lanaa wa li'ikhwaaninal-ladheena sabaqoonaa bil-eemaan, wa laa taj'al fee quloobinaa ghillan lilladheena aamanoo, Rabbanaa 'innaka Ra'oofur-Raheem.",
      translation:
          "Our Lord, forgive us and our brothers who preceded us in faith, and leave no resentment in our hearts toward those who believe. Our Lord, You are Kind, Merciful. (Surah Al-Hashr 59:10)",
      count: 1,
      reference: "Surah Al-Hashr 59:10",
    ),
  ];

  // ========== GRAVEYARD ==========
  /// What is said at the grave itself. Kept apart from الدعاء للمتوفين:
  /// that section is what you say for the dead wherever you are, this is
  /// what you say standing at the graves.
  static final List<AzkarItem> maqabir = [
    AzkarItem(
      id: "pd8",
      arabic:
          "السَّلَامُ عَلَيْكُمْ أَهْلَ الدِّيَارِ مِنَ الْمُؤْمِنِينَ وَالْمُسْلِمِينَ، وَإِنَّا إِنْ شَاءَ اللَّهُ لَلَاحِقُونَ، أَسْأَلُ اللَّهَ لَنَا وَلَكُمُ الْعَافِيَةَ.",
      transliteration:
          "As-Salaamu 'alaykum 'ahlad-diyaari minal-mu'mineena wal-muslimeen, wa 'innaa 'in shaa' Allaahu lalaahiqoon, 'as'alullaaha lanaa wa lakumul-'aafiyah.",
      translation:
          "Peace be upon you, people of these dwellings, among the believers and the Muslims. We shall, God willing, join you. I ask Allah for well-being for us and for you. (Said when visiting a grave, for a father or a mother)",
      count: 1,
      reference: "Muslim 975",
    ),
    AzkarItem(
      id: "pd9",
      arabic:
          "اللَّهُمَّ اغْفِرْ لِلْمُسْلِمِينَ وَالْمُسْلِمَاتِ، وَالْمُؤْمِنِينَ وَالْمُؤْمِنَاتِ، الْأَحْيَاءِ مِنْهُمْ وَالْأَمْوَاتِ.",
      transliteration:
          "Allaahummagh-fir lil-muslimeena wal-muslimaat, wal-mu'mineena wal-mu'minaat, al-'ahyaa'i minhum wal-'amwaat.",
      translation:
          "O Allah, forgive the Muslim men and the Muslim women, the believing men and the believing women, the living among them and the dead. (For all the deceased Muslims)",
      count: 1,
      reference:
          "The hadith of 'Ubada ibn as-Samit: whoever seeks forgiveness for the believing men and women has a good deed written for him for each one of them (at-Tabarani; hasan per al-Albani)",
      freeCount: true,
    ),
    AzkarItem(
      id: "pd10",
      arabic:
          "يَرْحَمُ اللَّهُ الْمُسْتَقْدِمِينَ مِنَّا وَالْمُسْتَأْخِرِينَ.",
      transliteration:
          "Yarhamullaahul-mustaqdimeena minnaa wal-musta'khireen.",
      translation:
          "May Allah have mercy on those of us who have gone before and those who come later. (For all the deceased Muslims)",
      count: 1,
      reference: "Muslim 974 (the Prophet's words at Baqi' as reported by Aisha)",
      freeCount: true,
    ),
  ];

  // ========== GUIDED PRAYER STEPS ==========
  // The steps in prayer order. Most steps reuse the AzkarItem objects from the
  // lists above (by id) so the texts stay in sync; steps that only need an
  // explanation carry a [body] instead of items, and a step whose detail the
  // schools differ on carries one short [diff] line rather than choosing sides.
  static final List<SalahStep> salahSteps = [
    SalahStep(
      group: "before",
      title: "الطهارة والوضوء",
      titleEn: "Purity and wudu",
      note: "قبل الصلاة لا بد أن تكون على طهارة. والوضوء معناه أن تغسل أعضاءك بالماء. أتمّ الوضوء، والسواك قبله أحسن. وإذا فرغت فقل الذكر الذي تحته.",
      noteEn:
          "Wudu is a condition of a valid prayer. Make it well (the siwak before it is recommended), and when you finish say this.",
      items: [byId('ss16')],
    ),
    SalahStep(
      group: "before",
      title: "شروط الصلاة والنية",
      titleEn: "Conditions of the prayer and the intention",
      body: "قبل التكبير تأكد من خمسة أشياء: دخل وقت الصلاة، وأنت على طهارة، وعورتك مغطاة، ووجهك إلى القبلة، ونويت بقلبك. والنية معناها أن تعزم بقلبك على أن تصلي هذه الصلاة لله. ولا تحتاج أن تقولها بصوتك.",
      bodyEn:
          "Before the takbir, check: the time has begun, you are pure, your awrah is covered, you face the qibla, and you have formed the intention. The intention is in the heart: it is simply resolving to pray this particular prayer for Allah, and saying it out loud is not required.",
      diff: "النية في القلب عند الحنفية والشافعية والحنابلة، ولا يقولونها بصوت. والمالكية يستحبون أن تقولها بصوت.",
      diffEn:
          "Most schools (Hanafi, Shafi'i, Hanbali) hold that the intention is not said out loud; the Malikis consider saying it recommended.",
      items: [],
    ),
    SalahStep(
      group: "before",
      title: "الأذان والإقامة",
      titleEn: "Adhan and iqama",
      note: "ردد وراء المؤذن كلمة كلمة. وبعد الأذان صلِّ على النبي ﷺ، ثم قل الدعاء الذي تحته.",
      noteEn:
          "Repeat what the muezzin says, send blessings on the Prophet, then say this dua when the adhan ends.",
      items: [byId('ss1')],
    ),
    SalahStep(
      group: "before",
      title: "دخول المسجد",
      titleEn: "Entering the mosque",
      note: "ادخل برجلك اليمنى، وقل الدعاء. وقبل أن تجلس صلِّ ركعتين.",
      noteEn: "Step in with your right foot, say the dua, and pray two rak'ahs before sitting.",
      items: [byId('ss3')],
    ),
    SalahStep(
      group: "during",
      title: "تكبيرة الإحرام",
      titleEn: "The opening takbir",
      note: "قف متجهاً إلى القبلة. ارفع يديك إلى مستوى كتفيك أو أذنيك. وقل: الله أكبر. وبها تبدأ الصلاة.",
      noteEn:
          "Face the qibla, raise your hands to shoulder or ear level, and say Allahu akbar. The prayer begins with it.",
      diff: "مكان اليدين بعد التكبير: الحنفية والشافعية والحنابلة يضعون اليد اليمنى على اليسرى. والمالكية يرسلونهما إلى الجانبين.",
      diffEn:
          "Hands after the takbir: most schools place the right hand over the left; the Malikis pray with the hands at the sides.",
      items: [byId('ss17')],
    ),
    SalahStep(
      group: "during",
      title: "دعاء الاستفتاح",
      titleEn: "The opening supplication",
      note: "يقال بعد التكبير وقبل الفاتحة. وأي صيغة ثبتت عن النبي ﷺ تجزئ. ومنها هاتان.",
      noteEn:
          "Said after the takbir and before al-Fatiha. Any form authentically reported from the Prophet is valid; these are two of them.",
      items: [byId('ss9'), byId('ss20')],
    ),
    SalahStep(
      group: "during",
      title: "سورة الفاتحة",
      titleEn: "Surah al-Fatiha",
      note: "الفاتحة ركن، أي لا تصح الصلاة بدونها. وتقرأ في كل ركعة، في الفريضة والنافلة.",
      noteEn: "A pillar without which the prayer is invalid, recited in every rak'ah.",
      diff: "البسملة: الحنفية والشافعية يقولونها بصوت في الصلاة الجهرية. والمالكية والحنابلة يقولونها سراً.",
      diffEn:
          "The basmala: the Hanafis and Shafi'is say it aloud in the audible prayers; the Malikis and Hanbalis say it quietly.",
      items: [byId('ss18')],
    ),
    SalahStep(
      group: "during",
      title: "سورة بعد الفاتحة",
      titleEn: "A surah after al-Fatiha",
      note: "بعد الفاتحة اقرأ سورة كاملة أو ما تحفظه من القرآن. ويكون ذلك في الركعتين الأولى والثانية. وتطيل في الأولى أكثر من الثانية.",
      noteEn:
          "After al-Fatiha it is recommended to recite a surah or whatever is easy of the Qur'an, in the first two rak'ahs, making the first longer than the second.",
      body: "قال الله تعالى: ﴿فَاقْرَءُوا مَا تَيَسَّرَ مِنَ الْقُرْآنِ﴾. أي اقرأ ما تستطيع وما تحفظه، ولو آية أو ثلاث آيات. وهذا مثالان: سورة الإخلاص، وسورة الكوثر.",
      bodyEn:
          "Allah says: \"so recite what is easy of the Qur'an\". Whatever you have memorised is enough, even one or three verses. These two surahs are examples.",
      diff: "في الركعتين الثالثة والرابعة من الفريضة يقرأ أكثر العلماء الفاتحة وحدها. وفي النافلة يقرأ بعدها سورة.",
      diffEn:
          "Third and fourth rak'ahs of an obligatory prayer: most schools recite al-Fatiha only; in voluntary prayers a surah after it is recommended.",
      items: [byId('ss21'), byId('ss22')],
    ),
    SalahStep(
      group: "during",
      title: "الركوع",
      titleEn: "Ruku (bowing)",
      note: "قل: الله أكبر وأنت تنحني. ثم ضع يديك على ركبتيك. واجعل ظهرك مستوياً. وقل التسبيح ثلاث مرات أو أكثر.",
      noteEn:
          "Say Allahu akbar as you go down, place your hands on your knees, keep your back level, and say the tasbih three times or more.",
      diff: "التسبيح في الركوع: ثلاث مرات عند أكثر العلماء، وهي أقل الكمال. والحنفية يجزئ عندهم مرة واحدة.",
      diffEn:
          "The tasbih in ruku: three is the minimum for full reward in most schools; the Hanafis require one.",
      items: [byId('ss10'), byId('ss13')],
    ),
    SalahStep(
      group: "during",
      title: "الرفع من الركوع",
      titleEn: "Rising from ruku",
      note: "ارفع رأسك وأنت تقول: سمع الله لمن حمده. ثم قل وأنت قائم مطمئن: ربنا ولك الحمد.",
      noteEn:
          "Say \"Allah hears whoever praises Him\" as you rise, then \"our Lord, to You belongs all praise\" standing calmly.",
      items: [byId('ss11')],
    ),
    SalahStep(
      group: "during",
      title: "السجود",
      titleEn: "Sujud (prostration)",
      note: "قل: الله أكبر. ثم اسجد على سبعة أعضاء: الجبهة مع الأنف، والكفان، والركبتان، وأطراف القدمين.",
      noteEn:
          "Say Allahu akbar and prostrate on seven limbs: the forehead with the nose, both hands, both knees, and the toes.",
      items: [byId('ss12'), byId('ss13')],
    ),
    SalahStep(
      group: "during",
      title: "الجلوس بين السجدتين",
      titleEn: "Sitting between the two prostrations",
      note: "اجلس مطمئناً، وقل الدعاء الذي تحته. ثم قل: الله أكبر، واسجد السجدة الثانية.",
      noteEn: "Sit calmly, say the dua, then say Allahu akbar and make the second prostration.",
      items: [byId('ss14')],
    ),
    SalahStep(
      group: "during",
      title: "الركعة الثانية",
      titleEn: "The second rak'ah",
      body: "قف للركعة الثانية، واقرأ الفاتحة وسورة بعدها. ثم اركع واسجد كما فعلت في الأولى. ثم اجلس للتشهد. وفي الصلاة الرباعية تقف بعد التشهد الأول، وتصلي ركعتين بالفاتحة وحدها.",
      bodyEn:
          "Stand for the second rak'ah, recite al-Fatiha and a surah after it, then bow and prostrate as in the first, then sit for the tashahhud. In a four-rak'ah prayer you stand after the first tashahhud and pray two rak'ahs with al-Fatiha only.",
      items: [],
    ),
    SalahStep(
      group: "during",
      title: "التشهد",
      titleEn: "Tashahhud",
      note: "اجلس للتشهد واقرأه. ثم صلِّ على النبي ﷺ بعده.",
      noteEn: "Sit for the tashahhud, recite it, then send blessings on the Prophet.",
      diff: "السبابة: الشافعية يرفعونها عند قول (إلا الله) ويبقونها إلى السلام. والحنفية يرفعونها عند (لا إله إلا الله) ثم يقبضونها. والحنابلة يشيرون بها عند الدعاء.",
      diffEn:
          "The index finger: the Shafi'is raise it at \"except Allah\" and keep it to the salam, the Hanafis at \"there is no god but Allah\" then close the hand, the Hanbalis point with it during the dua.",
      items: [byId('ss7')],
    ),
    SalahStep(
      group: "during",
      title: "الصلاة على النبي",
      titleEn: "Blessings on the Prophet",
      note: "تقال بعد التشهد. وأوكدها في التشهد الأخير قبل الدعاء.",
      noteEn: "Said after the tashahhud, and most emphasised in the final one before the dua.",
      items: [byId('ss8')],
    ),
    SalahStep(
      group: "during",
      title: "دعاء قبل السلام",
      titleEn: "Dua before the salam",
      note: "أفضل ما تدعو به ما ثبت عن النبي ﷺ. وهذان دعاءان منه.",
      noteEn: "The best dua is what is authentically reported from the Prophet; these two are among them.",
      items: [byId('ss15'), byId('ss23')],
    ),
    SalahStep(
      group: "during",
      title: "السلام",
      titleEn: "The salams that end the prayer",
      note: "التسليم آخر شيء في الصلاة، وبه تخرج منها. التفت برأسك إلى يمينك حتى يرى من بجانبك بياض خدك، وقل: «السلام عليكم ورحمة الله». ثم التفت إلى شمالك وقل مثلها.",
      noteEn:
          "The tasleem is the last act of the prayer and the prayer ends with it: turn to your right until the whiteness of your cheek is seen and say «as-salamu alaykum wa rahmatullah», then to your left the same.",
      body: "التسليم معناه أن تخرج من الصلاة. لا تخرج منها إلا به، وهو آخر ما تفعله فيها. والتفت برأسك لا بجسمك، حتى يرى من عن يمينك بياض خدك، فتقول: «السلام عليكم ورحمة الله». ثم تلتفت إلى شمالك فتقول مثلها. وإن كنت في جماعة فانوِ به السلام على من عن يمينك وشمالك من المصلين، وعلى الملائكة الحافظين.",
      bodyEn:
          "The tasleem is what makes leaving the prayer lawful: you do not come out of it except by it, and it is the last thing you do in it. Turn your head, not your body, until the one on your right can see the whiteness of your cheek, and say «as-salamu alaykum wa rahmatullah»; then turn to your left and say the same. In congregation, you intend by it the greeting of the worshippers and the recording angels on your right and your left.",
      diff: "عدد التسليمات: تسليمتان عند أكثر العلماء، والمالكية يكتفون بتسليمة واحدة. ولفظ التسليمتين في أكثر الروايات: «السلام عليكم ورحمة الله» فيهما. وجاء في رواية عند أبي داود (٩٩٧) بزيادة «وبركاته» في التسليمة الأولى.",
      diffEn:
          "The number of salams: two in most schools, and the Malikis consider one sufficient. The wording in most narrations is «as-salamu alaykum wa rahmatullah» in both salams, and one narration, Abu Dawud 997, adds «wa barakatuh» to the first.",
      items: [byId('ss19')],
    ),
    SalahStep(
      group: "after",
      title: "أذكار بعد السلام",
      titleEn: "Adhkar after the prayer",
      body: "بعد التسليم قل: أستغفر الله، ثلاث مرات. ثم قل أذكار ما بعد الصلاة التي تحت. ثم سبح ثلاثاً وثلاثين، واحمد ثلاثاً وثلاثين، وكبّر ثلاثاً وثلاثين، وأتم المئة بالتهليل. ثم اقرأ آية الكرسي، ثم المعوذات.",
      bodyEn:
          "After the salams: ask forgiveness three times, then the adhkar of the prayer, then say subhanallah, alhamdulillah and Allahu akbar thirty-three times each and complete a hundred with the tahlil, then recite Ayat al-Kursi and the three mu'awwidhat.",
      items: [
        byId('p1'),
        byId('p2'),
        byId('p3'),
        byId('p4'),
        byId('p5'),
        byId('p6'),
        byId('p7'),
        byId('p8'),
      ],
    ),
  ];

  // The body of every prayer whose structure is two rak'ahs. Istikhara, the
  // rawatib, duha and tahiyyat al-masjid all use this same cycle, so the
  // words are written once and every one of them stays performable.
  static List<SalahStep> _twoRakah(String group) => [
    SalahStep(
      group: group,
      title: "تكبيرة الإحرام",
      titleEn: "The opening takbir",
      note: "استقبل القبلة، وارفع يديك إلى مستوى كتفيك، وقل: الله أكبر.",
      noteEn: "Face the qibla, raise your hands to your shoulders, and say Allahu akbar.",
      repeat: "مرة واحدة، وبها تبدأ الصلاة",
      repeatEn: "once, and it opens the prayer",
      items: [byId('ss17')],
    ),
    SalahStep(
      group: group,
      title: "دعاء الاستفتاح",
      titleEn: "The opening supplication",
      note: "بعد التكبير وقبل الفاتحة.",
      noteEn: "After the takbir and before al-Fatiha.",
      repeat: "مرة واحدة في أول الصلاة",
      repeatEn: "once, at the start of the prayer",
      items: [byId('ss9')],
    ),
    SalahStep(
      group: group,
      title: "الفاتحة ثم ما تيسر",
      titleEn: "Al-Fatiha, then what is easy",
      note: "اقرأ الفاتحة، ثم سورة أو ما تحفظه من القرآن.",
      noteEn: "Recite al-Fatiha, then a surah or whatever you have memorised.",
      repeat: "في كل ركعة",
      repeatEn: "in every rak'ah",
      items: [byId('ss18'), byId('ss21')],
    ),
    SalahStep(
      group: group,
      title: "الركوع",
      titleEn: "Ruku",
      note: "قل: الله أكبر واركع. وضع يديك على ركبتيك. واستوِ ظهرك.",
      noteEn: "Say Allahu akbar and bow, hands on the knees, back level.",
      repeat: "ركوع واحد في كل ركعة",
      repeatEn: "one ruku in each rak'ah",
      items: [byId('ss10')],
    ),
    SalahStep(
      group: group,
      title: "الرفع من الركوع",
      titleEn: "Rising from ruku",
      note: "ارفع وأنت تقول: سمع الله لمن حمده. ثم قل: ربنا ولك الحمد.",
      noteEn: "Rise and say: Allah hears whoever praises Him, then: our Lord, to You belongs all praise.",
      repeat: "مرة بعد كل ركوع",
      repeatEn: "once after each ruku",
      items: [byId('ss11')],
    ),
    SalahStep(
      group: group,
      title: "السجود",
      titleEn: "Sujud",
      note: "قل: الله أكبر واسجد على سبعة أعضاء. وقل التسبيح ثلاث مرات.",
      noteEn: "Say Allahu akbar and prostrate on seven limbs, saying the tasbih three times.",
      repeat: "سجدتان في كل ركعة",
      repeatEn: "two prostrations in each rak'ah",
      items: [byId('ss12'), byId('ss13')],
    ),
    SalahStep(
      group: group,
      title: "الجلوس بين السجدتين",
      titleEn: "Sitting between the two prostrations",
      note: "اجلس مطمئناً وقل: رب اغفر لي. ثم اسجد الثانية.",
      noteEn: "Sit calmly and say: my Lord, forgive me, then make the second prostration.",
      repeat: "بين كل سجدتين",
      repeatEn: "between each pair of prostrations",
      items: [byId('ss14')],
    ),
    SalahStep(
      group: group,
      title: "الركعة الثانية",
      titleEn: "The second rak'ah",
      note: "قف وافعل كما فعلت في الأولى: الفاتحة وسورة، ثم ركوع وسجود.",
      noteEn: "Stand and do as you did in the first: al-Fatiha and a surah, then ruku and sujud.",
      body: "إن كانت الصلاة أكثر من ركعتين فاجلس للتشهد بعد الثانية. ثم قف للثالثة بالفاتحة وحدها.",
      bodyEn: "If the prayer has more than two rak'ahs, sit for the tashahhud after the second, then stand for the third with al-Fatiha alone.",
      repeat: "حتى تتم ركعتين",
      repeatEn: "until the two rak'ahs are complete",
      items: [],
    ),
    SalahStep(
      group: group,
      title: "التشهد والصلاة على النبي",
      titleEn: "Tashahhud and the blessings on the Prophet",
      note: "اجلس للتشهد واقرأه. ثم صلِّ على النبي ﷺ.",
      noteEn: "Sit for the tashahhud, recite it, then send blessings on the Prophet.",
      repeat: "في التشهد الأخير",
      repeatEn: "in the final sitting",
      items: [byId('ss7'), byId('ss8')],
    ),
    SalahStep(
      group: group,
      title: "السلام",
      titleEn: "The salam",
      note: "التسليم آخر الصلاة وبه تنتهي. التفت إلى يمينك وقل: «السلام عليكم ورحمة الله»، ثم إلى شمالك بمثلها.",
      noteEn:
          "The tasleem is the last act of the prayer and ends it: turn right and say «as-salamu alaykum wa rahmatullah», then left the same.",
      body: "التفت برأسك لا بجسمك حتى يرى من بجانبك بياض خدك. والتسليمة الأولى تخرجك من الصلاة عند أكثر العلماء، والثانية تمام للسنة.",
      bodyEn:
          "Turn your head, not your body, until the whiteness of your cheek is seen. In most schools the first salam takes you out of the prayer and the second completes the sunnah.",
      repeat: "تسليمتان، وبها تنتهي الصلاة",
      repeatEn: "two salams, and the prayer ends",
      items: [byId('ss19')],
    ),
  ];

  // ========== ISTIKHARA, JANAZAH, QIYAM, NAWAFIL AND THE ECLIPSE ==========
  // One canonical walkthrough per prayer, all drawn with the same card widget
  // as the fard steps above. Every step carries the action, the words said at
  // that position, and its repetition count.
  static final List<SalahStep> salahMoreSteps = [
    // ---------------- Istikhara ----------------
    SalahStep(
      group: "istikhara",
      title: "صلاة الاستخارة",
      titleEn: "The istikhara prayer",
      summary: "ركعتان تصليهما تطوعاً. تصليهما وحدك في أي وقت، إلا أوقات النهي. ثم تدعو بدعاء الاستخارة بعد السلام، وتذكر حاجتك.",
      summaryEn:
          "Two rak'ahs other than the obligatory prayer, prayed alone at any time outside the disliked times, then the istikhara dua after the salam, naming your need.",
      items: [],
    ),
    SalahStep(
      group: "istikhara",
      title: "قبل أن تبدأ",
      titleEn: "Before you begin",
      note: "توضأ، واستحضر الأمر الذي تريد أن تستخير فيه. ولا تستخير في واجب ولا في حرام.",
      noteEn: "Make wudu, bring the matter to mind, and do not seek guidance about what is obligatory or forbidden.",
      body: "قال النبي ﷺ: «إذا همَّ أحدكم بالأمر فليركع ركعتين من غير الفريضة ثم ليقل…». فأنت تستخير في الأمور المباحة التي لا تعرف أين الخير فيها.",
      bodyEn:
          "The Prophet said: «When one of you is about to do something, let him pray two rak'ahs other than the obligatory, then say…». Istikhara is for permissible matters where the right way is unclear.",
      source: "Al-Bukhari 1166",
      items: [],
    ),
    ..._twoRakah("istikhara"),
    SalahStep(
      group: "istikhara",
      title: "دعاء الاستخارة",
      titleEn: "The istikhara dua",
      note: "بعد السلام تذكر حاجتك مكان قول «هذا الأمر». ثم امضِ لما انشرح له صدرك.",
      noteEn: "After the salam, name your need where the dua says «this matter», then go ahead with what your heart is at ease with.",
      repeat: "مرة واحدة بعد كل استخارة",
      repeatEn: "once after each istikhara",
      diff: "موضع الدعاء: بعد السلام هو ظاهر الحديث. وذهب بعض العلماء إلى أن قبله جائز.",
      diffEn:
          "Where the dua is said: after the salam is what the hadith shows; some scholars allow it before the salam.",
      items: [byId('ss5')],
    ),
    // ---------------- The funeral prayer ----------------
    SalahStep(
      group: "janazah",
      title: "صلاة الجنازة",
      titleEn: "The funeral prayer",
      summary: "أربع تكبيرات، ولا ركوع فيها ولا سجود. تصلى قائماً في جماعة. ووقتها بعد تغسيل الميت وتكفينه، وقبل دفنه.",
      summaryEn:
          "Four takbirs with no bowing or prostration, prayed standing, in congregation, after the body is washed and shrouded and before burial.",
      items: [],
    ),
    SalahStep(
      group: "janazah",
      title: "التكبيرة الأولى ثم الفاتحة",
      titleEn: "The first takbir, then al-Fatiha",
      note: "كبّر وأنت قائم. ثم اقرأ الفاتحة سراً.",
      noteEn: "Make the takbir standing, then recite al-Fatiha quietly.",
      repeat: "التكبيرة ١ من ٤",
      repeatEn: "takbir 1 of 4",
      diff: "الفاتحة هنا: أكثر العلماء يقرأونها بعد التكبير الأول. والحنفية يقرأون الثناء بدلها.",
      diffEn:
          "Al-Fatiha here: most schools recite it after the first takbir; the Hanafis recite the opening praise instead.",
      source: "Al-Bukhari 1335",
      items: [byId('ss18')],
    ),
    SalahStep(
      group: "janazah",
      title: "التكبيرة الثانية ثم الصلاة على النبي",
      titleEn: "The second takbir, then the blessings",
      note: "كبّر الثانية. ثم صلِّ على النبي ﷺ بالصلاة الإبراهيمية.",
      noteEn: "Make the second takbir, then send the Ibrahimiyya blessings.",
      repeat: "التكبيرة ٢ من ٤",
      repeatEn: "takbir 2 of 4",
      source: "Al-Bukhari 3370; Muslim 406",
      items: [byId('ss8')],
    ),
    SalahStep(
      group: "janazah",
      title: "التكبيرة الثالثة ثم الدعاء للميت",
      titleEn: "The third takbir, then the dua for the deceased",
      note: "كبّر الثالثة ثم ادعُ. وإن كان الميت امرأة فقل: «اغفر لها وارحمها».",
      noteEn: "Make the third takbir, then supplicate. For a woman, say «forgive her and have mercy on her».",
      repeat: "التكبيرة ٣ من ٤",
      repeatEn: "takbir 3 of 4",
      source: "Muslim 963; Abu Dawud 3201 (Sahih - Al-Albani)",
      items: [byId('pd4'), byId('pd6')],
    ),
    SalahStep(
      group: "janazah",
      title: "التكبيرة الرابعة",
      titleEn: "The fourth takbir",
      note: "كبّر الرابعة. ثم سلّم تسليمة واحدة عن يمينك.",
      noteEn: "Make the fourth takbir, then give one salam to your right.",
      repeat: "التكبيرة ٤ من ٤",
      repeatEn: "takbir 4 of 4",
      source: "Al-Bukhari 1333; Muslim 951; Abu Dawud 61 (Hasan Sahih - Al-Albani)",
      items: [],
    ),
    SalahStep(
      group: "janazah",
      title: "بعد الصلاة",
      titleEn: "After the prayer",
      note: "ادعُ للميت ولأهله، واذكرهم بخير، ولا ترفع صوتك.",
      noteEn: "Supplicate for the deceased and the family, mention them well, and do not raise your voice.",
      source: "Muslim 975",
      items: [byId('pd7')],
    ),
    // ---------------- Qiyam al-layl ----------------
    SalahStep(
      group: "qiyam",
      title: "قيام الليل",
      titleEn: "Qiyam al-layl",
      summary: "ركعتان ركعتان، من بعد العشاء إلى الفجر. وأفضله الثلث الأخير. ويختم بالوتر. والصلاة في البيت أفضل من المسجد.",
      summaryEn:
          "Two rak'ahs at a time, from after Isha until Fajr, best in the last third, closed with witr, and better prayed at home.",
      items: [],
    ),
    SalahStep(
      group: "qiyam",
      title: "النية وعدد الركعات",
      titleEn: "The intention and the number of rak'ahs",
      note: "انوِ بقلبك قيام الليل. وصلِّ ركعتين ركعتين. والنية لا تقال بصوتك.",
      noteEn: "Resolve in your heart to pray at night, two rak'ahs at a time; the intention is not said out loud.",
      body: "لم يزد النبي ﷺ في رمضان ولا في غيره على إحدى عشرة ركعة. يصلي أربعاً ثم أربعاً ثم ثلاثاً. ويجوز أقل من ذلك. والمهم أن تطمئن وتطيل.",
      bodyEn:
          "The Prophet never went beyond eleven rak'ahs in Ramadan or outside it: four, then four, then three. Less is allowed; what matters is calm and length.",
      repeat: "ركعتان ركعتان",
      repeatEn: "two rak'ahs at a time",
      source: "Al-Bukhari 1; Al-Bukhari 990; Al-Bukhari 1147",
      items: [],
    ),
    SalahStep(
      group: "qiyam",
      title: "أفضل وقتها",
      titleEn: "The best time",
      note: "أفضل وقتها الثلث الأخير من الليل.",
      noteEn: "The last third of the night is best.",
      body:
          "قال النبي ﷺ: «ينزل ربنا تبارك وتعالى كل ليلة إلى السماء الدنيا حين يبقى ثلث الليل الآخر، يقول: من يدعوني فأستجيب له، من يسألني فأعطيه، من يستغفرني فأغفر له».",
      bodyEn:
          "The Prophet said: «Our Lord descends every night to the lowest heaven when the last third remains, saying: who calls on Me that I may answer, who asks that I may give, who seeks forgiveness that I may forgive.»",
      repeat: "كل ليلة",
      repeatEn: "every night",
      source: "Al-Bukhari 1145",
      items: [],
    ),
    SalahStep(
      group: "qiyam",
      title: "دعاء الاستفتاح",
      titleEn: "The opening dua",
      note: "إذا قمت من الليل فابدأ بهذا الدعاء بعد تكبيرة الإحرام.",
      noteEn: "When you rise at night, begin with this after the opening takbir.",
      repeat: "مرة واحدة في أول كل قيام",
      repeatEn: "once at the start of each night prayer",
      items: [byId('ss24')],
    ),
    SalahStep(
      group: "qiyam",
      title: "الركعتان: الفاتحة وما تيسر",
      titleEn: "Each pair: al-Fatiha and what is easy",
      note: "اقرأ الفاتحة ثم ما تيسر. وأطل القيام والركوع والسجود.",
      noteEn: "Recite al-Fatiha then what is easy, and make the standing, bowing and prostration long.",
      body: "ثم اركع وأطل. ثم ارفع. واسجد سجدتين، واجلس بينهما. ثم قم للركعة الثانية وافعل مثلها.",
      bodyEn:
          "Then bow at length, rise, make two prostrations, sit between them, then stand for the second rak'ah and do the same.",
      repeat: "في كل ركعة",
      repeatEn: "in every rak'ah",
      source: "Al-Bukhari 1147",
      items: [byId('ss18'), byId('ss21')],
    ),
    SalahStep(
      group: "qiyam",
      title: "التشهد والسلام",
      titleEn: "Tashahhud and salam",
      note: "تشهد، وصلِّ على النبي ﷺ، وسلّم بعد كل ركعتين.",
      noteEn: "Recite the tashahhud, send blessings on the Prophet, and give the salam after each pair.",
      repeat: "بعد كل ركعتين",
      repeatEn: "after every two rak'ahs",
      items: [byId('ss7'), byId('ss8'), byId('ss19')],
    ),
    SalahStep(
      group: "qiyam",
      title: "الوتر",
      titleEn: "Witr",
      note: "أوتر بركعة بعد الشفع، أو بثلاث. واجعل الوتر آخر صلاتك في الليل.",
      noteEn: "Pray witr as one rak'ah after the even ones, or three, and make it your last prayer at night.",
      body:
          "قال النبي ﷺ: «يا أهل القرآن أوتروا فإن الله وتر يحب الوتر»، وقال: «اجعلوا آخر صلاتكم بالليل وتراً».",
      bodyEn:
          "The Prophet said: «O people of the Qur'an, pray witr, for Allah is One and loves the odd», and: «Make your last prayer at night the witr.»",
      repeat: "ركعة، وأقل الكمال ثلاث",
      repeatEn: "one rak'ah, three is fuller",
      diff: "الوتر: سنة مؤكدة عند أكثر العلماء، وواجب عند الحنفية.",
      diffEn: "Witr is a confirmed sunnah for most schools and obligatory for the Hanafis.",
      source: "Abu Dawud 1416 (Sahih - Al-Albani); Al-Bukhari 998",
      items: [byId('ss6')],
    ),
    // ---------------- The regular nawafil ----------------
    SalahStep(
      group: "nawafil",
      title: "النوافل",
      titleEn: "The regular nawafil",
      summary: "كل صلاة هنا ركعتان تصليهما وحدك: الرواتب قبل الفريضة وبعدها، والضحى بعد طلوع الشمس، وتحية المسجد عند الدخول. والوتر في قسم قيام الليل.",
      summaryEn:
          "Every prayer here is two rak'ahs prayed alone: the rawatib before and after the fard, duha after sunrise, and the mosque greeting on entry. Witr is in the qiyam section.",
      items: [],
    ),
    ..._twoRakah("nawafil"),
    SalahStep(
      group: "nawafil",
      title: "السنن الرواتب: اثنتا عشرة ركعة",
      titleEn: "The rawatib: twelve rak'ahs",
      note: "أربع قبل الظهر وركعتان بعدها. وركعتان بعد المغرب. وركعتان بعد العشاء. وركعتان قبل الفجر.",
      noteEn: "Four before Dhuhr and two after, two after Maghrib, two after Isha, and two before Fajr.",
      body:
          "قال النبي ﷺ: «من صلى اثنتي عشرة ركعة في يوم وليلة بُني له بيت في الجنة»، وكان لا يدع أربعاً قبل الظهر وركعتين قبل الغداة.",
      bodyEn:
          "The Prophet said: «Whoever prays twelve rak'ahs in a day and a night, a house is built for him in Paradise», and he never left four before Dhuhr and two before dawn.",
      repeat: "اثنتا عشرة ركعة في اليوم والليلة",
      repeatEn: "twelve rak'ahs a day and night",
      source: "Muslim 728; Al-Bukhari 1182",
      items: [],
    ),
    SalahStep(
      group: "nawafil",
      title: "ركعتا الفجر",
      titleEn: "The two rak'ahs before Fajr",
      note: "أوكد النوافل. تصليهما بعد طلوع الفجر وقبل الإقامة.",
      noteEn: "The most emphasised, prayed after dawn breaks and before the iqama.",
      body: "قال النبي ﷺ: «ركعتا الفجر خير من الدنيا وما فيها».",
      bodyEn: "The Prophet said: «The two rak'ahs of Fajr are better than the world and all it contains.»",
      repeat: "ركعتان",
      repeatEn: "two rak'ahs",
      source: "Muslim 725; Al-Bukhari 1163",
      items: [],
    ),
    SalahStep(
      group: "nawafil",
      title: "صلاة الضحى",
      titleEn: "The duha prayer",
      note: "أقلها ركعتان. ووقتها من ارتفاع الشمس إلى قرب الظهر.",
      noteEn: "At least two rak'ahs, from when the sun has risen until near noon.",
      body: "كان النبي ﷺ يصلي الضحى أربعاً ويزيد ما شاء الله، وأوصى أبا هريرة ألا يدعها حتى يموت.",
      bodyEn:
          "The Prophet used to pray four rak'ahs of duha and add what Allah willed, and he advised Abu Hurairah never to leave it until he died.",
      repeat: "ركعتان فأكثر",
      repeatEn: "two or more",
      source: "Muslim 719; Al-Bukhari 1178",
      items: [],
    ),
    SalahStep(
      group: "nawafil",
      title: "تحية المسجد",
      titleEn: "The greeting of the mosque",
      note: "إذا دخلت المسجد فلا تجلس حتى تصلي ركعتين. ولو كان الإمام يخطب.",
      noteEn: "On entering the mosque, do not sit until you have prayed two rak'ahs, even during the khutbah.",
      body: "أمر النبي ﷺ رجلاً دخل يوم الجمعة والنبي ﷺ يخطب أن يقوم فيركع ركعتين.",
      bodyEn: "The Prophet ordered a man who entered on Friday during the sermon to get up and pray two rak'ahs.",
      repeat: "ركعتان عند كل دخول",
      repeatEn: "two rak'ahs at each entry",
      source: "Al-Bukhari 1167; Muslim 714; Al-Bukhari 930",
      items: [],
    ),
    // ---------------- The eclipse prayer ----------------
    SalahStep(
      group: "kusuf",
      title: "صلاة الكسوف والخسوف",
      titleEn: "The eclipse prayer",
      summary: "ركعتان. في كل ركعة قيامان وركوعان وسجدتان. تصلى من ظهور الكسوف أو الخسوف إلى أن ينجلي. وحدك أو في جماعة، والجماعة أفضل.",
      summaryEn:
          "Two rak'ahs, each with two standings, two rukus and two sujuds, from the start of the eclipse until it clears, alone or in congregation, congregation better.",
      items: [],
    ),
    SalahStep(
      group: "kusuf",
      title: "التكبيرة والقيام الأول",
      titleEn: "The takbir and the first standing",
      note: "كبّر. ثم اقرأ الفاتحة وسورة طويلة.",
      noteEn: "Make the takbir, then recite al-Fatiha and a long surah.",
      repeat: "القيام ١ من ٢ في الركعة الأولى",
      repeatEn: "standing 1 of 2 in the first rak'ah",
      source: "Al-Bukhari 1044; Muslim 901",
      items: [byId('ss17'), byId('ss18')],
    ),
    SalahStep(
      group: "kusuf",
      title: "الركوع الأول",
      titleEn: "The first ruku",
      note: "اركع ركوعاً طويلاً، وسبّح فيه.",
      noteEn: "Bow at length and say the tasbih.",
      repeat: "الركوع ١ من ٢",
      repeatEn: "ruku 1 of 2",
      source: "Al-Bukhari 1044",
      items: [byId('ss10')],
    ),
    SalahStep(
      group: "kusuf",
      title: "القيام الثاني",
      titleEn: "The second standing",
      note: "ارفع وقل: سمع الله لمن حمده. ثم اقرأ الفاتحة وسورة أقصر من الأولى.",
      noteEn: "Rise saying Allah hears whoever praises Him, then recite al-Fatiha and a shorter surah.",
      repeat: "القيام ٢ من ٢",
      repeatEn: "standing 2 of 2",
      source: "Al-Bukhari 1044",
      items: [byId('ss11'), byId('ss18'), byId('ss21')],
    ),
    SalahStep(
      group: "kusuf",
      title: "الركوع الثاني",
      titleEn: "The second ruku",
      note: "اركع مرة أخرى، وهو أقصر من الأول.",
      noteEn: "Bow again, shorter than the first.",
      repeat: "الركوع ٢ من ٢",
      repeatEn: "ruku 2 of 2",
      source: "Al-Bukhari 1044",
      items: [byId('ss10')],
    ),
    SalahStep(
      group: "kusuf",
      title: "السجود",
      titleEn: "The two sujuds",
      note: "اسجد سجدتين طويلتين، واجلس بينهما.",
      noteEn: "Make two long prostrations, sitting between them.",
      repeat: "سجدتان",
      repeatEn: "two prostrations",
      source: "Al-Bukhari 1044",
      items: [byId('ss12'), byId('ss14')],
    ),
    SalahStep(
      group: "kusuf",
      title: "الركعة الثانية",
      titleEn: "The second rak'ah",
      note: "قم وافعل كما فعلت في الأولى: قيامان وقراءتان وركوعان وسجدتان. وكلها أقصر.",
      noteEn: "Stand and repeat the first rak'ah: two standings, two recitations, two rukus and two sujuds, all shorter.",
      repeat: "مثل الأولى وأقصر",
      repeatEn: "like the first, but shorter",
      source: "Al-Bukhari 1044; Muslim 901",
      items: [],
    ),
    SalahStep(
      group: "kusuf",
      title: "التشهد والسلام",
      titleEn: "Tashahhud and salam",
      note: "تشهد، وصلِّ على النبي ﷺ، وسلّم.",
      noteEn: "Recite the tashahhud, send blessings on the Prophet, and give the salam.",
      repeat: "مرة واحدة في آخر الصلاة",
      repeatEn: "once, at the end",
      items: [byId('ss7'), byId('ss8'), byId('ss19')],
    ),
    SalahStep(
      group: "kusuf",
      title: "الجهر والإسرار",
      titleEn: "Aloud or quietly",
      note: "تُجهر القراءة في خسوف القمر لأنه في الليل. وتُسرّ في كسوف الشمس لأنه في النهار.",
      noteEn: "Recite aloud in a lunar eclipse because it is a night prayer, and quietly in a solar eclipse because it is a day prayer.",
      repeat: "حسب الكسوف",
      repeatEn: "depending on which eclipse",
      source: "Dar al-Ifta al-Misriyya, fatwa 22058 (7 September 2025)",
      items: [],
    ),
    SalahStep(
      group: "kusuf",
      title: "الوقت والجماعة",
      titleEn: "The time and the congregation",
      note: "الوقت من ظهور الكسوف أو الخسوف إلى أن يزول. وتصلى وحدك أو في جماعة، والجماعة أفضل.",
      noteEn: "From the start of the eclipse until it clears; alone or in congregation, and the congregation is better.",
      repeat: "مرة واحدة لكل كسوف",
      repeatEn: "once for each eclipse",
      source: "Al-Bukhari 1044; Dar al-Ifta al-Misriyya, fatwa 22058",
      items: [],
    ),
    SalahStep(
      group: "kusuf",
      title: "ما يقال بعدها",
      titleEn: "What is said afterwards",
      note: "لا يوجد دعاء خاص ثابت للكسوف. والذي ورد أن النبي ﷺ أمر بالدعاء والتكبير والصلاة والصدقة.",
      noteEn: "No fixed dua is prescribed for the eclipse; what is reported is that the Prophet commanded dua, takbir, prayer and charity.",
      body: "ويستحب بعدها الاستغفار والصدقة. وذكّر الناس أن الشمس والقمر آيتين من آيات الله، لا ينكسفان لموت أحد ولا لحياته.",
      bodyEn:
          "After it, ask forgiveness, give charity, and remind people that the sun and the moon are two signs of Allah, not eclipsed for anyone's death or life.",
      repeat: "بعد كل كسوف",
      repeatEn: "after each eclipse",
      items: [byId('ss25')],
    ),
  ];

  // ========== RAMADAN DUAS ==========
  // Only what is authentic; anything graded da'if was left out.
  static final List<AzkarItem> ramadanDuas = [
    AzkarItem(
      id: "rd5",
      arabic: "إِنِّي صَائِمٌ، إِنِّي صَائِمٌ.",
      transliteration: "'Innee saa'im, 'innee saa'im.",
      translation:
          "I am fasting, I am fasting. (Said twice instead of answering back when someone abuses you while you fast)",
      count: 1,
      reference: "Al-Bukhari 1894; Muslim 1151",
    ),
    AzkarItem(
      id: "rd2",
      arabic: "ذَهَبَ الظَّمَأُ وَابْتَلَّتِ الْعُرُوقُ وَثَبَتَ الْأَجْرُ إِنْ شَاءَ اللَّهُ.",
      transliteration: "Dhahabaz-zama'u wabtallatil-'urooqu wa thabatal-'ajru in shaa' Allaah.",
      translation:
          "Thirst has gone, the veins are moist, and the reward is certain, if Allah wills. (Said after breaking the fast)",
      count: 1,
      reference: "Abu Dawud 2357 (Hasan - Al-Albani)",
    ),
    AzkarItem(
      id: "rd4",
      arabic:
          "ثَلَاثَةٌ لَا تُرَدُّ دَعْوَتُهُمْ: الصَّائِمُ حَتَّى يُفْطِرَ، وَالْإِمَامُ الْعَادِلُ، وَدَعْوَةُ الْمَظْلُومِ.",
      transliteration: "Thalaathatun laa turaddu da'watuhum: as-saa'imu hattaa yufrir, wal-imaamul-'aadil, wa da'watul-mazloom.",
      translation:
          "Three whose supplication is not turned back: the fasting person until he breaks his fast, the just ruler, and the supplication of the one who is wronged.",
      count: 1,
      reference: "At-Tirmidhi 3598 (Hasan - Darussalam)",
    ),
    AzkarItem(
      id: "rd3",
      arabic:
          "أَفْطَرَ عِنْدَكُمُ الصَّائِمُونَ، وَأَكَلَ طَعَامَكُمُ الْأَبْرَارُ، وَصَلَّتْ عَلَيْكُمُ الْمَلَائِكَةُ.",
      transliteration: "Aftara 'indakumus-saa'imoon, wa 'akala ta'aamakumul-'abraar, wa sallat 'alaykumul-malaa'ikah.",
      translation:
          "May those who fast break their fast in your home, may the righteous eat your food, and may the angels send blessings on you. (Said for whoever feeds you iftar)",
      count: 1,
      reference: "Abu Dawud 3854 (Sahih - Al-Albani)",
    ),
    AzkarItem(
      id: "rd1",
      arabic: "اللَّهُمَّ إِنَّكَ عَفُوٌّ كَرِيمٌ تُحِبُّ الْعَفْوَ فَاعْفُ عَنِّي.",
      transliteration: "Allaahumma 'innaka 'afuwwun kareemun tuhibbul-'afwa fa'fu 'annee.",
      translation:
          "O Allah, You are Pardoning and Generous; You love to pardon, so pardon me. (What the Prophet taught Aisha to say in Laylat al-Qadr)",
      count: 1,
      reference: "At-Tirmidhi 3513 (Sahih - Darussalam)",
    ),

  ];

  static AzkarItem byId(String id) {
    for (final list in allCategories) {
      for (final item in list) {
        if (item.id == id) return item;
      }
    }
    throw StateError('Unknown azkar id: $id');
  }
}

class SalahStep {
  /// "before", "during" or "after" the prayer, used to group the steps.
  final String group;
  final String title;
  final String titleEn;

  /// One line of guidance shown under the title.
  final String note;
  final String noteEn;

  /// Longer explanation for a step that has no text of its own to display.
  final String body;
  final String bodyEn;

  /// One short line where the four schools differ on a detail.
  final String diff;
  final String diffEn;

  /// The evidence for the step itself, shown when it has no text of its own.
  final String source;

  /// How many times the step is repeated, shown under the title.
  final String repeat;
  final String repeatEn;

  /// A one-line card at the head of a prayer: rak'ahs, time, alone or in group.
  final String summary;
  final String summaryEn;

  final List<AzkarItem> items;

  SalahStep({
    this.group = 'during',
    required this.title,
    required this.titleEn,
    this.note = '',
    this.noteEn = '',
    this.body = '',
    this.bodyEn = '',
    this.diff = '',
    this.diffEn = '',
    this.source = '',
    this.repeat = '',
    this.repeatEn = '',
    this.summary = '',
    this.summaryEn = '',
    required this.items,
  });
}

class NamesOfAllahData {
  // 99 Beautiful Names established in the Qur'an and Sahih Sunnah (al-Asma' al-Husna).
  static final List<NameOfAllah> names = [
    NameOfAllah(number: 1, arabic: "اللَّهُ", transliteration: "Allah", translation: "The One True God deserving all worship"),
    NameOfAllah(number: 2, arabic: "الرَّحْمَٰن", transliteration: "Ar-Rahman", translation: "The Entirely Merciful"),
    NameOfAllah(number: 3, arabic: "الرَّحِيم", transliteration: "Ar-Rahim", translation: "The Especially Merciful"),
    NameOfAllah(number: 4, arabic: "الْمَلِك", transliteration: "Al-Malik", translation: "The Sovereign King"),
    NameOfAllah(number: 5, arabic: "الْقُدُّوس", transliteration: "Al-Quddus", translation: "The Pure / The Most Holy"),
    NameOfAllah(number: 6, arabic: "السَّلَام", transliteration: "As-Salam", translation: "The Perfection and Giver of Peace"),
    NameOfAllah(number: 7, arabic: "الْمُؤْمِن", transliteration: "Al-Mu'min", translation: "The Granter of Security and Faith"),
    NameOfAllah(number: 8, arabic: "الْمُهَيْمِن", transliteration: "Al-Muhaymin", translation: "The Ever-Watchful Guardian"),
    NameOfAllah(number: 9, arabic: "الْعَزِيز", transliteration: "Al-Aziz", translation: "The Almighty"),
    NameOfAllah(number: 10, arabic: "الْجَبَّار", transliteration: "Al-Jabbar", translation: "The Compeller / Restorer"),
    NameOfAllah(number: 11, arabic: "الْمُتَكَبِّر", transliteration: "Al-Mutakabbir", translation: "The Supreme in Majesty"),
    NameOfAllah(number: 12, arabic: "الْخَالِق", transliteration: "Al-Khaliq", translation: "The Creator"),
    NameOfAllah(number: 13, arabic: "الْبَارِئ", transliteration: "Al-Bari'", translation: "The Maker / Originator"),
    NameOfAllah(number: 14, arabic: "الْمُصَوِّر", transliteration: "Al-Musawwir", translation: "The Fashioner"),
    NameOfAllah(number: 15, arabic: "الْأَوَّل", transliteration: "Al-Awwal", translation: "The Very First"),
    NameOfAllah(number: 16, arabic: "الْآخِر", transliteration: "Al-Akhir", translation: "The Very Last"),
    NameOfAllah(number: 17, arabic: "الظَّاهِر", transliteration: "Adh-Dhahir", translation: "The Manifest / Ascendant"),
    NameOfAllah(number: 18, arabic: "الْبَاطِن", transliteration: "Al-Batin", translation: "The Hidden / All-Encompassing"),
    NameOfAllah(number: 19, arabic: "السَّمِيع", transliteration: "As-Sami'", translation: "The All-Hearing"),
    NameOfAllah(number: 20, arabic: "الْبَصِير", transliteration: "Al-Basir", translation: "The All-Seeing"),
    NameOfAllah(number: 21, arabic: "الْمَوْلَى", transliteration: "Al-Mawla", translation: "The Protecting Patron and Lord"),
    NameOfAllah(number: 22, arabic: "النَّصِير", transliteration: "An-Nasir", translation: "The Ultimate Helper"),
    NameOfAllah(number: 23, arabic: "الْعَفُوّ", transliteration: "Al-Afuw", translation: "The Supreme Pardoner"),
    NameOfAllah(number: 24, arabic: "الْقَدِير", transliteration: "Al-Qadir", translation: "The All-Capable"),
    NameOfAllah(number: 25, arabic: "اللَّطِيف", transliteration: "Al-Latif", translation: "The Subtle and Most Kind"),
    NameOfAllah(number: 26, arabic: "الْخَبِير", transliteration: "Al-Khabir", translation: "The All-Aware"),
    NameOfAllah(number: 27, arabic: "الْوِتْر", transliteration: "Al-Witr", translation: "The Odd / Indivisibly One"),
    NameOfAllah(number: 28, arabic: "الْجَمِيل", transliteration: "Al-Jamil", translation: "The Beautiful"),
    NameOfAllah(number: 29, arabic: "الْحَيِيّ", transliteration: "Al-Hayiy", translation: "The Modest and Generous"),
    NameOfAllah(number: 30, arabic: "السِّتِّير", transliteration: "As-Sittir", translation: "The Concealer of Faults"),
    NameOfAllah(number: 31, arabic: "الْكَبِير", transliteration: "Al-Kabir", translation: "The Most Great"),
    NameOfAllah(number: 32, arabic: "الْمُتَعَال", transliteration: "Al-Muta'al", translation: "The Self-Exalted"),
    NameOfAllah(number: 33, arabic: "الْوَاحِد", transliteration: "Al-Wahid", translation: "The One"),
    NameOfAllah(number: 34, arabic: "الْقَهَّار", transliteration: "Al-Qahhar", translation: "The Irresistible Subduer"),
    NameOfAllah(number: 35, arabic: "الْحَقّ", transliteration: "Al-Haqq", translation: "The Absolute Truth"),
    NameOfAllah(number: 36, arabic: "الْمُبِين", transliteration: "Al-Mubin", translation: "The Manifest / Clear"),
    NameOfAllah(number: 37, arabic: "الْقَوِيّ", transliteration: "Al-Qawiy", translation: "The All-Strong"),
    NameOfAllah(number: 38, arabic: "الْمَتِين", transliteration: "Al-Matin", translation: "The Firm and Steadfast"),
    NameOfAllah(number: 39, arabic: "الْحَيّ", transliteration: "Al-Hayy", translation: "The Ever-Living"),
    NameOfAllah(number: 40, arabic: "الْقَيُّوم", transliteration: "Al-Qayyum", translation: "The Self-Sustaining"),
    NameOfAllah(number: 41, arabic: "الْعَلِيّ", transliteration: "Al-Aliy", translation: "The Most High"),
    NameOfAllah(number: 42, arabic: "الْعَظِيم", transliteration: "Al-Azim", translation: "The Supreme / Magnificent"),
    NameOfAllah(number: 43, arabic: "الشَّكُور", transliteration: "Ash-Shakur", translation: "The Most Appreciative"),
    NameOfAllah(number: 44, arabic: "الْحَلِيم", transliteration: "Al-Halim", translation: "The Forbearing"),
    NameOfAllah(number: 45, arabic: "الْوَاسِع", transliteration: "Al-Wasi'", translation: "The All-Encompassing"),
    NameOfAllah(number: 46, arabic: "الْعَلِيم", transliteration: "Al-Alim", translation: "The All-Knowing"),
    NameOfAllah(number: 47, arabic: "التَّوَّاب", transliteration: "At-Tawwab", translation: "The Acceptor of Repentance"),
    NameOfAllah(number: 48, arabic: "الْحَكِيم", transliteration: "Al-Hakim", translation: "The All-Wise"),
    NameOfAllah(number: 49, arabic: "الْغَنِيّ", transliteration: "Al-Ghaniy", translation: "The Self-Sufficient"),
    NameOfAllah(number: 50, arabic: "الْكَرِيم", transliteration: "Al-Karim", translation: "The Most Generous / Noble"),
    NameOfAllah(number: 51, arabic: "الْأَحَد", transliteration: "Al-Ahad", translation: "The Unique One"),
    NameOfAllah(number: 52, arabic: "الصَّمَد", transliteration: "As-Samad", translation: "The Eternal Refuge"),
    NameOfAllah(number: 53, arabic: "الْقَرِيب", transliteration: "Al-Qarib", translation: "The Ever-Near"),
    NameOfAllah(number: 54, arabic: "الْمُجِيب", transliteration: "Al-Mujib", translation: "The Responsive Answerer"),
    NameOfAllah(number: 55, arabic: "الْغَفُور", transliteration: "Al-Ghafur", translation: "The All-Forgiving"),
    NameOfAllah(number: 56, arabic: "الْوَدُود", transliteration: "Al-Wadud", translation: "The Most Loving"),
    NameOfAllah(number: 57, arabic: "الْوَلِيّ", transliteration: "Al-Waliy", translation: "The Protecting Ally"),
    NameOfAllah(number: 58, arabic: "الْحَمِيد", transliteration: "Al-Hamid", translation: "The Praiseworthy"),
    NameOfAllah(number: 59, arabic: "الْحَفِيظ", transliteration: "Al-Hafidh", translation: "The Preserver"),
    NameOfAllah(number: 60, arabic: "الْمَجِيد", transliteration: "Al-Majid", translation: "The All-Glorious"),
    NameOfAllah(number: 61, arabic: "الْفَتَّاح", transliteration: "Al-Fattah", translation: "The Opener and Judge"),
    NameOfAllah(number: 62, arabic: "الشَّهِيد", transliteration: "Ash-Shahid", translation: "The Ever-Witnessing"),
    NameOfAllah(number: 63, arabic: "الْمُقَدِّم", transliteration: "Al-Muqaddim", translation: "The Expediter"),
    NameOfAllah(number: 64, arabic: "الْمُؤَخِّر", transliteration: "Al-Mu'akhkhir", translation: "The Delayer"),
    NameOfAllah(number: 65, arabic: "الْمَلِيك", transliteration: "Al-Malik (Al-Malik al-Muqtadir)", translation: "The Omnipotent Sovereign"),
    NameOfAllah(number: 66, arabic: "الْمُقْتَدِر", transliteration: "Al-Muqtadir", translation: "The Absolute Determiner"),
    NameOfAllah(number: 67, arabic: "الْمُسَعِّر", transliteration: "Al-Musa'ir", translation: "The Regulator of Value"),
    NameOfAllah(number: 68, arabic: "الْقَابِض", transliteration: "Al-Qabid", translation: "The Withholder"),
    NameOfAllah(number: 69, arabic: "الْبَاسِط", transliteration: "Al-Basit", translation: "The Extender"),
    NameOfAllah(number: 70, arabic: "الرَّازِق", transliteration: "Ar-Raziq", translation: "The Sustainer"),
    NameOfAllah(number: 71, arabic: "الرَّزَّاق", transliteration: "Ar-Razzaq", translation: "The Supreme Provider"),
    NameOfAllah(number: 72, arabic: "الْخَلَّاق", transliteration: "Al-Khallaq", translation: "The Knowing Creator"),
    NameOfAllah(number: 73, arabic: "الرَّؤُوف", transliteration: "Ar-Ra'uf", translation: "The Most Compassionate"),
    NameOfAllah(number: 74, arabic: "الْبَرّ", transliteration: "Al-Barr", translation: "The Source of Goodness"),
    NameOfAllah(number: 75, arabic: "الْإِلَٰه", transliteration: "Al-Ilah", translation: "The Only True Deity"),
    NameOfAllah(number: 76, arabic: "الرَّبّ", transliteration: "Ar-Rabb", translation: "The Lord and Cherisher"),
    NameOfAllah(number: 77, arabic: "الرَّفِيق", transliteration: "Ar-Rafiq", translation: "The Gentle"),
    NameOfAllah(number: 78, arabic: "السُّبُّوح", transliteration: "As-Subbuh", translation: "The Glorified above all imperfection"),
    NameOfAllah(number: 79, arabic: "الطَّيِّب", transliteration: "At-Tayyib", translation: "The Pure and Good"),
    NameOfAllah(number: 80, arabic: "الْحَكَم", transliteration: "Al-Hakam", translation: "The Ultimate Judge"),
    NameOfAllah(number: 81, arabic: "الْأَكْرَم", transliteration: "Al-Akram", translation: "The Most Bountiful"),
    NameOfAllah(number: 82, arabic: "الْأَعْلَى", transliteration: "Al-A'la", translation: "The Most High"),
    NameOfAllah(number: 83, arabic: "الدَّيَّان", transliteration: "Ad-Dayyan", translation: "The Supreme Requiter"),
    NameOfAllah(number: 84, arabic: "الشَّافِي", transliteration: "Ash-Shafi", translation: "The Healer"),
    NameOfAllah(number: 85, arabic: "الْجَوَاد", transliteration: "Al-Jawad", translation: "The Most Magnanimous"),
    NameOfAllah(number: 86, arabic: "الْمَنَّان", transliteration: "Al-Mannan", translation: "The Bestower of Favors"),
    NameOfAllah(number: 87, arabic: "الْمُعْطِي", transliteration: "Al-Mu'ti", translation: "The Giver"),
    NameOfAllah(number: 88, arabic: "الْكَافِي", transliteration: "Al-Kafi", translation: "The All-Sufficient"),
    NameOfAllah(number: 89, arabic: "الْغَفَّار", transliteration: "Al-Ghaffar", translation: "The Perpetual Forgiver"),
    NameOfAllah(number: 90, arabic: "الْقَاهِر", transliteration: "Al-Qahir", translation: "The Irresistibly Supreme"),
    NameOfAllah(number: 91, arabic: "الْمُحِيط", transliteration: "Al-Muhit", translation: "The All-Encompassing"),
    NameOfAllah(number: 92, arabic: "الْوَكِيل", transliteration: "Al-Wakil", translation: "The Disposer of Affairs"),
    NameOfAllah(number: 93, arabic: "الْكَفِيل", transliteration: "Al-Kafil", translation: "The Surety / Guarantor"),
    NameOfAllah(number: 94, arabic: "الْحَسِيب", transliteration: "Al-Hasib", translation: "The Reckoner"),
    NameOfAllah(number: 95, arabic: "الرَّقِيب", transliteration: "Ar-Raqib", translation: "The Watchful"),
    NameOfAllah(number: 96, arabic: "الْقَادِر", transliteration: "Al-Qadir", translation: "The Omnipotent"),
    NameOfAllah(number: 97, arabic: "الْوَارِث", transliteration: "Al-Warith", translation: "The Inheritor of All"),
    NameOfAllah(number: 98, arabic: "الْهَادِي", transliteration: "Al-Hadi", translation: "The Guide"),
    NameOfAllah(number: 99, arabic: "النُّور", transliteration: "An-Nur", translation: "The Light of the Heavens and Earth"),
  ];
}
