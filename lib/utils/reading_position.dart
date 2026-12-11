import 'package:flutter/material.dart';

/// Where the reader's eye is in the surah, worked out from the ayahs' own
/// layout rather than from which chunk happens to be mostly on screen.
///
/// The reader draws several ayahs as one paragraph, so the page and juz cannot
/// come from a chunk: a chunk is five ayahs and can straddle a paper page, and
/// a threshold on the chunk lags the ayah in view by up to five. The offsets of
/// each ayah inside its chunk are measured with the same style and width the
/// reader paints with, so the ayah under the reading line is the ayah whose
/// page and juz belong in the header.
class ChunkLayout {
  /// Plain text of the whole chunk, as it is painted.
  final String text;

  /// Character offset where each ayah starts inside [text].
  final List<int> ayahStarts;

  const ChunkLayout({required this.text, required this.ayahStarts});
}

/// Builds the plain text of a chunk and where each ayah begins in it.
///
/// [ayahTexts] must be the exact strings the reader paints, in order, including
/// the end-of-ayah marker run.
ChunkLayout buildChunkLayout(List<String> ayahTexts) {
  final StringBuffer buffer = StringBuffer();
  final List<int> starts = <int>[];
  for (final String t in ayahTexts) {
    starts.add(buffer.length);
    buffer.write(t);
  }
  return ChunkLayout(text: buffer.toString(), ayahStarts: starts);
}

/// The top of each ayah's first line inside the chunk, in layout order.
///
/// Uses the same style, direction, alignment and width the reader paints with,
/// so the offsets match the painted text line for line.
List<double> measureAyahTops({
  required ChunkLayout layout,
  required TextStyle style,
  required double width,
  required TextDirection textDirection,
  required TextAlign textAlign,
}) {
  final TextPainter painter = TextPainter(
    text: TextSpan(text: layout.text, style: style),
    textDirection: textDirection,
    textAlign: textAlign,
  )..layout(maxWidth: width);
  final List<double> tops = <double>[];
  for (final int start in layout.ayahStarts) {
    final Offset caret =
        painter.getOffsetForCaret(TextPosition(offset: start), Rect.zero);
    tops.add(caret.dy);
  }
  painter.dispose();
  return tops;
}

/// Which ayah of the chunk sits at [localY] (distance from the chunk's top).
///
/// Returns the index into the chunk's ayah list, or null when the chunk has no
/// ayahs. [tops] comes from [measureAyahTops]; a y above the first ayah belongs
/// to the first ayah, so the answer is never empty for a chunk with content.
int? ayahIndexAtY({required List<double> tops, required double localY}) {
  if (tops.isEmpty) return null;
  int index = 0;
  for (int i = 0; i < tops.length; i++) {
    if (tops[i] <= localY + 0.5) {
      index = i;
    } else {
      break;
    }
  }
  return index;
}
