import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:aya_app/services/azkar_data.dart';
import 'package:aya_app/services/translation_service.dart';
import 'package:aya_app/theme/aya_design.dart';

void main() {
  test('Aya.tracking is zero under Arabic, whatever value is passed', () {
    final before = TranslationService.currentLanguage;
    addTearDown(() => TranslationService.setLanguage(before));

    TranslationService.setLanguage('ar');
    for (final value in <double>[0.2, 0.5, 1.0, 1.2, 1.5, 2.0, 4.0, 12.5]) {
      expect(Aya.tracking(value), 0.0,
          reason: 'Arabic is cursive; $value would break the joins');
    }

    TranslationService.setLanguage('en');
    for (final value in <double>[0.2, 1.0, 1.5, 4.0]) {
      expect(Aya.tracking(value), value);
    }
  });

  test('no screen spaces text with a raw number', () {
    final offenders = <String>[];
    final raw = RegExp(r'letterSpacing:\s*[0-9]');
    for (final entity in Directory('lib').listSync(recursive: true)) {
      if (entity is! File || !entity.path.endsWith('.dart')) continue;
      final path = entity.path.replaceAll('\\', '/');
      if (path.endsWith('theme/aya_design.dart')) continue;
      final lines = entity.readAsLinesSync();
      for (var i = 0; i < lines.length; i++) {
        final line = lines[i];
        if (line.split('//').first.contains('letterSpacing') == false) continue;
        if (!raw.hasMatch(line)) continue;
        if (line.contains('latin-only')) continue;
        offenders.add('$path:${i + 1}');
      }
    }
    expect(
      offenders,
      isEmpty,
      reason: 'Spacing goes through Aya.tracking(), which zeroes it for Arabic. '
          'A site that is genuinely Latin-only carries a "latin-only" comment. '
          'Offenders: $offenders',
    );
  });

  test('the adhkar carry no composed alef-madda (U+0622)', () {
    // The King Fahd mushaf face has no U+0622, so a composed alef-madda falls
    // through to the fallback face and draws that one letter from another
    // font. The corpus stores it decomposed, U+0627 + U+0653, which the mushaf
    // face does have.
    final source = File('lib/services/azkar_data.dart').readAsStringSync();
    expect(source.contains('\u0622'), isFalse,
        reason: 'azkar_data.dart carries U+0622 again; write U+0627 U+0653.');

    final offenders = <String>[];
    for (final category in AzkarData.allCategories) {
      for (final item in category) {
        if (item.arabic.contains('\u0622')) offenders.add(item.id);
      }
    }
    expect(offenders, isEmpty);
  });
}
