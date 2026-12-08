import 'api_service.dart';

class PredefinedVerse {
  /// The ayah text as the mushaf prints it. Filled from the bundled database
  /// by [QuranVersesData.hydrateArabic]; empty until that has run.
  String arabic;
  final String translation;
  final String surahNameAr;
  final String surahNameEn;
  final int surahNumber;
  final int ayahNumber;

  PredefinedVerse({
    this.arabic = '',
    required this.translation,
    required this.surahNameAr,
    required this.surahNameEn,
    required this.surahNumber,
    required this.ayahNumber,
  });

  String getDisplayString(bool isArabic) {
    if (isArabic) {
      return '$arabic\n\n— سورة $surahNameAr ($surahNumber:$ayahNumber)';
    } else {
      return '$arabic\n\n$translation\n— Surah $surahNameEn ($surahNumber:$ayahNumber)';
    }
  }
}

class QuranVersesData {
  /// Loads every verse's Arabic from the bundled mushaf text, so the daily
  /// card, the widget and the notifications carry the same string as the
  /// reader. Safe to call more than once; a failed read leaves the verse as
  /// it was instead of replacing it with a second spelling.
  static Future<void>? _hydrating;

  static Future<void> hydrateArabic() =>
      _hydrating ??= _hydrateArabic();

  static Future<void> _hydrateArabic() async {
    var filled = 0;
    for (final verse in verses) {
      try {
        final text = await ApiService.fetchAyahText(
          verse.surahNumber,
          verse.ayahNumber,
        );
        if (text.isNotEmpty) {
          verse.arabic = text;
          filled++;
        }
      } catch (_) {
        // Keep going: one unreadable ayah must not blank the whole list.
      }
    }
    // A run that came up short was taken before the database was ready, so
    // let the next caller try again instead of caching the failure.
    if (filled < verses.length) _hydrating = null;
  }

