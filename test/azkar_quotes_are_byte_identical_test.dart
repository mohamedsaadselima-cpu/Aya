import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:unorm_dart/unorm_dart.dart' as unorm;

/// Every Quranic quotation in the adhkar file, checked against the mushaf
/// itself rather than against a hand-kept list.
///
/// The defect this catches: a quotation that reads correctly on the page but is
/// missing one mark the mushaf has, so it is the same word to a reader and a
/// different string to the text. One of those shipped. A test that compares a
/// string to the row it claims to quote catches it; a test that only checks
/// "this is Quranic" does not, which is why this one works from the source file
/// and from the seed with no list in between.
///
/// How it decides: a literal of 20 characters or more is a quotation when its
/// letters, with the harakat and the tatweel removed, appear inside some ayah
/// in the same stripped form. That is a property of the text, not of an id or a
/// name, so a quotation added later is covered without anyone remembering to
/// add it. Once a literal is a quotation, the span it quotes must be
/// byte-identical to the ayah's own span: every mark, in the order the mushaf
/// holds it.
///
/// The tatweel is stripped only to *find* the quotation. It is kept for the
/// comparison, because a tatweel is exactly what was missing.
///
/// The comparison is in NFC, and that is the one relaxation: the seed holds a
/// shadda before the fatha in places and the adhkar copy holds the fatha first.
/// Those are the same two marks in canonical order, NFC makes them equal, and
/// neither character is added or lost, so a missing tatweel, a wrong letter or
/// a dropped haraka still fails.
final _marks = RegExp(r'[\u064B-\u065F\u0670\u06D6-\u06ED]');
final _tatweel = RegExp('\u0640');
final _spaces = RegExp(r'[\s\u00A0]+');

/// Letters only: whitespace runs collapsed, harakat and tatweel removed.
String _norm(String text) => text
    .replaceAll(_spaces, ' ')
    .replaceAll(_tatweel, '')
    .replaceAll(_marks, '');

class _Literal {
  final String text;
  final int offset;
  _Literal(this.text, this.offset);
}

/// Single- and double-quoted literals from the Dart source, escapes resolved.
List<_Literal> _literals(String source) {
  final out = <_Literal>[];
  final pattern = RegExp(
    r'''(?:'(?:[^'\\\n]|\\.)*'|"(?:[^"\\\n]|\\.)*")''',
  );
  for (final match in pattern.allMatches(source)) {
    final raw = match.group(0)!;
    final body = raw.substring(1, raw.length - 1);
    final buffer = StringBuffer();
    for (var i = 0; i < body.length; i++) {
      final ch = body[i];
      if (ch != '\\' || i + 1 >= body.length) {
        buffer.write(ch);
        continue;
      }
      final next = body[i + 1];
      if (next == 'u' && i + 5 < body.length) {
        final code = int.tryParse(body.substring(i + 2, i + 6), radix: 16);
        if (code != null) {
          buffer.writeCharCode(code);
          i += 5;
          continue;
        }
      }
      const simple = <String, String>{
        'n': '\n',
        't': '\t',
        'r': '\r',
        '\\': '\\',
        "'": "'",
        '"': '"',
      };
      buffer.write(simple[next] ?? next);
      i++;
    }
    out.add(_Literal(buffer.toString(), match.start));
  }
  return out;
}

bool _isArabic(String text) => RegExp(r'[\u0621-\u064A]').hasMatch(text);

/// An ayah in letters-only form, with a map back to the raw string so a hit can
/// be turned into the exact span the mushaf holds.
class _Ayah {
  final String raw;
  final String norm;
  final List<int> map;

  _Ayah(this.raw)
      : norm = '',
        map = <int>[];

  _Ayah._(this.raw, this.norm, this.map);

  factory _Ayah.build(String raw) {
    final text = StringBuffer();
    final map = <int>[];
    var lastWasSpace = false;
    for (var i = 0; i < raw.length; i++) {
      final ch = raw[i];
      if (_spaces.hasMatch(ch)) {
        if (lastWasSpace) continue;
        lastWasSpace = true;
        text.write(' ');
        map.add(i);
        continue;
      }
      lastWasSpace = false;
      if (_tatweel.hasMatch(ch) || _marks.hasMatch(ch)) continue;
      text.write(ch);
      map.add(i);
    }
    return _Ayah._(raw, text.toString(), map);
  }
}

String _describe(String text, int at) {
  final from = at - 6 < 0 ? 0 : at - 6;
  final to = at + 6 > text.length ? text.length : at + 6;
  final window = text.substring(from, to);
  final codes = window.runes
      .map((r) => 'U+${r.toRadixString(16).toUpperCase().padLeft(4, '0')}')
      .join(' ');
  return '«$window» [$codes]';
}

