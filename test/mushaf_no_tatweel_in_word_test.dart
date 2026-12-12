import 'dart:io';
import 'dart:typed_data';

import 'package:aya_app/theme/aya_design.dart';
import 'package:aya_app/utils/mushaf_lines.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// The gate for the justification pass: it may change the spacing of a line,
/// and nothing else.
///
/// For every built line, the pieces' text joined and whitespace collapsed must
/// equal the source ayahs' text with whitespace collapsed the same way. That
/// catches a character the builder introduced - the tatweel that broke the
/// joining in «وَبِٱلْأَخِرَةِ» - and it cannot be satisfied by stripping
/// anything, because the 494 ayahs whose stored text carries U+0640 as the
/// seat of a hamza must come out with that seat intact.
///
/// The rosette pieces are display only and are left out of the comparison.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(sqfliteFfiInit);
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
  const List<double> screens = <double>[320, 360, 393];
  const List<double> scales = <double>[1.0, 1.1, 1.2, 1.3, 1.5];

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
      ayat[s] = rows
          .map((Map<String, Object?> r) => r['text_arabic']! as String)
          .toList();
    }
    await db.close();
  });

  String squash(String s) => s.replaceAll(RegExp(r'\s+'), ' ').trim();

  test('a built line carries every character of its ayahs and adds none', () {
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
    int tatweelLines = 0;
    final List<String> offenders = <String>[];
    for (final int surah in surahs) {
      final List<String> texts = ayat[surah]!;
      final int chunks = (texts.length / 5).ceil();
      for (final double screen in screens) {
        final double width = screen - 40;
        for (final double scale in scales) {
          for (int c = 0; c < chunks; c++) {
            final int start = c * 5;
            final int end = (start + 5) > texts.length ? texts.length : start + 5;
            final List<MushafPiece> pieces = <MushafPiece>[];
            int flat = 0;
            for (int i = start; i < end; i++) {
              final int local = i - start;
              // The ayah exactly as it is stored, hamza seats and all.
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
              textScaler: mushafTextScaler(TextScaler.linear(scale)),
              strut: mushafStrut(body),
            );
            final String source =
                squash(texts.sublist(start, end).join(' '));
            final List<String> lineTexts = <String>[];
            for (final MushafLine line in built.lines) {
              linesChecked++;
              final StringBuffer one = StringBuffer();
              for (final MushafPiece p in line.pieces) {
                if (p.isMark) continue;
                one.write(p.text);
                if (p.text.contains('\u0640')) tatweelLines++;
              }
              lineTexts.add(one.toString());
            }
            // A line break is a word break: the builder trims the space it no
            // longer needs at the end of a line, so the lines are joined with
            // one space before the comparison.
            final String builtText = lineTexts.join(' ');
            if (squash(builtText) != source) {
              offenders.add('s$surah screen $screen scale $scale:\n'
                  '  built  ${squash(builtText).substring(0, 80)}\n'
                  '  source ${source.substring(0, 80)}');
            }
          }
        }
      }
    }
    // ignore: avoid_print
    print('line gate: $linesChecked lines checked, ${offenders.length} '
        'offenders, pieces carrying a stored tatweel: $tatweelLines');
    expect(offenders, isEmpty,
        reason: 'a built line does not match its source:\n'
            '${offenders.take(5).join('\n')}');
    expect(linesChecked, greaterThan(5000),
        reason: 'the sweep must actually cover the corpus');
    // The 494 ayahs with a stored tatweel must still be in the sweep, or the
    // equality above would be trivially true for the wrong reason.
    expect(tatweelLines, greaterThan(0),
        reason: 'no stored hamza seat reached the builder: the sweep is not '
            'covering the ayahs that carry one');
  });
}
