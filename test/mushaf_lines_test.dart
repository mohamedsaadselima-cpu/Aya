import 'dart:io';
import 'dart:typed_data';

import 'package:aya_app/theme/aya_design.dart';
import 'package:aya_app/utils/mushaf_lines.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// The page's line breaking is measured, and nothing else checks it: the reader
/// golden builds its own text and never calls the builder. So the column
/// contract is pinned here, at several column widths and several text scales,
/// over a spread of pages. A line that measures wider than its column is the
/// defect that shipped in 2.3.3, and it fails here now.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(sqfliteFfiInit);
  // The faces must be the app's own: without them the test measures a fallback
  // and every width it checks is a width no phone will ever paint.
  setUpAll(() async {
    for (final List<String> face in <List<String>>[
      <String>['KFGQPC Hafs', 'assets/fonts/KFGQPC-Hafs-V30.ttf'],
      <String>['NotoNaskhArabic', 'assets/fonts/NotoNaskhArabic-Variable.ttf'],
    ]) {
      final File f = File(face[1]);
      expect(f.existsSync(), isTrue, reason: 'the face must ship: ${face[1]}');
      final FontLoader loader = FontLoader(face[0])
        ..addFont(Future<ByteData>.value(
          ByteData.sublistView(Uint8List.fromList(f.readAsBytesSync())),
        ));
      await loader.load();
    }
  });

  const List<int> surahs = <int>[1, 2, 18, 36, 55, 108, 112, 114];
  /// Screen widths. The page keeps 20dp of padding each side, so the column
  /// the builder is given is the screen less 40dp: passing the screen width
  /// here made every line look 40dp narrower than it is and hid real overruns.
  const List<double> screens = <double>[320, 360, 412];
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

    double _width(String text, TextStyle style) {
      final TextPainter p = TextPainter(
        text: TextSpan(text: text, style: style),
        textDirection: TextDirection.rtl,
        textScaler: TextScaler.noScaling,
        maxLines: 1,
      )..layout();
      final double w = p.width;
      p.dispose();
      return w;
    }

    final double kadv =
        _width('بـب', body) - _width('بب', body);
    // ignore: avoid_print
    print('kashida advance at this size: ${kadv.toStringAsFixed(2)} px');
    int linesChecked = 0;
    int singleWordOverruns = 0;
    double worstOverrun = 0;

    for (final int surah in surahs) {
      final List<String> texts = ayat[surah]!;
      final int chunks = (texts.length / 5).ceil();
      for (final double screen in screens) {
        final double width = screen - 40;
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
                      'column of $column (screen $screen): '
                      '${line.pieces.map((MushafPiece p) => p.text).join()}',
                );
              }
              // The cap is on how far a word is drawn out, not only on how
              // many strokes it took: a word that reads as two pieces is the
              // defect, whatever the count.
              for (final MushafPiece piece in line.pieces) {
                final int strokes = piece.strokes.length;
                expect(
                  strokes,
                  lessThanOrEqualTo(3),
                  reason: 'surah $surah chunk $c: ${piece.text} carries '
                      '$strokes strokes',
                );
                if (strokes > 0) {
                  // Strip only the strokes the builder added: the Uthmani text
                  // carries its own U+0640 in 494 ayat, and those are spelling,
                  // not elongation.
                  final StringBuffer plainBuf = StringBuffer();
                  for (int i = 0; i < piece.text.length; i++) {
                    if (piece.strokes.contains(i)) continue;
                    plainBuf.write(piece.text[i]);
                  }
                  final String plain = plainBuf.toString();
                  final double grown =
                      _width(piece.text, body) - _width(plain, body);
                  expect(
                    grown,
                    lessThanOrEqualTo(_width(plain, body) * 0.8 + 0.5),
                    reason: 'surah $surah chunk $c: ${piece.text} is drawn '
                        'out by ${grown.toStringAsFixed(1)} px',
                  );
                }
              }
            }
          }
        }
      }
    }
    // ignore: avoid_print
    print('checked $linesChecked lines across ${surahs.length} surahs, '
        '${screens.length} screen widths, ${scales.length} scales; '
        'worst overrun ${worstOverrun.toStringAsFixed(3)} px, '
        'lines past the column $singleWordOverruns (all single words)');
  });
}