void main() {
  setUpAll(sqfliteFfiInit);

  test('every Quranic quotation in azkar_data.dart is byte-identical to its ayah',
      () async {
    final source = File('lib/services/azkar_data.dart').readAsStringSync();
    final seed = File('assets/db/aya_seed.db');
    expect(seed.existsSync(), isTrue);

    final db = await databaseFactoryFfi.openDatabase(
      seed.absolute.path,
      options: OpenDatabaseOptions(readOnly: true),
    );
    addTearDown(db.close);

    final rows = await db.query(
      'ayahs',
      columns: ['surah_number', 'ayah_number', 'text_arabic'],
      orderBy: 'surah_number ASC, ayah_number ASC',
    );
    expect(rows.length, 6236);

    final ayat = <String, _Ayah>{};
    for (final row in rows) {
      final key = '${row['surah_number']}:${row['ayah_number']}';
      ayat[key] = _Ayah.build(row['text_arabic'] as String);
    }

    // A quotation can start anywhere inside a literal: m1 opens with the
    // isti'adha and then quotes the ayah. So the seed is indexed by 20-letter
    // windows, and a literal is located by any window of its own letters that
    // lands on one. That finds a quote wherever it sits in the string, and it
    // costs one pass over the mushaf instead of a comparison against every
    // ayah for every literal.
    const window = 20;
    const step = 10;
    final index = <String, List<(String, int)>>{};
    for (final entry in ayat.entries) {
      final norm = entry.value.norm;
      for (var i = 0; i + window <= norm.length; i += step) {
        index
            .putIfAbsent(norm.substring(i, i + window), () => <(String, int)>[])
            .add((entry.key, i));
      }
    }

    var checked = 0;
    final failures = <String>[];
    for (final literal in _literals(source)) {
      if (literal.text.length < 20 || !_isArabic(literal.text)) continue;
      final needle = _norm(literal.text);
      if (needle.length < window) continue;

      // The longest stretch of the literal that also appears in an ayah.
      var bestRun = 0;
      String? bestKey;
      String? bestSpan;
      final seen = <String>{};
      for (var i = 0; i + window <= needle.length; i++) {
        final hits = index[needle.substring(i, i + window)];
        if (hits == null) continue;
        for (final hit in hits) {
          final key = hit.$1;
          if (!seen.add('$key:$i')) continue;
          final ayah = ayat[key]!;
          var left = 0;
          while (i - left > 0 &&
              hit.$2 - left > 0 &&
              needle[i - left - 1] == ayah.norm[hit.$2 - left - 1]) {
            left++;
          }
          var right = window;
          while (i + right < needle.length &&
              hit.$2 + right < ayah.norm.length &&
              needle[i + right] == ayah.norm[hit.$2 + right]) {
            right++;
          }
          final run = left + right;
          if (run <= bestRun) continue;
          final start = ayah.map[hit.$2 - left];
          final end = ayah.map[hit.$2 + right - 1] + 1;
          bestRun = run;
          bestKey = key;
          bestSpan = ayah.raw.substring(start, end);
        }
      }
      // Forty letters is the line between a quotation and a coincidence: two
      // Arabic phrases sharing a word or three runs to about twenty-five
      // letters, and every false positive this index turned up sat there. A
      // literal that only brushes against an ayah is not quoting it, and this
      // test has nothing to say about it.
      if (bestRun < 40 || bestSpan == null) continue;
      checked++;
      final inLiteral = unorm.nfc(literal.text);
      final inSeed = unorm.nfc(bestSpan);
      if (inLiteral.contains(inSeed)) continue;

      // Where the quotation starts inside the literal: the literal may open
      // with something else, like the isti'adha, so the two are aligned on the
      // seed span's first characters before naming a difference.
      final head = inSeed.length < 12 ? inSeed : inSeed.substring(0, 12);
      final anchor = inLiteral.indexOf(head);
      var differs = anchor < 0 ? 0 : anchor;
      final limit = anchor < 0 ? 0 : inSeed.length;
      while (differs < inLiteral.length &&
          differs - (anchor < 0 ? 0 : anchor) < limit &&
          inLiteral[differs] ==
              inSeed[differs - (anchor < 0 ? 0 : anchor)]) {
        differs++;
      }
      failures.add(
        'offset ${literal.offset}, quotes $bestKey over $bestRun letters, '
        'differs at character $differs\n'
        '  adhkar: ${_describe(inLiteral, differs)}\n'
        '  seed:   ${_describe(inSeed, differs - (anchor < 0 ? 0 : anchor))}',
      );
    }

    expect(checked, greaterThan(0),
        reason: 'no literal matched an ayah, so this test proved nothing');
    expect(failures, isEmpty,
        reason: 'these quotations are not byte-identical to the ayah they '
            'quote:\n${failures.join('\n')}');
  });
}
