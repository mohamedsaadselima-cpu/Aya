import '../services/translation_service.dart';
import 'text_helpers.dart';

/// References are stored in Latin — "Muslim 591", "Abu Dawud 1522, An-Nasa'i
/// 1303", "Surah Al-Baqarah 2:255" — because they are data shared by both
/// languages. This is the one place that turns one into what the reader sees:
/// Arabic script and Arabic-Indic digits when the interface is Arabic, and the
/// stored string untouched when it is not.
///
/// It only rewrites what it knows: a name in [_names], the digits, and the
/// separators that Arabic sets differently. Anything else passes through, so an
/// unknown reference is shown as stored rather than mangled.
String localizeReference(String raw) {
  if (raw.isEmpty || !TranslationService.isArabic) return raw;

  var out = _full[raw] ?? raw;

  for (final entry in _ordered) {
    out = out.replaceAll(
      RegExp(RegExp.escape(entry.key), caseSensitive: false),
      entry.value,
    );
  }

  // A count in front of a reference: "1x" reads as "١×".
  out = out.replaceAllMapped(
    RegExp(r'(\d+)\s*x\b'),
    (m) => '${toArabicDigits(m[1]!)}×',
  );

  out = out.replaceAllMapped(RegExp(r'[0-9]+'), (m) => toArabicDigits(m[0]!));
  out = out
      .replaceAll(';', '؛')
      .replaceAll(',', '،')
      .replaceAll(' - ', ' — ');

  return out;
}

/// Longest first, so "Al-Bukhari" is replaced before "Bukhari" can match
/// inside it.
final List<MapEntry<String, String>> _ordered =
    _names.entries.toList()
      ..sort((a, b) => b.key.length.compareTo(a.key.length));

const Map<String, String> _names = {
  // collections
  'Riyad as-Salihin': 'رياض الصالحين',
  'Riyad us-Salihin': 'رياض الصالحين',
  'Sunan Abi Dawud': 'سنن أبي داود',
  'Sunan Ibn Majah': 'سنن ابن ماجه',
  'Sunan an-Nasa\'i': 'سنن النسائي',
  'Jami at-Tirmidhi': 'جامع الترمذي',
  'Muwatta Malik': 'موطأ مالك',
  'Musnad Ahmad': 'مسند أحمد',
  'Sahih al-Bukhari': 'صحيح البخاري',
  'Sahih Muslim': 'صحيح مسلم',
  'Al-Bukhari': 'البخاري',
  'AlBukhari': 'البخاري',
  'Bukhari': 'البخاري',
  'Muslim': 'مسلم',
  'Abu Dawud': 'أبو داود',
  'Abi Dawud': 'أبي داود',
  'Al-Tirmidhi': 'الترمذي',
  'At-Tirmidhi': 'الترمذي',
  'Tirmidhi': 'الترمذي',
  'Al-Nasa\'i': 'النسائي',
  'An-Nasa\'i': 'النسائي',
  'Nasa\'i': 'النسائي',
  'Ibn Majah': 'ابن ماجه',
  'Ad-Darimi': 'الدارمي',
  'Ahmad': 'أحمد',
  'Malik': 'مالك',
  'Musnad': 'مسند',
  'Sunan': 'سنن',
  'Sahih': 'صحيح',
  'Hasan': 'حسن',
  'Da\'if': 'ضعيف',
  'Darussalam': 'دار السلام',
  'Al-Albani': 'الألباني',
  'Albani': 'الألباني',
  // Qur'an
  'Surah': 'سورة',
  'Surat': 'سورة',
  'Ayah': 'آية',
  'Ayahs': 'آيات',
  'Al-Baqarah': 'البقرة',
  'Al-Fatihah': 'الفاتحة',
  'Al-Fatiha': 'الفاتحة',
  'An-Nisa': 'النساء',
  'Al-Kahf': 'الكهف',
  'Yasin': 'يس',
  'Ar-Rahman': 'الرحمن',
  'Al-Mulk': 'الملك',
  'Al-Ikhlas': 'الإخلاص',
  'Al-Falaq': 'الفلق',
  'An-Nas': 'الناس',
  'Al-Kursi': 'الكرسي',
  'Sahihah': 'الصحيحة',
  'Amal al-Yawm': 'عمل اليوم والليلة',
  'Al-Hakim': 'الحاكم',
  'Ibn Hibban': 'ابن حبان',
  "Shu'ayb al-Arna'ut": 'شعيب الأرناؤوط',
  // surahs cited by reference lines
  'Al-Kawthar': 'الكوثر',
  'Az-Zukhruf': 'الزخرف',
  "Al-A'raf": 'الأعراف',
  'Aal-Imran': 'آل عمران',
  'Al-Anbiya': 'الأنبياء',
  'Al-Isra': 'الإسراء',
  'Al-Hashr': 'الحشر',
  'Ibrahim': 'إبراهيم',
  'Nuh': 'نوح',
};

