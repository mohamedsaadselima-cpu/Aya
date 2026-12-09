/// How the end-of-ayah mark is painted.
///
/// The mark is U+06DD (۝), a concatenation mark: the font draws its ornament
/// around the digits that follow it. The adhkar data stores the mark with no
/// digits after it, so the face paints an empty circle. The stored text is
/// never edited here, and no letter of it changes: the mark is substituted at
/// the moment it is painted, so the Quran text on disk stays exactly as it is.
enum AyahMarkDisplay {
  /// Replace the mark with a plain divider ornament.
  separator,

  /// Draw the ayah number inside the mark. Needs the number for every mark in
  /// the string; when none is supplied this falls back to [separator].
  numbered,
}

/// Which of the two Mo chose. Switching this line is the whole change; nothing
/// else in the app has to know.
const AyahMarkDisplay kAyahMarkDisplay = AyahMarkDisplay.numbered;

/// U+06DE, the rub el hizb ornament. It is present in the King Fahd face, in
/// Amiri and in Noto Naskh, so it cannot fall back to a missing-glyph box.
const String kAyahMarkSeparator = '\u06DE';

const String _ayahMark = '\u06DD';
const String _arabicDigits = '٠١٢٣٤٥٦٧٨٩';

/// Paints [text] with its end-of-ayah marks resolved. [numbers] holds the ayah
/// number for each mark, in order; a null entry, or a mark past the end of the
/// list, gets the plain divider instead of a number that would be a guess.
String displayAyahMarks(String text, {List<int?>? numbers}) {
  if (!text.contains(_ayahMark)) return text;
  switch (kAyahMarkDisplay) {
    case AyahMarkDisplay.separator:
      return text.replaceAll(_ayahMark, kAyahMarkSeparator);
    case AyahMarkDisplay.numbered:
      if (numbers == null || numbers.isEmpty) {
        return text.replaceAll(_ayahMark, kAyahMarkSeparator);
      }
      var seen = 0;
      return text.replaceAllMapped(_ayahMark, (_) {
        final int? n = seen < numbers.length ? numbers[seen] : null;
        seen++;
        if (n == null || n <= 0) return kAyahMarkSeparator;
        // The mark stays in front of its digits: that is the form the face
        // draws the ornament around.
        return '$_ayahMark${_toArabicDigits(n)}';
      });
  }
}

String _toArabicDigits(int n) {
  final s = n.toString();
  final b = StringBuffer();
  for (final ch in s.split('')) {
    final d = int.tryParse(ch);
    b.write(d == null ? ch : _arabicDigits[d]);
  }
  return b.toString();
}
