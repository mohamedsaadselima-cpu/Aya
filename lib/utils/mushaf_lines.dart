import 'dart:math' as math;

import 'package:flutter/material.dart';

/// One slice of the mushaf text, tagged with the ayah it belongs to.
///
/// The reader paints each ayah in its own style (ink, gold when it is the one
/// being recited, transparent under the hifz blur) and hangs a tap recogniser
/// on it, so the line builder carries the ayah index instead of a style: the
/// same built lines can be painted with whatever style is current.
class MushafPiece {
  const MushafPiece(this.text, this.ayah, {this.isMark = false, this.start = 0});

  final String text;
  final int ayah;

  /// Where this piece's first character sits in the chunk's plain text, so the
  /// reader can paint it with the style that character already has (the ayah's
  /// ink, its tajweed colour, or the hifz blur) without the line builder
  /// having to know anything about styles.
  final int start;

  /// The end-of-ayah rosette with its digits. It is never stretched, and it
  /// keeps the thin spaces the face needs on both of its sides.
  final bool isMark;

  MushafPiece withText(String next) =>
      MushafPiece(next, ayah, isMark: isMark, start: start);
}

/// One painted line: its pieces in reading order and the width they measure.
class MushafLine {
  const MushafLine({
    required this.pieces,
    required this.width,
    required this.firstAyah,
    required this.stretched,
  });

  final List<MushafPiece> pieces;
  final double width;

  /// Index (inside the chunk) of the ayah the line starts with.
  final int firstAyah;

  /// Whether tatweels were added to reach the column width.
  final bool stretched;
}

/// The lines of one chunk, plus where each ayah's first line sits.
class MushafChunkLines {
  const MushafChunkLines({
    required this.lines,
    required this.ayahTops,
    required this.lineHeight,
  });

  final List<MushafLine> lines;

  /// Top of each ayah's first line, measured from the top of the text block.
  final List<double> ayahTops;

  final double lineHeight;
}

/// Letters that do not join the letter that follows them, so no tatweel may be
/// inserted after them.
const String _noJoinForward = 'اأإآٱدذرزوؤةىء';

bool _isArabicLetter(String ch) {
  final int c = ch.codeUnitAt(0);
  return c >= 0x0621 && c <= 0x064A && c != 0x0640;
}

bool _joinsForward(String ch) => _isArabicLetter(ch) && !_noJoinForward.contains(ch);

/// Measures lines the way the reader paints them: one paragraph per line, the
/// same styles, no wrapping.
class _Measurer {
  _Measurer({required this.body, required this.mark});

  final TextStyle body;
  final TextStyle mark;
  double? _kashida;

  TextSpan span(List<MushafPiece> pieces) => TextSpan(
    children: <InlineSpan>[
      for (final MushafPiece p in pieces)
        TextSpan(text: p.text, style: p.isMark ? mark : body),
    ],
  );

  double width(List<MushafPiece> pieces) {
    final TextPainter painter = TextPainter(
      text: span(pieces),
      textDirection: TextDirection.rtl,
      maxLines: 1,
      textWidthBasis: TextWidthBasis.longestLine,
    )..layout();
    final double w = painter.width;
    painter.dispose();
    return w;
  }

  /// How much one medial tatweel adds, in this face at this size. Measured
  /// rather than assumed: the QPC face is not monospaced and the stroke it
  /// draws between two joined letters has its own advance.
  double get kashidaAdvance {
    final double? cached = _kashida;
    if (cached != null) return cached;
    final double plain = width(const <MushafPiece>[MushafPiece('بب', 0)]);
    final double stretched = width(const <MushafPiece>[MushafPiece('بـب', 0)]);
    double step = stretched - plain;
    if (!step.isFinite || step < 0.5) {
      step = (body.fontSize ?? 22) * 0.22;
    }
    _kashida = step;
    return step;
  }
}

/// Where a tatweel may go inside one piece: in front of a letter whose
/// predecessor still joins it.
///
/// The site is the position immediately before that letter, which is after the
/// predecessor's own vowel marks: the marks stay over their letter and the
/// stroke runs between the two letters, the way a printed kashida is set. A
/// letter that does not join forward (ا د ذ ر ز و and their sisters) can never
/// carry one, and the rosette's digits are never part of a word.
List<int> _kashidaSites(String text) {
  final List<int> sites = <int>[];
  int previousLetter = -1;
  for (int i = 0; i < text.length; i++) {
    if (!_isArabicLetter(text[i])) continue;
    if (previousLetter >= 0 && _joinsForward(text[previousLetter])) {
      sites.add(i);
    }
    previousLetter = i;
  }
  return sites;
}

