/// Helpers for the grade labels the hadith library shows.
///
/// The upstream data spells the same grade several ways ("Da'if", "Da’if",
/// "Daif", "Da if") and carries the literal string "None" wherever the source
/// recorded no grade at all. Both are normalised here, in one place, so the
/// badge never prints "None" and every weak grade reads as weak.

/// True when the string is a placeholder for "no grade recorded".
bool isNoGrade(String? raw) {
  if (raw == null) return true;
  final t = raw.trim().toLowerCase();
  return t.isEmpty || t == 'none' || t == 'null' || t == '-' || t == 'n/a';
}

/// The grade with apostrophes, spaces and punctuation stripped, so the same
/// grade matches however it was typed: "Da’if" and "Da if" both give "daif".
/// Arabic letters are kept as they are; Arabic diacritics are removed.
String normaliseGrade(String? raw) {
  if (raw == null) return '';
  var s = raw.toLowerCase();
  // Arabic diacritics and tatweel.
  s = s.replaceAll(RegExp(r'[\u064B-\u0652\u0670\u0640]'), '');
  // Everything that is not a Latin or Arabic letter goes: spaces, dashes,
  // curly and straight apostrophes, brackets, digits.
  s = s.replaceAll(RegExp(r'[^a-z\u0621-\u064A]'), '');
  return s;
}

/// The grade family a badge colour is chosen by.
enum GradeFamily { sahih, hasan, daif, unknown }

GradeFamily gradeFamily(String? raw) {
  final n = normaliseGrade(raw);
  if (n.isEmpty) return GradeFamily.unknown;
  // Weak first: a weak grade can also carry the word "hasan" ("Hasan li
  // gharihi" is acceptable, but "Da'if" is not, and the data never mixes the
  // two in one label).
  if (n.contains('daif') ||
      n.contains('daef') ||
      n.contains('maudu') ||
      n.contains('mawdu') ||
      n.contains('munkar') ||
      n.contains('matruk') ||
      n.contains('shadh') ||
      n.contains('ضعيف') ||
      n.contains('موضوع') ||
      n.contains('منكر') ||
      n.contains('متروك') ||
      n.contains('شاذ')) {
    return GradeFamily.daif;
  }
  if (n.contains('sahih') || n.contains('صحيح')) return GradeFamily.sahih;
  if (n.contains('hasan') || n.contains('حسن') || n.contains('مقبول')) {
    return GradeFamily.hasan;
  }
  return GradeFamily.unknown;
}