/// Whole reference strings whose stored text carries an English gloss after
/// the citation. Keyed by the stored string, mapped to the same citation with
/// the gloss in Arabic, so the Arabic interface never shows English here.
const Map<String, String> _full = {
  "Ibn Majah 925 (Sahih - Darussalam; the chain is disputed) — said after the salam of the Fajr prayer, not as a general morning dhikr":
      "Ibn Majah 925 (صحيح — دار السلام؛ وفي إسناده خلاف) — تُقال بعد سلام صلاة الفجر، لا كذكر عام في الصباح",
  "Abu Dawud & Al-Tirmidhi - Recited 3 times morning & evening suffices everything.":
      "Abu Dawud & Al-Tirmidhi — من قالها ثلاثًا صباحًا ومساءً كفته من كل شيء.",
  "Al-Bukhari 6306 - Entry to Paradise if recited and dying on the same day.":
      "Al-Bukhari 6306 — من قالها ومات من يومه دخل الجنة.",
  "Abu Dawud 5088 - Nothing will harm whoever recites it 3 times.":
      "Abu Dawud 5088 — من قالها ثلاث مرات لم يضره شيء.",
  "Muslim 2691; Al-Bukhari 6405 - Sins are wiped away even if they are like the foam of the sea, a hundred times a day; in the morning and evening: Muslim 2692.":
      "Muslim 2691؛ Al-Bukhari 6405 — تُحط الخطايا ولو كانت مثل زبد البحر، مئة مرة في اليوم؛ صباحًا ومساءً: Muslim 2692.",
  "Abu Dawud 5090 (Hasan in chain - Al-Albani)":
      "Abu Dawud 5090 (حسن الإسناد — Al-Albani)",
  "Ahmad 15363 (Sahih - Al-Albani, Silsilah Sahihah 6/1230) — morning only; the addition 'and when evening comes' is shadhdh":
      "Ahmad 15363 (صحيح — Al-Albani، السلسلة الصحيحة ٦/١٢٣٠) — في الصباح فقط؛ وزيادة «وإذا أمسى» شاذة",
  "Muslim 2702 (Sahih) — a hundred times a day":
      "Muslim 2702 (صحيح) — مئة مرة في اليوم",
  "Al-Bukhari 3293; Muslim 2691 (Sahih) — recite 100x daily":
      "Al-Bukhari 3293؛ Muslim 2691 (صحيح) — مئة مرة في اليوم",
  "Al-Bukhari 3293; Muslim 2691 (Sahih) — a hundred times daily":
      "Al-Bukhari 3293؛ Muslim 2691 (صحيح) — مئة مرة في اليوم",
  "Al-Tirmidhi 3/187 - Protected from poisonous bites and general evil at night.":
      "Al-Tirmidhi 3/187 — عصمة من لدغ الهوام والشرور بالليل.",
  "An-Nasa'i - Recited after every obligatory prayer.":
      "An-Nasa'i — تُقال بعد كل صلاة مفروضة.",
  "Abu Dawud & Al-Tirmidhi - Recited after every obligatory prayer.":
      "Abu Dawud & Al-Tirmidhi — تُقال بعد كل صلاة مفروضة.",
  "Al-Bukhari 5736 (Sahih) — the Companion recited it as ruqyah and the Prophet approved it":
      "Al-Bukhari 5736 (صحيح) — رقى بها الصحابي فأقرّه النبي ﷺ",
  "Muslim 2186 (Sahih) — the ruqyah Jibril recited over the Prophet":
      "Muslim 2186 (صحيح) — رقية جبريل عليه السلام للنبي ﷺ",
  "Al-Bukhari 3371 (Sahih) — the Prophet used it to seek refuge for Hasan and Husayn":
      "Al-Bukhari 3371 (صحيح) — استعاذ بها النبي ﷺ للحسن والحسين",
  "Muslim 2192 (Sahih) — he blew over himself with the Mu'awwidhat and wiped with his hand":
      "Muslim 2192 (صحيح) — نفث على نفسه بالمعوذات ومسح بيده",
  "Muslim 2708 (Sahih) — whoever says it on landing anywhere, nothing harms him until he leaves":
      "Muslim 2708 (صحيح) — من قالها عند نزوله منزلًا لم يضره شيء حتى يرتحل",
  "Al-Bukhari 5745 (Sahih) — the ruqyah the Prophet said to the sick":
      "Al-Bukhari 5745 (صحيح) — الرقية التي كان النبي ﷺ يقولها للمريض",
  "Abu Dawud 1516 (Sahih - Al-Albani) — a hundred times in one sitting":
      "Abu Dawud 1516 (صحيح — Al-Albani) — مئة مرة في المجلس الواحد",
  "Al-Bukhari 5675 (Sahih) — what the Prophet said when visiting a patient":
      "Al-Bukhari 5675 (صحيح) — ما كان النبي ﷺ يقوله عند عيادة المريض",
  "Al-Bukhari 5648 (Sahih) — fever and illness wipe out sins as a tree sheds its leaves":
      "Al-Bukhari 5648 (صحيح) — الحمى والمرض يحطّان الخطايا كما تحطّ الشجرة ورقها",
  "Al-Bukhari 198 (Sahih) — the Prophet asked to be nursed in Aishah's house in his final illness":
      "Al-Bukhari 198 (صحيح) — استأذن النبي ﷺ أن يُمرَّض في بيت عائشة في مرضه الأخير",
  "Al-Bukhari 4440 (Sahih) — what the Prophet said leaning on Aishah in his final illness":
      "Al-Bukhari 4440 (صحيح) — ما قاله النبي ﷺ متكئًا على عائشة في مرضه الأخير",
  "Muslim 963 (the Prophet's dua in the funeral prayer)":
      "Muslim 963 (دعاء النبي ﷺ في صلاة الجنازة)",
  "Muslim 963, in the feminine form taught in the funeral prayer":
      "Muslim 963، بلفظ المؤنث كما في صلاة الجنازة",
  "The hadith of 'Ubada ibn as-Samit: whoever seeks forgiveness for the believing men and women has a good deed written for him for each one of them (at-Tabarani; hasan per al-Albani)":
      "حديث عبادة بن الصامت: من استغفر للمؤمنين والمؤمنات كتب الله له حسنة بكل واحد منهم (الطبراني؛ حسن عند Al-Albani)",
  "Muslim 974 (the Prophet's words at Baqi' as reported by Aisha)":
      "Muslim 974 (قول النبي ﷺ في البقيع كما روت عائشة)",
};
