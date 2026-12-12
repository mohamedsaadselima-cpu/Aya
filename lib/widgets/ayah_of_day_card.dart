import 'package:flutter/material.dart';

import '../theme/aya_design.dart';

/// The home screen's ayah of the day.
///
/// Extracted from the dashboard so the card can be rendered on its own and its
/// spacing measured. The layout is the dashboard's: eyebrow row with the share
/// control, the verse centred in the mushaf face, the reference beneath it.
class AyahOfDayCard extends StatelessWidget {
  /// The verse, already shaped for display. Empty means the card could not
  /// reach its verse and says so quietly.
  final String arabic;
  final String reference;

  /// Opens the share sheet. The card also shares on a long press, which is
  /// invisible on its own, so the eyebrow row carries the button too.
  final VoidCallback onShare;

  const AyahOfDayCard({
    super.key,
    required this.arabic,
    required this.reference,
    required this.onShare,
  });

  /// The card's own side padding. The verse body takes the same number again as
  /// its own inset, so its glyphs never reach the edge the way a full-width
  /// line did.
  static const double sideInset = 16;

  /// The verse's line box carries most of the space above and below the glyphs,
  /// so the gap under the eyebrow is small: it lands level with the gap before
  /// the reference, which is what makes the card read evenly.
  static const double gapAboveVerse = 4;
  static const double gapBelowVerse = 12;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onLongPress: onShare,
      child: AyaCard(
        padding: const EdgeInsets.fromLTRB(sideInset, 14, sideInset, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: AyaEyebrow(
                    'آية اليوم',
                  ),
                ),
                IconButton(
                  icon: Icon(Icons.share_rounded, size: 17),
                  color: Aya.gold,
                  visualDensity: VisualDensity.compact,
                  padding: EdgeInsets.zero,
                  constraints: BoxConstraints(minWidth: 28, minHeight: 28),
                  tooltip: 'مشاركة كصورة',
                  onPressed: onShare,
                ),
              ],
            ),
            const SizedBox(height: gapAboveVerse),
            // A card that cannot reach its verse says so quietly and keeps the
            // reference, rather than showing an empty panel.
            if (arabic.trim().isEmpty)
              Text(
                'تعذر تحميل الآية',
                textAlign: TextAlign.center,
                style: Aya.caption,
              )
            else
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: sideInset),
                child: LayoutBuilder(
                  builder: (context, constraints) => Text(
                    WaqfLines.layout(
                      arabic,
                      Aya.ayahMushaf,
                      constraints.maxWidth,
                      textScaler: MediaQuery.textScalerOf(context),
                    ),
                    textAlign: TextAlign.center,
                    style: Aya.ayahMushaf,
                  ),
                ),
              ),
            const SizedBox(height: gapBelowVerse),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: Text(
                reference,
                style: Aya.caption,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Breaks a verse at its waqf marks.
///
/// A verse wraps wherever the width runs out, which on Quran text can leave a
/// phrase split in two and its waqf mark stranded at the start of the next
/// line. This lays the verse out so each line ends at a waqf mark where the
/// verse has one, and falls back to the ordinary wrap only for a segment that
/// cannot fit a line by itself.
class WaqfLines {
  WaqfLines._();

  /// The waqf signs that carry a place to break: the small high marks a hafiz
  /// stops at. The rub-el-hizb (U+06DE) is a division sign, not a stop, so it
  /// stays with the word that follows it.
  static const String marks = '\u06d6\u06d7\u06d8\u06d9\u06da\u06db';

  /// Splits at the space that follows a stop mark, keeping each mark at the end
  /// of its own segment. A verse with no mark comes back as one segment.
  static List<String> segments(String text) {
    final out = <String>[];
    final buffer = StringBuffer();
    for (var i = 0; i < text.length; i++) {
      final ch = text[i];
      buffer.write(ch);
      if (marks.contains(ch)) {
        // Take the space that follows the mark with the break, so the segments
        // join back into the same words with only the space replaced.
        if (i + 1 < text.length && text[i + 1] == ' ') {
          i++;
        }
        out.add(buffer.toString());
        buffer.clear();
      }
    }
    if (buffer.isNotEmpty) out.add(buffer.toString());
    return out.isEmpty ? <String>[text] : out;
  }

  /// Packs the segments into lines that fit [width], and returns the verse with
  /// a line break where a line ends. The glyphs are unchanged: only the space
  /// between two segments becomes a break.
  static String layout(
    String text,
    TextStyle style,
    double width, {
    TextScaler textScaler = TextScaler.noScaling,
  }) {
    if (width <= 0) return text;
    final parts = segments(text);
    if (parts.length == 1) return text;

    double measure(String s) {
      final painter = TextPainter(
        text: TextSpan(text: s, style: style),
        textDirection: TextDirection.rtl,
        textScaler: textScaler,
      )..layout();
      final w = painter.width;
      painter.dispose();
      return w;
    }

    final lines = <String>[];
    var current = '';
    for (final part in parts) {
      final candidate = current.isEmpty ? part : '$current $part';
      if (measure(candidate) <= width) {
        current = candidate;
      } else {
        if (current.isNotEmpty) lines.add(current);
        current = part;
      }
    }
    if (current.isNotEmpty) lines.add(current);
    return lines.join('\n');
  }
}
