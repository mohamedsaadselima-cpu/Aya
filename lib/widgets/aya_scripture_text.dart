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
    final resolved = displayAyahMarks(text, numbers: numbers);
    if (!resolved.contains(_mark) && !resolved.contains(kAyahMarkSeparator)) {
      return Text(
        resolved,
        textDirection: TextDirection.rtl,
        textAlign: textAlign,
        style: oneFace ? sizedBody : Aya.scripture(text, sizedBody),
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

bool _isArabicDigit(String ch) {
  final unit = ch.codeUnitAt(0);
  return unit >= 0x0660 && unit <= 0x0669;
}