  static final List<PredefinedVerse> verses = [
    PredefinedVerse(
      surahNumber: 2,
      ayahNumber: 152,
      translation:
          "So remember Me; I will remember you. And be grateful to Me and do not deny Me.",
      surahNameAr: "البقرة",
      surahNameEn: "Al-Baqarah",
    ),
    PredefinedVerse(
      surahNumber: 94,
      ayahNumber: 5,
      translation: "For indeed, with hardship [will be] ease.",
      surahNameAr: "الشرح",
      surahNameEn: "Ash-Sharh",
    ),
    PredefinedVerse(
      surahNumber: 2,
      ayahNumber: 286,
      translation: "Allah does not charge a soul except [with that within] its capacity. It will have [the consequence of] what [good] it has gained, and it will bear [the consequence of] what [evil] it has earned. \"Our Lord, do not impose blame upon us if we have forgotten or erred. Our Lord, and lay not upon us a burden like that which You laid upon those before us. Our Lord, and burden us not with that which we have no ability to bear. And pardon us; and forgive us; and have mercy upon us. You are our protector, so give us victory over the disbelieving people.\"",
      surahNameAr: "البقرة",
      surahNameEn: "Al-Baqarah",
    ),
    PredefinedVerse(
      surahNumber: 2,
      ayahNumber: 186,
      translation:
          "And when My servants ask you, [O Muhammad], concerning Me - indeed I am near. I respond to the invocation of the supplicant when he calls upon Me. So let them respond to Me [by obedience] and believe in Me that they may be [rightly] guided.",
      surahNameAr: "البقرة",
      surahNameEn: "Al-Baqarah",
    ),
    PredefinedVerse(
      surahNumber: 39,
      ayahNumber: 53,
      translation:
          "Say, \"O My servants who have transgressed against themselves [by sinning], do not despair of the mercy of Allah. Indeed, Allah forgives all sins. Indeed, it is He who is the Forgiving, the Merciful.\"",
      surahNameAr: "الزمر",
      surahNameEn: "Az-Zumar",
    ),
    PredefinedVerse(
      surahNumber: 13,
      ayahNumber: 28,
      translation:
          "Those who have believed and whose hearts are assured by the remembrance of Allah. Unquestionably, by the remembrance of Allah hearts are assured.\"",
      surahNameAr: "الرعد",
      surahNameEn: "Ar-Ra'd",
    ),
    PredefinedVerse(
      surahNumber: 14,
      ayahNumber: 7,
      translation:
          "And [remember] when your Lord proclaimed, 'If you are grateful, I will surely increase you [in favor]; but if you deny, indeed, My punishment is severe.' \"",
      surahNameAr: "إبراهيم",
      surahNameEn: "Ibrahim",
    ),
    PredefinedVerse(
      surahNumber: 20,
      ayahNumber: 46,
      translation: "[Allah] said, \"Fear not. Indeed, I am with you both; I hear and I see.",
      surahNameAr: "طه",
      surahNameEn: "Taha",
    ),
    PredefinedVerse(
      surahNumber: 3,
      ayahNumber: 139,
      translation:
          "So do not weaken and do not grieve, and you will be superior if you are [true] believers.",
      surahNameAr: "آل عمران",
      surahNameEn: "Ali 'Imran",
    ),
    PredefinedVerse(
      surahNumber: 65,
      ayahNumber: 3,
      translation:
          "And will provide for him from where he does not expect. And whoever relies upon Allah - then He is sufficient for him. Indeed, Allah will accomplish His purpose. Allah has already set for everything a [decreed] extent.",
      surahNameAr: "الطلاق",
      surahNameEn: "At-Talaq",
    ),
    PredefinedVerse(
      surahNumber: 40,
      ayahNumber: 60,
      translation:
          "And your Lord says, \"Call upon Me; I will respond to you.\" Indeed, those who disdain My worship will enter Hell [rendered] contemptible.",
      surahNameAr: "غافر",
      surahNameEn: "Ghafir",
    ),
    PredefinedVerse(
      surahNumber: 2,
      ayahNumber: 156,
      translation:
          "Who, when disaster strikes them, say, \"Indeed we belong to Allah, and indeed to Him we will return.\"",
      surahNameAr: "البقرة",
      surahNameEn: "Al-Baqarah",
    ),
    PredefinedVerse(
      surahNumber: 17,
      ayahNumber: 82,
      translation:
          "And We send down of the Qur'an that which is healing and mercy for the believers, but it does not increase the wrongdoers except in loss.",
      surahNameAr: "الإسراء",
      surahNameEn: "Al-Isra",
    ),
    PredefinedVerse(
      surahNumber: 21,
      ayahNumber: 87,
      translation:
          "And [mention] the man of the fish, when he went off in anger and thought that We would not decree [anything] upon him. And he called out within the darknesses, \"There is no deity except You; exalted are You. Indeed, I have been of the wrongdoers.\"",
      surahNameAr: "الأنبياء",
      surahNameEn: "Al-Anbya",
    ),
    PredefinedVerse(
      surahNumber: 21,
      ayahNumber: 107,
      translation:
          "And We have not sent you, [O Muhammad], except as a mercy to the worlds.",
      surahNameAr: "الأنبياء",
      surahNameEn: "Al-Anbya",
    ),
    PredefinedVerse(
      surahNumber: 50,
      ayahNumber: 16,
      translation: "And We have already created man and know what his soul whispers to him, and We are closer to him than [his] jugular vein",
      surahNameAr: "ق",
      surahNameEn: "Qaf",
    ),
    PredefinedVerse(
      surahNumber: 55,
      ayahNumber: 60,
      translation: "Is the reward for good [anything] but good?",
      surahNameAr: "الرحمن",
      surahNameEn: "Ar-Rahman",
    ),
    PredefinedVerse(
      surahNumber: 57,
      ayahNumber: 4,
      translation: "It is He who created the heavens and earth in six days and then established Himself above the Throne. He knows what penetrates into the earth and what emerges from it and what descends from the heaven and what ascends therein; and He is with you wherever you are. And Allah, of what you do, is Seeing.",
      surahNameAr: "الحديد",
      surahNameEn: "Al-Hadid",
    ),
    PredefinedVerse(
      surahNumber: 25,
      ayahNumber: 63,
      translation:
          "And the servants of the Most Merciful are those who walk upon the earth easily, and when the ignorant address them [harshly], they say [words of] peace,",
      surahNameAr: "الفرقان",
      surahNameEn: "Al-Furqan",
    ),
    PredefinedVerse(
      surahNumber: 30,
      ayahNumber: 21,
      translation:
          "And of His signs is that He created for you from yourselves mates that you may find tranquillity in them; and He placed between you affection and mercy. Indeed in that are signs for a people who give thought.",
      surahNameAr: "الروم",
      surahNameEn: "Ar-Rum",
    ),
    PredefinedVerse(
      surahNumber: 33,
      ayahNumber: 56,
      translation:
          "Indeed, Allah confers blessing upon the Prophet, and His angels [ask Him to do so]. O you who have believed, ask [Allah to confer] blessing upon him and ask [Allah to grant him] peace.",
      surahNameAr: "الأحزاب",
      surahNameEn: "Al-Ahzab",
    ),
    PredefinedVerse(
      surahNumber: 49,
      ayahNumber: 10,
      translation:
          "The believers are but brothers, so make settlement between your brothers. And fear Allah that you may receive mercy.",
      surahNameAr: "الحجرات",
      surahNameEn: "Al-Hujurat",
    ),
    PredefinedVerse(
      surahNumber: 49,
      ayahNumber: 12,
      translation:
          "O you who have believed, avoid much [negative] assumption. Indeed, some assumption is sin. And do not spy or backbite each other. Would one of you like to eat the flesh of his brother when dead? You would detest it. And fear Allah; indeed, Allah is Accepting of repentance and Merciful.",
      surahNameAr: "الحجرات",
      surahNameEn: "Al-Hujurat",
    ),
    PredefinedVerse(
      surahNumber: 29,
      ayahNumber: 69,
      translation:
          "And those who strive for Us - We will surely guide them to Our ways. And indeed, Allah is with the doers of good.",
      surahNameAr: "العنكبوت",
      surahNameEn: "Al-'Ankabut",
    ),
    PredefinedVerse(
      surahNumber: 8,
      ayahNumber: 30,
      translation:
          "And [remember, O Muhammad], when those who disbelieved plotted against you to restrain you or kill you or evict you [from Makkah]. But they plan, and Allah plans. And Allah is the best of planners.",
      surahNameAr: "الأنفال",
      surahNameEn: "Al-Anfal",
    ),
    PredefinedVerse(
      surahNumber: 112,
      ayahNumber: 1,
      translation: "Say, \"He is Allah, [who is] One,",
      surahNameAr: "الإخلاص",
      surahNameEn: "Al-Ikhlas",
    ),
    PredefinedVerse(
      surahNumber: 25,
      ayahNumber: 65,
      translation:
          "And those who say, \"Our Lord, avert from us the punishment of Hell. Indeed, its punishment is ever adhering;",
      surahNameAr: "الفرقان",
      surahNameEn: "Al-Furqan",
    ),
    PredefinedVerse(
      surahNumber: 4,
      ayahNumber: 86,
      translation:
          "And when you are greeted with a greeting, greet [in return] with one better than it or [at least] return it [in a like manner]. Indeed, Allah is ever, over all things, an Accountant.",
      surahNameAr: "النساء",
      surahNameEn: "An-Nisa",
    ),
    PredefinedVerse(
      surahNumber: 17,
      ayahNumber: 23,
      translation:
          "And your Lord has decreed that you not worship except Him, and to parents, good treatment. Whether one or both of them reach old age [while] with you, say not to them [so much as], \"uff,\" and do not repel them but speak to them a noble word.",
      surahNameAr: "الإسراء",
      surahNameEn: "Al-Isra",
    ),
    PredefinedVerse(
      surahNumber: 67,
      ayahNumber: 19,
      translation:
          "Do they not see the birds above them with wings outspread and [sometimes] folded in? None holds them [aloft] except the Most Merciful. Indeed He is, of all things, Seeing.",
      surahNameAr: "الملك",
      surahNameEn: "Al-Mulk",
    ),
  ];
}
