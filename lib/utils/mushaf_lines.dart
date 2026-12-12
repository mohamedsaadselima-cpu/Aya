import 'dart:math' as math;

import 'package:flutter/material.dart';

/// One slice of the mushaf text, tagged with the ayah it belongs to.
///
/// The reader paints each ayah in its own style (ink, gold when it is the one
/// being recited, transparent under the hifz blur) and hangs a tap recogniser
/// on it, so the line builder carries the ayah index instead of a style: the
/// same built lines can be painted with whatever style is current.
class MushafPiece {
  const MushafPiece(
    this.text,
    this.ayah, {
    this.isMark = false,
    this.start = 0,
    this.strokes = const <int>{},
  });

  final String text;
  final int ayah;

  /// Where this piece's first character sits in the chunk's plain text, so the
  /// reader can paint it with the style that character already has (the ayah's
  /// ink, its tajweed colour, or the hifz blur) without the line builder
  /// having to know anything about styles.
  final int start;

  /// Positions inside [text] of the tatweels this builder added. The Uthmani
  /// text carries its own U+0640 in 494 ayat, so the character alone cannot
  /// say which strokes are new, and painting a new one with the style of the
  /// letter before it needs to know.
  final Set<int> strokes;

  /// The end-of-ayah rosette with its digits. It is never stretched, and it
  /// keeps the thin spaces the face needs on both of its sides.
  final bool isMark;

  MushafPiece withText(String next, {Set<int>? strokes}) => MushafPiece(
    next,
    ayah,
    isMark: isMark,
    start: start,
    strokes: strokes ?? this.strokes,
  );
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
/// Test hooks, not used by the app: how many times a page has been built, and
/// how many TextPainter layouts the builder ran to build it. The page cost test
/// reads them to prove a scroll does not rebuild.
int mushafLineBuilds = 0;
int mushafPainterLayouts = 0;

class _Measurer {
  _Measurer({required this.body, required this.mark, required this.textScaler});

  final TextStyle body;
  final TextStyle mark;

  /// The scale the page is painted at. Measuring at anything else makes a line
  /// wider than the column the moment the reader's phone scales text up.
  final TextScaler textScaler;
  double? _kashida;
  double? _space;

  /// How much one space adds, in this face at this size. The gaps between the
  /// words are what the stretch pass widens now, so the line-filling choice
  /// needs this number rather than the stroke advance.
  double get spaceAdvance {
    final double? cached = _space;
    if (cached != null) return cached;
    final double one = width(const <MushafPiece>[MushafPiece('ب ب', 0)]);
    final double two = width(const <MushafPiece>[MushafPiece('ب  ب', 0)]);
    final double step = two - one;
    _space = step > 0.5 ? step : 0.5;
    return _space!;
  }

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
      textScaler: textScaler,
      maxLines: 1,
      textWidthBasis: TextWidthBasis.longestLine,
    )..layout();
    mushafPainterLayouts++;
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
  // The base letters in order, with their positions, so the pairs that the
  // face draws as one mandatory ligature can be left alone.
  final List<int> positions = <int>[];
  final List<String> letters = <String>[];
  for (int i = 0; i < text.length; i++) {
    if (_isArabicLetter(text[i])) {
      positions.add(i);
      letters.add(text[i]);
    }
  }
  final List<int> sites = <int>[];
  for (int k = 1; k < letters.length; k++) {
    final String previous = letters[k - 1];
    final String current = letters[k];
    if (!_joinsForward(previous)) continue;
    // Lam-alef is one ligature in Arabic: a stroke between the two letters
    // splits it into two broken shapes.
    if (previous == 'ل' && _lamAlefPartners.contains(current)) continue;
    // The same for the Allah ligature: a stroke between its two lams, or
    // between the second lam and the heh, breaks the word's drawn form.
    if (previous == 'ل' && current == 'ل' && k + 1 < letters.length &&
        letters[k + 1] == 'ه') {
      continue;
    }
    if (previous == 'ل' && current == 'ه' && k >= 2 && letters[k - 2] == 'ل') {
      continue;
    }
    sites.add(positions[k]);
  }
  return sites;
}

/// The alef forms that join a preceding lam into one ligature.
const String _lamAlefPartners = 'اأإآٱ';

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