/// Splits the chunk into units that may never be broken, each ending where a
/// line break is allowed: after a space, or after the ayah rosette.
List<List<MushafPiece>> _atoms(List<MushafPiece> pieces) {
  final List<List<MushafPiece>> atoms = <List<MushafPiece>>[];
  List<MushafPiece> current = <MushafPiece>[];

  void flush() {
    if (current.isNotEmpty) {
      atoms.add(current);
      current = <MushafPiece>[];
    }
  }

  bool previousWasMark = false;
  for (final MushafPiece piece in pieces) {
    if (previousWasMark && !piece.isMark) flush();
    if (piece.isMark) {
      current.add(piece);
      previousWasMark = true;
      continue;
    }
    previousWasMark = false;
    final String s = piece.text;
    int start = 0;
    for (int i = 0; i < s.length; i++) {
      if (s[i] == ' ') {
        current.add(
          MushafPiece(
            s.substring(start, i + 1),
            piece.ayah,
            start: piece.start + start,
          ),
        );
        flush();
        start = i + 1;
      }
    }
    if (start < s.length) {
      current.add(
        MushafPiece(s.substring(start), piece.ayah, start: piece.start + start),
      );
    }
  }
  flush();
  return atoms;
}

/// Groups the atoms into words. The rosette, and the no-break space in front of
/// it, belong to the word they follow: a line never starts with a lone rosette.
List<List<MushafPiece>> _tokens(List<MushafPiece> pieces) {
  final List<List<MushafPiece>> tokens = <List<MushafPiece>>[];
  for (final List<MushafPiece> atom in _atoms(pieces)) {
    final String head = atom.first.text;
    final bool glue =
        tokens.isNotEmpty &&
        (head.startsWith('\u00A0') || head.startsWith(' ') || head.trim().isEmpty);
    if (glue) {
      tokens.last.addAll(atom);
    } else {
      tokens.add(List<MushafPiece>.of(atom));
    }
  }
  return tokens;
}

/// Drops the space a line no longer needs at its end, so the measured width is
/// the width of the ink.
List<MushafPiece> _trimEnd(List<MushafPiece> line) {
  final List<MushafPiece> out = List<MushafPiece>.of(line);
  while (out.isNotEmpty) {
    final MushafPiece last = out.last;
    if (last.isMark) break;
    if (!last.text.endsWith(' ')) break;
    final String trimmed = last.text.substring(0, last.text.length - 1);
    if (trimmed.isEmpty) {
      out.removeLast();
    } else {
      out[out.length - 1] = last.withText(trimmed);
    }
  }
  return out;
}

/// Puts tatweels inside the words of one line until it measures [target].
///
/// The stretch is shared out word by word, one stroke at a time, so no single
/// word carries the whole deficit, and inside a word it walks its sites in
/// reading order. The rosette is skipped: its thin spaces and its digits are
/// never part of the stretch.
List<MushafPiece> _stretch(
  List<MushafPiece> line,
  double target,
  _Measurer measurer, {
  int maxPerWord = 4,
}) {
  final List<int> words = <int>[];
  final Map<int, List<int>> sites = <int, List<int>>{};
  for (int i = 0; i < line.length; i++) {
    if (line[i].isMark) continue;
    final List<int> found = _kashidaSites(line[i].text);
    if (found.isEmpty) continue;
    words.add(i);
    sites[i] = found;
  }
  if (words.isEmpty) return line;

  List<MushafPiece> buildWith(int count) {
    final Map<int, int> perWord = <int, int>{};
    for (int i = 0; i < words.length; i++) {
      final int share =
          count ~/ words.length + (i < count % words.length ? 1 : 0);
      perWord[words[i]] = share > maxPerWord ? maxPerWord : share;
    }
    final List<MushafPiece> out = List<MushafPiece>.of(line);
    for (final int index in perWord.keys) {
      final int share = perWord[index]!;
      if (share <= 0) continue;
      final String text = out[index].text;
      final List<int> local = sites[index]!;
      final List<int> chosen = <int>[];
      for (int round = 0; round < share; round++) {
        chosen.add(local[round % local.length]);
      }
      chosen.sort();
      final StringBuffer buffer = StringBuffer();
      int at = 0;
      for (final int site in chosen) {
        buffer.write(text.substring(at, site));
        buffer.write('\u0640');
        at = site;
      }
      buffer.write(text.substring(at));
      out[index] = out[index].withText(buffer.toString());
    }
    return out;
  }

  final double natural = measurer.width(line);
  double bestWidth = natural;
  double bestError = target - natural;
  List<MushafPiece> best = line;

  final int limit = words.length * maxPerWord;
  for (int count = 1; count <= limit; count++) {
    final List<MushafPiece> candidate = buildWith(count);
    final double measured = measurer.width(candidate);
    final double error = target - measured;
    // Nothing may run past the column by more than a hair: the line is painted
    // unwrapped, so an overshoot would cross the margin instead of folding.
    if (measured <= target + 1.5 && error.abs() < bestError.abs() - 0.05) {
      best = candidate;
      bestWidth = measured;
      bestError = error;
    }
    if (measured >= target - 0.3) break;
  }
  if (bestWidth <= natural + 0.05) return line;
  return best;
}

