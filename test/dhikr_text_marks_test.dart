// A superscript alef (U+0670) inside the word Allah is wrong: it draws a small
// alef above the shadda and makes the word look broken. It had crept into every
// tasbih preset, which is how Mo saw it. This scans the app's own text so it
// cannot come back, and it covers dhikr text, not only the Quran copies that
// azkar_quran_text_matches_seed_test.dart checks against the seed.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// The word Allah with a U+0670 between its shadda and its heh: a lam, its
/// marks, a shadda, more marks, the superscript alef, more marks, a heh. The
/// U+0670 in «إِلَٰهَ» has no shadda before it and does not match.
final RegExp _allahuWithSuperscriptAlef = RegExp(
  '\u0644[\u064B-\u0652\u0670\u06D6-\u06ED]*\u0651'
  '[\u064B-\u0652\u0670\u06D6-\u06ED]*\u0670'
  '[\u064B-\u0652\u0670\u06D6-\u06ED]*\u0647',
);

void main() {
  test('no app text writes the word Allah with a superscript alef', () {
    final offenders = <String>[];
    final files = Directory('lib')
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart'));
    for (final file in files) {
      final text = file.readAsStringSync();
      for (final match in _allahuWithSuperscriptAlef.allMatches(text)) {
        final line = text.substring(0, match.start).split('\n').length;
        offenders.add('${file.path}:$line');
      }
    }
    expect(
      offenders,
      isEmpty,
      reason: 'the word Allah carries a spurious U+0670 at: '
          '${offenders.join(', ')}',
    );
  });

  test('the tasbih presets carry the corrected forms', () {
    final source = File('lib/screens/tasbih_screen.dart').readAsStringSync();
    // Written out here so a revert to the broken form fails this test rather
    // than passing quietly through the scan above.
    const corrected = <String>[
      'سُبْحَانَ ٱللَّهِ',
      'ٱلْحَمْدُ لِلَّهِ',
      'ٱللَّهُ أَكْبَرُ',
      'أَسْتَغْفِرُ ٱللَّهَ',
      'لَا إِلَٰهَ إِلَّا ٱللَّهُ',
    ];
    for (final form in corrected) {
      // Each preset appears in both lists, initState and _loadPresets, and the
      // first one also seeds the screen's initial text.
      expect(
        form.allMatches(source).length,
        greaterThanOrEqualTo(2),
        reason: 'expected "$form" in both preset lists',
      );
    }
    // The U+0670 in «إِلَٰهَ» is correct and must stay.
    expect(source.contains('إِلَٰهَ'), isTrue);
  });
}