/// Puts the leftover width of one line into the gaps between its words.
///
/// A stroke is never inserted inside a word: on this face an inserted tatweel
/// draws as a break rather than an elongation, and a word that is cut is not a
/// word. The gaps take one space each before any gap takes a second, so the
/// line grows evenly; a line whose gaps cannot absorb the whole remainder
/// stays short at its end, which in a right-to-left line leaves the uneven gap
/// on the left margin where a reader sees a short line and not a broken word.
List<MushafPiece> _stretch(
  List<MushafPiece> line,
  double target,
  _Measurer measurer, {
  int maxPerGap = 6,
}) {
  final List<int> gaps = <int>[];
  for (int i = 0; i < line.length; i++) {
    if (line[i].isMark) continue;
    // The gap a line is justified into is the run of spaces at the end of a
    // word's own piece: _tokens glues the space into the word before it, so a
    // line has no space-only piece to find.
    if (!line[i].text.endsWith(' ')) continue;
    // A space in front of the ayah rosette belongs to the rosette, not to the
    // reader's eye: widening it would push the ornament off its word.
    if (i + 1 < line.length && line[i + 1].isMark) continue;
    gaps.add(i);
  }
  if (gaps.isEmpty) return line;

  final Map<int, int> added = <int, int>{};
  List<MushafPiece> build() {
    final List<MushafPiece> out = List<MushafPiece>.of(line);
    for (final int i in added.keys) {
      out[i] = out[i].withText('${line[i].text}${' ' * added[i]!}');
    }
    return out;
  }

  List<MushafPiece> best = line;
  double bestWidth = measurer.width(line);
  for (int round = 0; round < maxPerGap; round++) {
    for (final int gap in gaps) {
      if ((added[gap] ?? 0) >= maxPerGap) continue;
      added[gap] = (added[gap] ?? 0) + 1;
      final List<MushafPiece> candidate = build();
      final double measured = measurer.width(candidate);
      if (measured > target) {
        // One space too many for this gap: give it back and let the other
        // gaps take their turn, so the line closes with an even set and never
        // crosses the column.
        added[gap] = added[gap]! - 1;
        continue;
      }
      if (measured >= target - 0.3) return candidate;
      if (measured > bestWidth) {
        best = candidate;
        bestWidth = measured;
      }
    }
  }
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
  required TextScaler textScaler,
  StrutStyle? strut,
  int maxPerGap = 6,
}) {
  mushafLineBuilds++;
  final _Measurer measurer = _Measurer(
    body: body,
    mark: mark,
    textScaler: textScaler,
  );
  final List<List<MushafPiece>> tokens = _tokens(pieces);
  // The painted ink of Arabic letters and their marks overhangs the advance
  // width on both ends, so a line set to the full column still touches the
  // margin. Setting it a few points inside keeps the ink inside the page.
  final double column = math.max(1.0, width - kMushafColumnInset);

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
  // [maxPerGap] spaces per gap to give away, and anything past that stays
  // blank. The column that leaves the least behind wins, with the last line
  // breaking ties, so a column is never chosen that closes the last line by
  // stranding three others.
  double overflow(List<List<List<MushafPiece>>> rows) {
    double total = 0;
    for (final List<List<MushafPiece>> row in rows) {
      final double deficit = column - measurer.width(flatten(row));
      if (deficit <= 0.3) continue;
      final double capacity =
          row.length * maxPerGap * measurer.spaceAdvance;
      if (deficit > capacity) total += deficit - capacity;
    }
    return total;
  }

  List<List<List<MushafPiece>>> rows = fill(column);
  if (justifyLast && rows.length > 1 && lastWidth(rows) < column * 0.58) {
    final int budget = rows.length + 1;
    double bestOverflow = overflow(rows);
    double bestFraction = lastWidth(rows) / column;
    List<List<List<MushafPiece>>> best = rows;
    for (double probe = column * 0.975;
        probe >= column * 0.6;
        probe -= column * 0.025) {
      final List<List<List<MushafPiece>>> retry = fill(probe);
      if (retry.length > budget) break;
      final double left = overflow(retry);
      final double fraction = lastWidth(retry) / column;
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
  if (justifyLast && rows.length > 1 && lastWidth(rows) < column * 0.58) {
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
      if (measurer.width(flatten(trial)) > column + 0.01) {
        previous.add(moved);
        break;
      }
      rows[rows.length - 1] = trial;
      moves++;
      if (lastWidth(rows) >= column * 0.58) break;
    }
  }
  final List<List<MushafPiece>> raw = <List<MushafPiece>>[
    for (final List<List<MushafPiece>> row in rows) flatten(row),
  ];

  final double lineHeight = _measureLineHeight(body, mark, strut, textScaler);
  final List<MushafLine> lines = <MushafLine>[];
  for (int i = 0; i < raw.length; i++) {
    final bool last = i == raw.length - 1;
    List<MushafPiece> line = _trimEnd(raw[i]);
    bool stretched = false;
    if (!(last && !justifyLast) && line.isNotEmpty) {
      final double natural = measurer.width(line);
      // A line that is already the column width, or so short that filling it
      // would need strokes no typewriter would set, is left as it stands.
      if (natural < column - 0.25 && natural > column * 0.55) {
        final List<MushafPiece> filled = _stretch(
          line,
          column,
          measurer,
          maxPerGap: maxPerGap,
        );
        final double filledWidth = measurer.width(filled);
        // Never past the column: the line is painted unwrapped, so anything
        // over it would cross the margin instead of folding.
        //
        // And only take the stretch when it actually closes the line: within
        // one space of the column. A line whose gaps cannot carry it to the
        // edge inside the per-gap cap is left at its natural width. A line a
        // few points short is invisible; a line of words floating apart is not.
        if (filledWidth <= column &&
            filledWidth >= column - measurer.spaceAdvance) {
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

double _measureLineHeight(
  TextStyle body,
  TextStyle mark,
  StrutStyle? strut,
  TextScaler textScaler,
) {
  final TextPainter painter = TextPainter(
    text: TextSpan(text: 'ب', style: body),
    textDirection: TextDirection.rtl,
    textScaler: textScaler,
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
  // The rosette is set 15% larger than the body, and in 2.3.2 every line that
  // carried one was that much taller. Forcing every line to that height keeps
  // that rhythm and makes it even, instead of tightening the page.
  fontSize: (body.fontSize ?? 22) * 1.15,
  height: body.height,
  forceStrutHeight: true,
);

/// How far inside the column a line is set, so the ink of the outermost
/// letters and their marks stays inside the page margin.
const double kMushafColumnInset = 4;

/// The text scale the mushaf page is set at.
///
/// The page is measured at the scale it is painted at, so a large system font
/// scale no longer paints lines wider than the column they were broken to.
/// Beyond [kMushafMaxTextScale] the page would hold too few words to be a
/// page, so the scale is held there for this surface alone; every other screen
/// keeps the reader's own setting.
const double kMushafMaxTextScale = 1.3;

TextScaler mushafTextScaler(TextScaler ambient) {
  final double scale = ambient.scale(1.0).clamp(1.0, kMushafMaxTextScale);
  return TextScaler.linear(scale);
}