/// Lays a chunk out as explicit lines of equal width, the way a printed mushaf
/// is set: the words are fitted to the column and the last line of the block
/// keeps its natural length.
///
/// [justifyLast] is false for the closing chunk of a surah, where the final
/// line is the end of the passage. Interior chunks justify every line so the
/// column stays even where one chunk hands over to the next.
MushafChunkLines buildMushafLines({
  required List<MushafPiece> pieces,
  required TextStyle body,
  required TextStyle mark,
  required double width,
  required bool justifyLast,
  StrutStyle? strut,
  int maxPerWord = 4,
}) {
  final _Measurer measurer = _Measurer(body: body, mark: mark);
  final List<List<MushafPiece>> tokens = _tokens(pieces);

  List<MushafPiece> flatten(List<List<MushafPiece>> row) {
    final List<MushafPiece> out = <MushafPiece>[];
    for (final List<MushafPiece> token in row) {
      out.addAll(token);
    }
    return _trimEnd(out);
  }

  // Greedy fill against a column width. A chunk hands over to the next one at
  // a fixed ayah, so the words that would have filled its last line are on the
  // far side of that handover; filling a little narrower brings one or two of
  // the earlier words down and leaves a last line that can still be set to the
  // full width instead of a stub with half the page blank beside it.
  List<List<List<MushafPiece>>> fill(double column) {
    final List<List<List<MushafPiece>>> rows = <List<List<MushafPiece>>>[];
    List<List<MushafPiece>> row = <List<MushafPiece>>[];
    for (final List<MushafPiece> token in tokens) {
      final List<List<MushafPiece>> candidate = <List<MushafPiece>>[
        ...row,
        token,
      ];
      if (row.isNotEmpty &&
          measurer.width(flatten(candidate)) > column + 0.01) {
        rows.add(row);
        row = <List<MushafPiece>>[token];
      } else {
        row = candidate;
      }
    }
    if (row.isNotEmpty) rows.add(row);
    return rows;
  }

  double lastWidth(List<List<List<MushafPiece>>> rows) =>
      rows.isEmpty ? 0 : measurer.width(flatten(rows.last));

  // How much of a row the stretch cannot close: a row has at most
  // [maxPerWord] strokes per word to give away, and anything past that stays
  // blank. The column that leaves the least behind wins, with the last line
  // breaking ties, so a column is never chosen that closes the last line by
  // stranding three others.
  double overflow(List<List<List<MushafPiece>>> rows) {
    double total = 0;
    for (final List<List<MushafPiece>> row in rows) {
      final double deficit = width - measurer.width(flatten(row));
      if (deficit <= 0.3) continue;
      final double capacity =
          row.length * maxPerWord * measurer.kashidaAdvance;
      if (deficit > capacity) total += deficit - capacity;
    }
    return total;
  }

  List<List<List<MushafPiece>>> rows = fill(width);
  if (justifyLast && rows.length > 1 && lastWidth(rows) < width * 0.58) {
    final int budget = rows.length + 1;
    double bestOverflow = overflow(rows);
    double bestFraction = lastWidth(rows) / width;
    List<List<List<MushafPiece>>> best = rows;
    for (double column = width * 0.975;
        column >= width * 0.6;
        column -= width * 0.025) {
      final List<List<List<MushafPiece>>> retry = fill(column);
      if (retry.length > budget) break;
      final double left = overflow(retry);
      final double fraction = lastWidth(retry) / width;
      final bool better = left < bestOverflow - 0.5 ||
          (left <= bestOverflow + 0.5 && fraction > bestFraction + 0.01);
      if (better) {
        best = retry;
        bestOverflow = left;
        bestFraction = fraction;
      }
      if (left <= 0.5 && fraction >= 0.58) break;
    }
    rows = best;
  }
  if (justifyLast && rows.length > 1 && lastWidth(rows) < width * 0.58) {
    // Still stranded: pull the last word of the line above down, which the
    // stretch above can absorb, until the last line has enough to close.
    int moves = 0;
    while (moves < 4 && rows.length > 1) {
      final List<List<MushafPiece>> previous = rows[rows.length - 2];
      if (previous.length < 3) break;
      final List<MushafPiece> moved = previous.removeLast();
      final List<List<MushafPiece>> trial = <List<MushafPiece>>[
        moved,
        ...rows.last,
      ];
      if (measurer.width(flatten(trial)) > width + 0.01) {
        previous.add(moved);
        break;
      }
      rows[rows.length - 1] = trial;
      moves++;
      if (lastWidth(rows) >= width * 0.58) break;
    }
  }
  final List<List<MushafPiece>> raw = <List<MushafPiece>>[
    for (final List<List<MushafPiece>> row in rows) flatten(row),
  ];

  final double lineHeight = _measureLineHeight(body, mark, strut);
  final List<MushafLine> lines = <MushafLine>[];
  for (int i = 0; i < raw.length; i++) {
    final bool last = i == raw.length - 1;
    List<MushafPiece> line = _trimEnd(raw[i]);
    bool stretched = false;
    if (!(last && !justifyLast) && line.isNotEmpty) {
      final double natural = measurer.width(line);
      // A line that is already the column width, or so short that filling it
      // would need strokes no typewriter would set, is left as it stands.
      if (natural < width - 0.25 && natural > width * 0.55) {
        final List<MushafPiece> filled = _stretch(
          line,
          width,
          measurer,
          maxPerWord: maxPerWord,
        );
        final double filledWidth = measurer.width(filled);
        if (filledWidth > natural + 0.2 && filledWidth <= width + 1.5) {
          line = filled;
          stretched = true;
        }
      }
    }
    lines.add(
      MushafLine(
        pieces: line,
        width: measurer.width(line),
        firstAyah: line.isEmpty ? 0 : line.first.ayah,
        stretched: stretched,
      ),
    );
  }

  final List<double> tops = <double>[];
  int ayahCount = 0;
  for (final MushafPiece p in pieces) {
    if (p.ayah + 1 > ayahCount) ayahCount = p.ayah + 1;
  }
  for (int ayah = 0; ayah < ayahCount; ayah++) {
    int lineIndex = 0;
    for (int i = 0; i < lines.length; i++) {
      if (lines[i].pieces.any((MushafPiece p) => p.ayah == ayah)) {
        lineIndex = i;
        break;
      }
    }
    tops.add(lineIndex * lineHeight);
  }

  return MushafChunkLines(
    lines: lines,
    ayahTops: tops,
    lineHeight: lineHeight,
  );
}

double _measureLineHeight(TextStyle body, TextStyle mark, StrutStyle? strut) {
  final TextPainter painter = TextPainter(
    text: TextSpan(text: 'ب', style: body),
    textDirection: TextDirection.rtl,
    strutStyle: strut,
    maxLines: 1,
  )..layout();
  final double height = painter.height;
  painter.dispose();
  return height;
}

/// The strut every mushaf line is painted with, so a line carrying the taller
/// rosette keeps the same height as its neighbours and the column stays even.
StrutStyle mushafStrut(TextStyle body) => StrutStyle(
  fontFamily: body.fontFamily,
  fontFamilyFallback: body.fontFamilyFallback,
  fontSize: body.fontSize,
  height: body.height,
  forceStrutHeight: true,
);
