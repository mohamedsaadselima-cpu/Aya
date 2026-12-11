import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import '../utils/mushaf_lines.dart';

/// One page of the mushaf, painted.
///
/// The reader used to build this column inline, inside a LayoutBuilder buried
/// in the screen, which meant no test could ever pump a page: the reader screen
/// holds timers and a database handle and never settles under the test clock.
/// Here it is a widget with explicit inputs, so a page can be pumped and its
/// cost counted.
///
/// One [Text.rich] per line, and every line is shaped on every paint. That is
/// the shape of the cost: the page is not one paragraph, it is as many
/// paragraphs as it has lines.
class MushafPageBody extends StatelessWidget {
  const MushafPageBody({
    super.key,
    required this.lines,
    required this.stylePerChar,
    required this.recognizers,
    required this.strut,
    required this.textScaler,
  });

  /// The page's lines, already broken and justified by [buildMushafLines].
  final List<MushafLine> lines;

  /// One style per character of the chunk's plain text, for tajweed colours.
  /// Empty means a single plain style.
  final List<TextStyle> stylePerChar;

  /// The ayah tap recognisers, in the order the spans ask for them.
  final List<GestureRecognizer> recognizers;

  final StrutStyle strut;
  final TextScaler textScaler;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        for (final MushafLine line in lines)
          Text.rich(
            TextSpan(
              children: mushafLineSpans(line, stylePerChar, recognizers),
            ),
            textDirection: TextDirection.rtl,
            textAlign: TextAlign.right,
            textScaler: textScaler,
            maxLines: 1,
            softWrap: false,
            overflow: TextOverflow.visible,
            strutStyle: strut,
          ),
      ],
    );
  }
}

/// The spans of one line: consecutive pieces that share a style and a
/// recogniser are merged, so a plain line is one span and a tajweed line is as
/// many as it has colour changes.
List<InlineSpan> mushafLineSpans(
  MushafLine line,
  List<TextStyle> stylePerChar,
  List<GestureRecognizer> recognizers,
) {
  final List<InlineSpan> spans = <InlineSpan>[];
  final StringBuffer buffer = StringBuffer();
  TextStyle? current;
  GestureRecognizer? currentRec;

  void flush() {
    if (buffer.isEmpty) return;
    spans.add(
      TextSpan(
        text: buffer.toString(),
        style: current,
        recognizer: currentRec,
      ),
    );
    buffer.clear();
  }

  TextStyle styleAt(int index) {
    if (stylePerChar.isEmpty) return const TextStyle();
    return stylePerChar[index.clamp(0, stylePerChar.length - 1)];
  }

  for (final MushafPiece piece in line.pieces) {
    final GestureRecognizer? rec =
        piece.ayah < recognizers.length ? recognizers[piece.ayah] : null;
    int at = piece.start;
    for (int i = 0; i < piece.text.length; i++) {
      final String ch = piece.text[i];
      final TextStyle style;
      if (piece.strokes.contains(i)) {
        // A stroke the builder added carries no character of its own, so it
        // takes the colour of the letter it was drawn after.
        style = styleAt(at > piece.start ? at - 1 : piece.start);
      } else {
        style = styleAt(at);
        at++;
      }
      if (!identical(current, style) || !identical(currentRec, rec)) {
        flush();
        current = style;
        currentRec = rec;
      }
      buffer.write(ch);
    }
  }
  flush();
  return spans;
}
