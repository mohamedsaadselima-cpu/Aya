import 'dart:io';

import 'package:aya_app/theme/aya_design.dart';
import 'package:aya_app/utils/mushaf_lines.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// The page's line breaking is measured, and nothing else checks it: the reader
/// golden builds its own text and never calls the builder. So the column
/// contract is pinned here, at several column widths and several text scales,
/// over a spread of pages. A line that measures wider than its column is the
/// defect that shipped in 2.3.3, and it fails here now.
void main() {
  setUpAll(sqfliteFfiInit);

  const List<int> surahs = <int>[1, 2, 18, 36, 55, 108, 112, 114];
  const List<double> widths = <double>[320, 350, 380];
  const List<double> scales = <double>[1.0, 1.3, 1.5];

  late Map<int, List<String>> ayat;

  setUpAll(() async {
    final File seed = File('assets/db/aya_seed.db');
    expect(seed.existsSync(), isTrue, reason: 'the seed must ship');
    final Database db = await databaseFactoryFfi.openDatabase(
      seed.absolute.path,
      options: OpenDatabaseOptions(readOnly: true),
    );
    ayat = <int, List<String>>{};
    for (final int s in surahs) {
      final List<Map<String, Object?>> rows = await db.query(
        'ayahs',
        columns: <String>['text_arabic'],
        where: 'surah_number = ?',
        whereArgs: <Object?>[s],
        orderBy: 'ayah_number',
      );
      ayat[s] = rows.map((Map<String, Object?> r) => r['text_arabic']! as String).toList();
    }
    await db.close();
  });

  test('no built line is wider than its column, at any width or scale', () {
    final TextStyle body = TextStyle(
      fontFamily: Aya.mushafFamily,
      fontFamilyFallback: Aya.mushafFallback,
      fontSize: 22 * Aya.mushafScale,
      height: Aya.mushafLineHeight,
      fontWeight: FontWeight.normal,
    );
    final TextStyle mark = body.copyWith(
      fontSize: (body.fontSize ?? 22) * 1.15,
      fontFamilyFallback: const <String>[],
      fontWeight: FontWeight.normal,
    );

    int linesChecked = 0;
    int singleWordOverruns = 0;
    double worstOverrun = 0;

    for (final int surah in surahs) {
      final List<String> texts = ayat[surah]!;
      final int chunks = (texts.length / 5).ceil();
      for (final double width in widths) {
        for (final double scale in scales) {
          final TextScaler scaler = mushafTextScaler(TextScaler.linear(scale));
          final double column = width - kMushafColumnInset;
          for (int c = 0; c < chunks; c++) {
            final int start = c * 5;
            final int end = (start + 5) > texts.length ? texts.length : start + 5;
            final List<MushafPiece> pieces = <MushafPiece>[];
            int flat = 0;
            for (int i = start; i < end; i++) {
              final int local = i - start;
              final String t = '${texts[i]} ';
              pieces.add(MushafPiece(t, local, start: flat));
              flat += t.length;
              final String m = '\u00A0\u06DD${local + 1}';
              pieces.add(MushafPiece(m, local, isMark: true, start: flat));
              flat += m.length;
            }
            final MushafChunkLines built = buildMushafLines(
              pieces: pieces,
              body: body,
              mark: mark,
              width: width,
              justifyLast: c < chunks - 1,
              textScaler: scaler,
              strut: mushafStrut(body),
            );
            for (final MushafLine line in built.lines) {
              linesChecked++;
              final double overrun = line.width - column;
              if (overrun > worstOverrun) worstOverrun = overrun;
              if (overrun > 0.001) {
                // The only way past the column is a single word that is itself
                // wider than it: nothing can be dropped, and the page cannot
                // break inside a word.
                // A breakable unit is a word with the rosette glued to it; the
                // rosette alone is not a word and is never dropped.
                final int words = line.pieces
                    .where((MushafPiece p) => !p.isMark && p.text.trim().isNotEmpty)
                    .length;
                singleWordOverruns++;
                expect(
                  words,
                  1,
                  reason: 'surah $surah chunk $c at width $width scale $scale: '
                      'a line of $words words measured ${line.width} in a '
                      'column of $column: '
                      '${line.pieces.map((MushafPiece p) => p.text).join()}',
                );
              }
              for (final MushafPiece piece in line.pieces) {
                final int strokes = piece.strokes.length;
                expect(
                  strokes,
                  lessThanOrEqualTo(4),
                  reason: 'surah $surah chunk $c: ${piece.text} carries '
                      '$strokes strokes',
                );
              }
            }
          }
        }
      }
    }
    // ignore: avoid_print
    print('checked $linesChecked lines across ${surahs.length} surahs, '
        '${widths.length} widths, ${scales.length} scales; '
        'worst overrun ${worstOverrun.toStringAsFixed(3)} px, '
        'lines past the column $singleWordOverruns (all single words)');
  });
}
