import 'package:flutter/material.dart';

import '../theme/aya_design.dart';
import '../utils/ayah_mark_display.dart';

/// Scripture text with its end-of-ayah marks drawn as the printed ornament.
///
/// The mark is U+06DD, Arabic End of Ayah. It is a concatenation mark: the face
/// draws its rosette around the digits that follow it, through a `calt` rule,
/// but only when the mark and its digits are set in the same run of one face.
/// Split them across two spans and the mark draws an empty rosette next to
/// loose digits.
///
/// The King Fahd face is the one that carries that rule, so a mark run is set
/// in it with no fallback and no weight: the face has a single weight, and a
/// bold request is synthesised over the QPC marks, which is what made the
/// marker look smeared. The rest of the body keeps the style it was given,
/// fallback included, so a glyph the mushaf face happens to lack still finds a
/// real face instead of a box.
///
/// [numbers] holds the ayah number for each mark in the text, in order. A null
/// entry gets the plain divider: a gap where nothing is drawn is honest, a
/// number that was guessed is not.
class AyaScriptureText extends StatelessWidget {
  final String text;
  final TextStyle style;
  final List<int?>? numbers;
  final TextAlign? textAlign;

  /// Sets the whole body in the mushaf face, verse or not.
  ///
  /// The adhkar need one hand on the page: a verse and the du'a beside it must
  /// not come from two faces. With this on, the face is the mushaf face for
  /// every character, the optical-size correction below is not applied (both
  /// passages are already in that face), and the mark run is set the same way
  /// it always was.
  final bool mushafFace;

  /// Draws no ayah mark and no divider at all.
  ///
  /// The adhkar are not a mushaf: there is no ayah number to put in an
  /// ornament, and the stored U+06DD in a quoted passage would otherwise paint
  /// a medallion in the middle of a du'a. The mark is dropped at paint time, so
  /// the stored text keeps every character it had.
  final bool ayahMarks;

  /// The face a character is drawn in when the body's face paints it as an
  /// ornament instead of as punctuation.
  ///
  /// The mushaf face draws U+060C, the Arabic comma, as a small medallion,
  /// because in a printed mushaf that is what it is. In a dhikr it reads as a
  /// mark inside the words, so the comma is drawn in this face while the body
  /// stays in the mushaf face. Nothing is hidden: the character and its place
  /// are unchanged, only the glyph comes from another face.
  final String? punctuationFace;

  /// Sets the whole body in this face, verse or not, at the size it is given.
  ///
  /// The adhkar bodies need one hand on the page and a light one: the mushaf
  /// face is drawn for a printed page and reads heavy at body size, so these
  /// cards are set in the scripture face at one size, whatever the passage is.
  final String? face;

  const AyaScriptureText({
    super.key,
    required this.text,
    required this.style,
    this.numbers,
    this.textAlign,
    this.mushafFace = false,
    this.face,
    this.ayahMarks = true,
    this.punctuationFace,
  });

  /// The two faces do not have the same optical size at the same font size.
  /// Measured in this repo with TextPainter at 22: the same words are 118.3
  /// wide on the King Fahd face and 142.0 on the naskh face, so a verse set at
  /// the body size looks a fifth smaller than a du'a set beside it. Scaling the
  /// mushaf face by this ratio makes the two read at one size, which is what
  /// the adhkar cards needed: the same size, weight and line height on every
  /// card whether the dhikr is a verse or not.
  static const double kQuranFaceScale = 1.2;

  @override
  Widget build(BuildContext context) {
    final bool oneFace = mushafFace || face != null;
    final TextStyle sizedBody = face != null
        ? style.copyWith(
            fontFamily: face,
            fontFamilyFallback: Aya.mushafFallback,
            fontWeight: FontWeight.normal,
          )
        : mushafFace
        ? style.copyWith(
            fontFamily: Aya.mushafFamily,
            fontFamilyFallback: Aya.mushafFallback,
            fontWeight: FontWeight.normal,
          )
        : (Aya.isQuranic(text) && (style.fontSize ?? 0) > 0
              ? style.copyWith(fontSize: style.fontSize! * kQuranFaceScale)
              : style);
    // With [ayahMarks] off the ornaments are dropped before anything is
    // resolved, so nothing is drawn where a mark used to be and the stored
    // string keeps every character it had.
    final String shown = ayahMarks ? text : stripAyahMarks(text);
    final resolved = displayAyahMarks(shown, numbers: numbers);
    if (!resolved.contains(_mark) && !resolved.contains(kAyahMarkSeparator)) {
      final TextStyle plainStyle = oneFace ? sizedBody : Aya.scripture(text, sizedBody);
      final List<InlineSpan>? split = punctuationFace == null
          ? null
          : _punctuationSpans(resolved, plainStyle, punctuationFace!);
      if (split != null) {
        return Text.rich(
          TextSpan(children: split),
          textDirection: TextDirection.rtl,
          textAlign: textAlign,
        );
      }
      // Set through a span, not the paragraph's own style, because the
      // platform's bold-text setting is merged into that paragraph style by
      // the framework after this widget hands it over: a body with no span of
      // its own came out bold on a phone with that setting on, while a body
      // with a comma in it (the span path above) stayed as given. Two cards on
      // one screen then drew in two weights. A span keeps the weight this
      // widget was told to use.
      return Text.rich(
        TextSpan(text: resolved, style: plainStyle),
        textDirection: TextDirection.rtl,
        textAlign: textAlign,
      );
    }

    final body = oneFace ? sizedBody : Aya.scripture(text, sizedBody);
    // The rosette follows the face of the text it sits in. Forcing it to the
    // mushaf face while the body is another face splits the line in two, and a
    // reader sees that as a seam in the middle of a verse. No fallback either
    // way: the mark and its digits have to come from one face, or the ornament
    // comes out in pieces.
    final mark = (face != null ? sizedBody : Aya.quran(sizedBody)).copyWith(
      fontFamilyFallback: const <String>[],
      fontWeight: FontWeight.normal,
    );

    final spans = <TextSpan>[];
    var from = 0;
    var i = 0;
    while (i < resolved.length) {
      final ch = resolved[i];
      if (ch == _mark) {
        // The mark and every digit that follows it are one run.
        var end = i + 1;
        while (end < resolved.length && _isArabicDigit(resolved[end])) {
          end++;
        }
        if (i > from) {
          spans.add(TextSpan(text: resolved.substring(from, i), style: body));
        }
        spans.add(TextSpan(text: resolved.substring(i, end), style: mark));
        i = end;
        from = end;
        continue;
      }
      if (ch == kAyahMarkSeparator) {
        if (i > from) {
          spans.add(TextSpan(text: resolved.substring(from, i), style: body));
        }
        spans.add(TextSpan(text: ch, style: mark));
        i++;
        from = i;
        continue;
      }
      i++;
    }
    if (from < resolved.length) {
      spans.add(TextSpan(text: resolved.substring(from), style: body));
    }

    return Text.rich(
      TextSpan(children: spans),
      textDirection: TextDirection.rtl,
      textAlign: textAlign,
    );
  }
}

const String _mark = '\u06DD';

/// Characters the mushaf face paints as ornaments, and which must read as
/// punctuation in a body that is not a mushaf.
const String _ornamentPunctuation = '\u060C';

/// Splits [text] so [_ornamentPunctuation] characters take [punctuationFace]
/// and everything else keeps [body]. Returns null when there is nothing to
/// split, so the caller can keep the cheaper single-span Text.
List<InlineSpan>? _punctuationSpans(
  String text,
  TextStyle body,
  String punctuationFace,
) {
  if (!text.contains(_ornamentPunctuation)) return null;
  final TextStyle punct = body.copyWith(
    fontFamily: punctuationFace,
    fontFamilyFallback: Aya.mushafFallback,
  );
  final List<InlineSpan> spans = <InlineSpan>[];
  final StringBuffer buffer = StringBuffer();
  void flush() {
    if (buffer.isEmpty) return;
    spans.add(TextSpan(text: buffer.toString(), style: body));
    buffer.clear();
  }

  for (final String ch in text.split('')) {
    if (_ornamentPunctuation.contains(ch)) {
      flush();
      spans.add(TextSpan(text: ch, style: punct));
    } else {
      buffer.write(ch);
    }
  }
  flush();
  return spans;
}

/// Removes the end-of-ayah mark and the divider ornament from [text], and
/// closes up the spaces they leave behind, so the words read as they were
/// written and nothing is drawn in the ornament's place.
String stripAyahMarks(String text) {
  if (!text.contains(_mark) && !text.contains(kAyahMarkSeparator)) return text;
  final String withoutMarks = text
      .replaceAll(kAyahMarkGap, '')
      .replaceAll(_mark, '')
      .replaceAll(kAyahMarkSeparator, '');
  return withoutMarks.replaceAll(RegExp(r'[ \t]{2,}'), ' ');
}

bool _isArabicDigit(String ch) {
  final unit = ch.codeUnitAt(0);
  return unit >= 0x0660 && unit <= 0x0669;
}
